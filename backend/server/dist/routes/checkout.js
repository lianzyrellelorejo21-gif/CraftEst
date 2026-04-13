import { randomUUID } from "crypto";
import { Router } from "express";
import { z } from "zod";
import { pool } from "../db/pool.js";
import { requireAuth } from "../middleware/authMiddleware.js";
const router = Router();
router.use(requireAuth);
const validateSchema = z.object({
    delivery_address_id: z.string().uuid(),
    delivery_date: z.string().optional(),
    delivery_time_slot: z.string().optional(),
});
router.post("/validate", async (req, res, next) => {
    try {
        const body = validateSchema.parse(req.body);
        const addr = await pool.query(`SELECT * FROM addresses WHERE id = $1 AND user_id = $2`, [body.delivery_address_id, req.userId]);
        if (addr.rowCount === 0) {
            res.status(400).json({ valid: false, error: "Invalid address" });
            return;
        }
        const cart = await pool.query(`SELECT ci.*, p.price, p.name, p.stock_quantity, p.reserved_stock
       FROM cart_items ci JOIN products p ON p.id = ci.product_id WHERE ci.user_id = $1`, [req.userId]);
        if (cart.rowCount === 0) {
            res.status(400).json({ valid: false, error: "Cart is empty" });
            return;
        }
        let total = 0;
        for (const row of cart.rows) {
            const freeStock = Number(row.stock_quantity) - Number(row.reserved_stock);
            if (freeStock < Number(row.quantity)) {
                res.status(400).json({ valid: false, error: `Insufficient stock: ${row.name}` });
                return;
            }
            total += Number(row.price) * Number(row.quantity);
        }
        res.json({
            valid: true,
            address: addr.rows[0],
            line_items: cart.rows,
            total_amount: total,
            payment_method: "cod",
        });
    }
    catch (e) {
        next(e);
    }
});
router.post("/confirm", async (req, res, next) => {
    try {
        const body = validateSchema.parse(req.body);
        const addr = await pool.query(`SELECT id FROM addresses WHERE id = $1 AND user_id = $2`, [body.delivery_address_id, req.userId]);
        if (addr.rowCount === 0) {
            res.status(400).json({ error: "Invalid address" });
            return;
        }
        const cart = await pool.query(`SELECT ci.product_id, ci.quantity, p.price, p.stock_quantity, p.reserved_stock, p.name
       FROM cart_items ci JOIN products p ON p.id = ci.product_id WHERE ci.user_id = $1`, [req.userId]);
        if (cart.rowCount === 0) {
            res.status(400).json({ error: "Cart is empty" });
            return;
        }
        let total = 0;
        for (const row of cart.rows) {
            const freeStock = Number(row.stock_quantity) - Number(row.reserved_stock);
            if (freeStock < Number(row.quantity)) {
                res.status(400).json({ error: `Insufficient stock: ${row.name}` });
                return;
            }
            total += Number(row.price) * Number(row.quantity);
        }
        const orderId = randomUUID();
        const orderNumber = `ORD-${Date.now().toString(36).toUpperCase()}-${randomUUID().slice(0, 6).toUpperCase()}`;
        const client = await pool.connect();
        try {
            await client.query("BEGIN");
            await client.query(`INSERT INTO orders (id, user_id, order_number, total_amount, status, payment_method, payment_status,
          delivery_address_id, delivery_date, delivery_time_slot)
         VALUES ($1,$2,$3,$4,'pending','cod','pending',$5,$6,$7)`, [
                orderId,
                req.userId,
                orderNumber,
                total,
                body.delivery_address_id,
                body.delivery_date ?? null,
                body.delivery_time_slot ?? null,
            ]);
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
            await client.query(`INSERT INTO payments (order_id, amount, payment_method, status) VALUES ($1,$2,'cod','pending')`, [orderId, total]);
            await client.query(`DELETE FROM cart_items WHERE user_id = $1`, [req.userId]);
            await client.query("COMMIT");
            const ord = await pool.query(`SELECT * FROM orders WHERE id = $1`, [orderId]);
            res.status(201).json({ order: ord.rows[0], message: "Order confirmed. Pay on delivery." });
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
