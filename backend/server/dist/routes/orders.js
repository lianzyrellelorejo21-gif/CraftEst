import { Router } from "express";
import { z } from "zod";
import { randomUUID } from "crypto";
import { pool } from "../db/pool.js";
import { requireAdmin, requireAuth } from "../middleware/authMiddleware.js";
import { ORDER_STATUS, canTransitionOrderStatus, } from "../utils/orderStatus.js";
const router = Router();
router.use(requireAuth);
function genOrderNumber() {
    return `ORD-${Date.now().toString(36).toUpperCase()}-${randomUUID().slice(0, 6).toUpperCase()}`;
}
const createSchema = z.object({
    delivery_address_id: z.string().uuid(),
    delivery_date: z.string().optional(),
    delivery_time_slot: z.string().optional(),
    special_instructions: z.string().optional(),
});
const patchSchema = z.object({
    status: z.enum(ORDER_STATUS).optional(),
    payment_status: z.string().optional(),
    note: z.string().max(255).optional(),
});
router.post("/", async (req, res, next) => {
    try {
        const body = createSchema.parse(req.body);
        const client = await pool.connect();
        try {
            await client.query("BEGIN");
            const addr = await client.query(`SELECT id FROM addresses WHERE id = $1 AND user_id = $2`, [body.delivery_address_id, req.userId]);
            if (addr.rowCount === 0) {
                await client.query("ROLLBACK");
                res.status(400).json({ error: "Invalid delivery address" });
                return;
            }
            const cart = await client.query(`SELECT ci.product_id, ci.quantity, p.price, p.stock_quantity, p.reserved_stock, p.name
         FROM cart_items ci
         JOIN products p ON p.id = ci.product_id
         WHERE ci.user_id = $1`, [req.userId]);
            const customBouquets = await client.query(`SELECT ccb.custom_bouquet_id, cb.total_price, cb.design_name
         FROM cart_custom_bouquets ccb
         JOIN custom_bouquets cb ON cb.id = ccb.custom_bouquet_id
         WHERE ccb.user_id = $1`, [req.userId]);
            if (cart.rowCount === 0 && customBouquets.rowCount === 0) {
                await client.query("ROLLBACK");
                res.status(400).json({ error: "Cart is empty" });
                return;
            }
            let total = 0;
            for (const row of cart.rows) {
                const freeStock = Number(row.stock_quantity) - Number(row.reserved_stock);
                if (freeStock < Number(row.quantity)) {
                    await client.query("ROLLBACK");
                    res.status(400).json({ error: `Insufficient stock for ${row.name}` });
                    return;
                }
                total += Number(row.price) * Number(row.quantity);
            }
            for (const bq of customBouquets.rows) {
                const bouquetItems = await client.query(`SELECT bfi.flower_id, bfi.quantity, f.available_stock, f.reserved_stock, f.name
           FROM bouquet_flower_items bfi
           JOIN flowers f ON f.id = bfi.flower_id
           WHERE bfi.custom_bouquet_id = $1`, [bq.custom_bouquet_id]);
                for (const bi of bouquetItems.rows) {
                    const freeStock = Number(bi.available_stock) - Number(bi.reserved_stock);
                    if (freeStock < Number(bi.quantity)) {
                        await client.query("ROLLBACK");
                        res.status(400).json({ error: `Insufficient stock for ${bi.name}` });
                        return;
                    }
                }
                total += Number(bq.total_price);
            }
            const orderId = randomUUID();
            const orderNumber = genOrderNumber();
            await client.query(`INSERT INTO orders (id, user_id, order_number, total_amount, status, payment_method, payment_status,
          delivery_address_id, delivery_date, delivery_time_slot, special_instructions)
         VALUES ($1,$2,$3,$4,'pending','cod','pending',$5,$6,$7,$8)`, [
                orderId,
                req.userId,
                orderNumber,
                total,
                body.delivery_address_id,
                body.delivery_date ?? null,
                body.delivery_time_slot ?? null,
                body.special_instructions ?? null,
            ]);
            await client.query(`INSERT INTO order_status_history (order_id, from_status, to_status, changed_by, changed_by_role, note)
         VALUES ($1, NULL, 'pending', $2, $3, $4)`, [orderId, req.userId, req.userRole ?? "customer", "Order placed"]);
            for (const row of cart.rows) {
                const unit = Number(row.price);
                const qty = Number(row.quantity);
                const sub = unit * qty;
                await client.query(`INSERT INTO order_items (order_id, product_id, quantity, unit_price, subtotal)
           VALUES ($1,$2,$3,$4,$5)`, [orderId, row.product_id, qty, unit, sub]);
                const reserve = await client.query(`UPDATE products
           SET reserved_stock = reserved_stock + $1, updated_at = NOW()
           WHERE id = $2
             AND (stock_quantity - reserved_stock) >= $1
           RETURNING id`, [qty, row.product_id]);
                if (reserve.rowCount === 0) {
                    await client.query("ROLLBACK");
                    res.status(409).json({ error: `Stock changed while ordering: ${row.name}` });
                    return;
                }
            }
            for (const bq of customBouquets.rows) {
                await client.query(`INSERT INTO order_items (order_id, product_id, quantity, unit_price, subtotal)
           VALUES ($1, NULL, 1, $2, $3)`, [orderId, Number(bq.total_price), Number(bq.total_price)]);
                await client.query(`UPDATE custom_bouquets
           SET order_id = $1, status = 'pending', updated_at = NOW()
           WHERE id = $2`, [orderId, bq.custom_bouquet_id]);
                await client.query(`INSERT INTO custom_bouquet_status_history
           (custom_bouquet_id, from_status, to_status, changed_by, changed_by_role, note)
           VALUES ($1, NULL, 'pending', $2, $3, $4)`, [bq.custom_bouquet_id, req.userId, req.userRole ?? "customer", "Attached to order"]);
                const bouquetItems = await client.query(`SELECT flower_id, quantity FROM bouquet_flower_items WHERE custom_bouquet_id = $1`, [bq.custom_bouquet_id]);
                for (const bi of bouquetItems.rows) {
                    const qty = Number(bi.quantity);
                    const reserve = await client.query(`UPDATE flowers
             SET reserved_stock = reserved_stock + $1, updated_at = NOW()
             WHERE id = $2
               AND (available_stock - reserved_stock) >= $1
             RETURNING id`, [qty, bi.flower_id]);
                    if (reserve.rowCount === 0) {
                        await client.query("ROLLBACK");
                        res.status(409).json({ error: "Bouquet flower stock changed while ordering" });
                        return;
                    }
                }
            }
            await client.query(`INSERT INTO payments (order_id, amount, payment_method, status) VALUES ($1, $2, 'cod', 'pending')`, [orderId, total]);
            await client.query(`DELETE FROM cart_items WHERE user_id = $1`, [req.userId]);
            await client.query(`DELETE FROM cart_custom_bouquets WHERE user_id = $1`, [req.userId]);
            await client.query("COMMIT");
            const ord = await pool.query(`SELECT * FROM orders WHERE id = $1`, [orderId]);
            res.status(201).json(ord.rows[0]);
        }
        catch (e) {
            await client.query("ROLLBACK");
            throw e;
        }
        finally {
            client.release();
        }
    }
    catch (e) {
        next(e);
    }
});
router.get("/", async (req, res, next) => {
    try {
        const page = Math.max(1, Number(req.query.page ?? 1));
        const limit = Math.min(50, Math.max(1, Number(req.query.limit ?? 20)));
        const offset = (page - 1) * limit;
        const c = await pool.query(`SELECT COUNT(*)::int AS n FROM orders WHERE user_id = $1`, [req.userId]);
        const total = c.rows[0].n;
        const r = await pool.query(`SELECT * FROM orders WHERE user_id = $1 ORDER BY created_at DESC LIMIT $2 OFFSET $3`, [req.userId, limit, offset]);
        res.json({
            data: r.rows,
            meta: { page, limit, total, pages: Math.ceil(total / limit) },
        });
    }
    catch (e) {
        next(e);
    }
});
router.get("/:id", async (req, res, next) => {
    try {
        const r = await pool.query(`SELECT * FROM orders WHERE id = $1 AND user_id = $2`, [
            req.params.id,
            req.userId,
        ]);
        if (r.rowCount === 0) {
            res.status(404).json({ error: "Order not found" });
            return;
        }
        const items = await pool.query(`SELECT oi.*, p.name AS product_name, p.image_urls
       FROM order_items oi
       LEFT JOIN products p ON p.id = oi.product_id
       WHERE oi.order_id = $1`, [req.params.id]);
        const bouquets = await pool.query(`SELECT cb.*, 
        (SELECT json_agg(json_build_object(
          'flower_id', bfi.flower_id,
          'flower_name', f.name,
          'quantity', bfi.quantity,
          'color_variant', bfi.color_variant
        ))
         FROM bouquet_flower_items bfi
         JOIN flowers f ON f.id = bfi.flower_id
         WHERE bfi.custom_bouquet_id = cb.id) AS flowers
       FROM custom_bouquets cb
       WHERE cb.order_id = $1`, [req.params.id]);
        const history = await pool.query(`SELECT from_status, to_status, changed_by_role, note, created_at
       FROM order_status_history
       WHERE order_id = $1
       ORDER BY created_at ASC`, [req.params.id]);
        res.json({ ...r.rows[0], items: items.rows, custom_bouquets: bouquets.rows, status_history: history.rows });
    }
    catch (e) {
        next(e);
    }
});
router.get("/:id/tracking", async (req, res, next) => {
    try {
        const r = await pool.query(`SELECT id, status, payment_status, created_at, updated_at
       FROM orders
       WHERE id = $1 AND user_id = $2`, [req.params.id, req.userId]);
        if (r.rowCount === 0) {
            res.status(404).json({ error: "Order not found" });
            return;
        }
        const o = r.rows[0];
        const history = await pool.query(`SELECT from_status, to_status, changed_by_role, note, created_at
       FROM order_status_history
       WHERE order_id = $1
       ORDER BY created_at ASC`, [req.params.id]);
        res.json({
            order_id: o.id,
            status: o.status,
            payment_status: o.payment_status,
            timeline: history.rows.map((h) => ({
                from_status: h.from_status,
                to_status: h.to_status,
                by_role: h.changed_by_role,
                note: h.note,
                at: h.created_at,
            })),
        });
    }
    catch (e) {
        next(e);
    }
});
router.patch("/:id", requireAdmin, async (req, res, next) => {
    try {
        const body = patchSchema.parse(req.body);
        const r = await pool.query(`SELECT id, status FROM orders WHERE id = $1`, [req.params.id]);
        if (r.rowCount === 0) {
            res.status(404).json({ error: "Order not found" });
            return;
        }
        const prevStatus = String(r.rows[0].status ?? "").toLowerCase();
        const nextStatus = body.status?.toLowerCase();
        const isValidCurrent = ORDER_STATUS.includes(prevStatus);
        if (!isValidCurrent) {
            res.status(409).json({ error: `Order has unsupported status: ${prevStatus}` });
            return;
        }
        if (nextStatus && nextStatus !== prevStatus) {
            if (!ORDER_STATUS.includes(nextStatus)) {
                res.status(400).json({ error: `Invalid status: ${nextStatus}` });
                return;
            }
            if (!canTransitionOrderStatus(prevStatus, nextStatus)) {
                res.status(409).json({
                    error: `Invalid transition from ${prevStatus} to ${nextStatus}`,
                });
                return;
            }
        }
        if (nextStatus && nextStatus !== prevStatus) {
            if ((nextStatus === "cancelled" || nextStatus === "failed") &&
                prevStatus !== "delivered" &&
                prevStatus !== "completed") {
                const client = await pool.connect();
                try {
                    await client.query("BEGIN");
                    const items = await client.query(`SELECT product_id, quantity FROM order_items WHERE order_id = $1 AND product_id IS NOT NULL`, [req.params.id]);
                    for (const row of items.rows) {
                        await client.query(`UPDATE products
               SET reserved_stock = GREATEST(reserved_stock - $1, 0), updated_at = NOW()
               WHERE id = $2`, [Number(row.quantity), row.product_id]);
                    }
                    const bouquets = await client.query(`SELECT id FROM custom_bouquets WHERE order_id = $1`, [req.params.id]);
                    for (const bq of bouquets.rows) {
                        const bouquetItems = await client.query(`SELECT flower_id, quantity FROM bouquet_flower_items WHERE custom_bouquet_id = $1`, [bq.id]);
                        for (const bi of bouquetItems.rows) {
                            await client.query(`UPDATE flowers
                 SET reserved_stock = GREATEST(reserved_stock - $1, 0), updated_at = NOW()
                 WHERE id = $2`, [Number(bi.quantity), bi.flower_id]);
                        }
                    }
                    await client.query("COMMIT");
                }
                catch (e) {
                    await client.query("ROLLBACK");
                    throw e;
                }
                finally {
                    client.release();
                }
            }
            if (nextStatus === "delivered" || nextStatus === "completed") {
                const client = await pool.connect();
                try {
                    await client.query("BEGIN");
                    const items = await client.query(`SELECT product_id, quantity FROM order_items WHERE order_id = $1 AND product_id IS NOT NULL`, [req.params.id]);
                    for (const row of items.rows) {
                        const finalize = await client.query(`UPDATE products
               SET stock_quantity = stock_quantity - $1,
                   reserved_stock = reserved_stock - $1,
                   updated_at = NOW()
               WHERE id = $2
                 AND reserved_stock >= $1
                 AND stock_quantity >= $1
               RETURNING id`, [Number(row.quantity), row.product_id]);
                        if (finalize.rowCount === 0) {
                            throw new Error("Failed to finalize reserved product stock");
                        }
                    }
                    const bouquets = await client.query(`SELECT id FROM custom_bouquets WHERE order_id = $1`, [req.params.id]);
                    for (const bq of bouquets.rows) {
                        const bouquetItems = await client.query(`SELECT flower_id, quantity FROM bouquet_flower_items WHERE custom_bouquet_id = $1`, [bq.id]);
                        for (const bi of bouquetItems.rows) {
                            const finalize = await client.query(`UPDATE flowers
                 SET available_stock = available_stock - $1,
                     reserved_stock = reserved_stock - $1,
                     updated_at = NOW()
                 WHERE id = $2
                   AND reserved_stock >= $1
                   AND available_stock >= $1
                 RETURNING id`, [Number(bi.quantity), bi.flower_id]);
                            if (finalize.rowCount === 0) {
                                throw new Error("Failed to finalize reserved flower stock");
                            }
                        }
                    }
                    await client.query("COMMIT");
                }
                catch (e) {
                    await client.query("ROLLBACK");
                    throw e;
                }
                finally {
                    client.release();
                }
            }
        }
        if (nextStatus && nextStatus !== prevStatus) {
            await pool.query(`UPDATE orders SET status = $1, updated_at = NOW() WHERE id = $2`, [
                nextStatus,
                req.params.id,
            ]);
            await pool.query(`INSERT INTO order_status_history (order_id, from_status, to_status, changed_by, changed_by_role, note)
         VALUES ($1, $2, $3, $4, $5, $6)`, [
                req.params.id,
                prevStatus,
                nextStatus,
                req.userId ?? null,
                req.userRole ?? "admin",
                body.note ?? null,
            ]);
            if (nextStatus === "cancelled" ||
                nextStatus === "failed" ||
                nextStatus === "delivered" ||
                nextStatus === "completed") {
                const c = await pool.query(`SELECT id, status
           FROM custom_bouquets
           WHERE order_id = $1`, [req.params.id]);
                for (const row of c.rows) {
                    const prev = String(row.status ?? "").toLowerCase();
                    if (prev === nextStatus)
                        continue;
                    await pool.query(`UPDATE custom_bouquets
             SET status = $1, updated_at = NOW()
             WHERE id = $2`, [nextStatus, row.id]);
                    await pool.query(`INSERT INTO custom_bouquet_status_history
             (custom_bouquet_id, from_status, to_status, changed_by, changed_by_role, note)
             VALUES ($1, $2, $3, $4, $5, $6)`, [
                        row.id,
                        prev,
                        nextStatus,
                        req.userId ?? null,
                        req.userRole ?? "admin",
                        body.note ?? `Order status moved to ${nextStatus}`,
                    ]);
                }
            }
        }
        if (body.payment_status) {
            await pool.query(`UPDATE orders SET payment_status = $1, updated_at = NOW() WHERE id = $2`, [
                body.payment_status,
                req.params.id,
            ]);
        }
        const o = await pool.query(`SELECT * FROM orders WHERE id = $1`, [req.params.id]);
        res.json(o.rows[0]);
    }
    catch (e) {
        next(e);
    }
});
router.delete("/:id", async (req, res, next) => {
    try {
        const r = await pool.query(`SELECT status FROM orders WHERE id = $1 AND user_id = $2`, [
            req.params.id,
            req.userId,
        ]);
        if (r.rowCount === 0) {
            res.status(404).json({ error: "Order not found" });
            return;
        }
        const current = String(r.rows[0].status ?? "").toLowerCase();
        if (current !== "pending" && current !== "processing") {
            res.status(400).json({ error: "Only pending/processing orders can be cancelled" });
            return;
        }
        const client = await pool.connect();
        try {
            await client.query("BEGIN");
            const items = await client.query(`SELECT product_id, quantity FROM order_items WHERE order_id = $1`, [
                req.params.id,
            ]);
            for (const row of items.rows) {
                if (row.product_id) {
                    await client.query(`UPDATE products
             SET reserved_stock = GREATEST(reserved_stock - $1, 0), updated_at = NOW()
             WHERE id = $2`, [Number(row.quantity), row.product_id]);
                }
            }
            const bouquets = await client.query(`SELECT id FROM custom_bouquets WHERE order_id = $1`, [req.params.id]);
            for (const bq of bouquets.rows) {
                const bouquetItems = await client.query(`SELECT flower_id, quantity FROM bouquet_flower_items WHERE custom_bouquet_id = $1`, [bq.id]);
                for (const bi of bouquetItems.rows) {
                    await client.query(`UPDATE flowers
             SET reserved_stock = GREATEST(reserved_stock - $1, 0), updated_at = NOW()
             WHERE id = $2`, [Number(bi.quantity), bi.flower_id]);
                }
            }
            await client.query(`UPDATE orders
         SET status = 'cancelled', payment_status = 'failed', updated_at = NOW()
         WHERE id = $1`, [req.params.id]);
            const c = await client.query(`SELECT id, status
         FROM custom_bouquets
         WHERE order_id = $1`, [req.params.id]);
            for (const row of c.rows) {
                const prev = String(row.status ?? "").toLowerCase();
                if (prev === "cancelled")
                    continue;
                await client.query(`UPDATE custom_bouquets
           SET status = 'cancelled', updated_at = NOW()
           WHERE id = $1`, [row.id]);
                await client.query(`INSERT INTO custom_bouquet_status_history
           (custom_bouquet_id, from_status, to_status, changed_by, changed_by_role, note)
           VALUES ($1, $2, 'cancelled', $3, $4, $5)`, [row.id, prev, req.userId ?? null, req.userRole ?? "customer", "Cancelled by customer"]);
            }
            await client.query(`UPDATE payments
         SET status = 'failed', notes = COALESCE(notes, '') || CASE WHEN notes IS NULL OR notes = '' THEN 'Cancelled by customer' ELSE '; Cancelled by customer' END, updated_at = NOW()
         WHERE order_id = $1`, [req.params.id]);
            await client.query(`INSERT INTO order_status_history (order_id, from_status, to_status, changed_by, changed_by_role, note)
         VALUES ($1, $2, 'cancelled', $3, $4, $5)`, [req.params.id, current, req.userId ?? null, req.userRole ?? "customer", "Cancelled by customer"]);
            await client.query("COMMIT");
            res.json({ ok: true, status: "cancelled" });
        }
        catch (e) {
            await client.query("ROLLBACK");
            throw e;
        }
        finally {
            client.release();
        }
    }
    catch (e) {
        next(e);
    }
});
export default router;
