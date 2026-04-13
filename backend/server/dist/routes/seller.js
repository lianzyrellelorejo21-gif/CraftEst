import { Router } from "express";
import { z } from "zod";
import { pool } from "../db/pool.js";
import { requireAuth, requireSellerOrAdmin } from "../middleware/authMiddleware.js";
const router = Router();
router.use(requireAuth, requireSellerOrAdmin);
const BOUQUET_STATUS = [
    "pending",
    "acknowledged",
    "in_progress",
    "quality_check",
    "approved",
    "ready_for_delivery",
    "out_for_delivery",
    "delivered",
    "cancelled",
    "failed",
];
const bouquetTransitions = {
    pending: ["acknowledged", "cancelled", "failed"],
    acknowledged: ["in_progress", "cancelled", "failed"],
    in_progress: ["quality_check", "cancelled", "failed"],
    quality_check: ["approved", "in_progress", "cancelled", "failed"],
    approved: ["ready_for_delivery", "cancelled", "failed"],
    ready_for_delivery: ["out_for_delivery", "cancelled", "failed"],
    out_for_delivery: ["delivered", "failed"],
    delivered: [],
    cancelled: [],
    failed: [],
};
function normalizeStatus(input) {
    const s = input.toLowerCase();
    if (!BOUQUET_STATUS.includes(s)) {
        throw new Error(`Invalid custom bouquet status: ${input}`);
    }
    return s;
}
async function writeBouquetHistory(client, args) {
    await client.query(`INSERT INTO custom_bouquet_status_history
     (custom_bouquet_id, from_status, to_status, changed_by, changed_by_role, note)
     VALUES ($1, $2, $3, $4, $5, $6)`, [
        args.bouquetId,
        args.fromStatus,
        args.toStatus,
        args.changedBy,
        args.changedByRole,
        args.note ?? null,
    ]);
}
async function syncOrderStatusFromBouquet(client, args) {
    if (!args.orderId)
        return;
    const orderMap = {
        acknowledged: "processing",
        in_progress: "processing",
        ready_for_delivery: "ready",
        out_for_delivery: "out_for_delivery",
        delivered: "delivered",
        cancelled: "cancelled",
        failed: "failed",
    };
    const next = orderMap[args.bouquetStatus];
    if (!next)
        return;
    const currentQ = await client.query(`SELECT status FROM orders WHERE id = $1`, [args.orderId]);
    if (currentQ.rowCount === 0)
        return;
    const current = String(currentQ.rows[0].status ?? "");
    if (current === next)
        return;
    await client.query(`UPDATE orders SET status = $1, updated_at = NOW() WHERE id = $2`, [next, args.orderId]);
    await client.query(`INSERT INTO order_status_history (order_id, from_status, to_status, changed_by, changed_by_role, note)
     VALUES ($1, $2, $3, $4, $5, $6)`, [args.orderId, current, next, args.changedBy, args.changedByRole, args.note ?? null]);
}
router.get("/overview", async (req, res, next) => {
    try {
        const [products, lowStock, totalOrders, pendingOrders, todayOrders, todayRevenue, customQueue] = await Promise.all([
            pool.query(`SELECT COUNT(*)::int AS n FROM products WHERE is_active = true`),
            pool.query(`SELECT COUNT(*)::int AS n
           FROM products
           WHERE is_active = true
             AND (stock_quantity - reserved_stock) <= 5`),
            pool.query(`SELECT COUNT(*)::int AS n FROM orders`),
            pool.query(`SELECT COUNT(*)::int AS n FROM orders WHERE status = 'pending'`),
            pool.query(`SELECT COUNT(*)::int AS n FROM orders WHERE created_at::date = CURRENT_DATE`),
            pool.query(`SELECT COALESCE(SUM(total_amount), 0)::numeric(12,2) AS total
           FROM orders
           WHERE created_at::date = CURRENT_DATE`),
            pool.query(`SELECT COUNT(*)::int AS n
           FROM custom_bouquets
           WHERE order_id IS NOT NULL
             AND status NOT IN ('delivered', 'cancelled', 'failed')`),
        ]);
        res.json({
            actor: {
                user_id: req.userId,
                email: req.userEmail,
                role: req.userRole,
            },
            totals: {
                active_products: products.rows[0].n,
                low_stock_products: lowStock.rows[0].n,
                all_orders: totalOrders.rows[0].n,
                pending_orders: pendingOrders.rows[0].n,
                today_orders: todayOrders.rows[0].n,
                today_revenue: todayRevenue.rows[0].total,
                custom_bouquets_in_queue: customQueue.rows[0].n,
            },
        });
    }
    catch (e) {
        next(e);
    }
});
router.get("/custom-bouquets", async (req, res, next) => {
    try {
        const page = Math.max(1, Number(req.query.page ?? 1));
        const limit = Math.min(100, Math.max(1, Number(req.query.limit ?? 20)));
        const offset = (page - 1) * limit;
        const statusRaw = req.query.status?.trim();
        const params = [];
        let where = "WHERE cb.order_id IS NOT NULL";
        if (statusRaw) {
            const status = normalizeStatus(statusRaw);
            params.push(status);
            where += ` AND cb.status = $${params.length}`;
        }
        const count = await pool.query(`SELECT COUNT(*)::int AS n
       FROM custom_bouquets cb
       ${where}`, params);
        params.push(limit, offset);
        const rows = await pool.query(`SELECT cb.id, cb.order_id, cb.design_name, cb.arrangement_style, cb.total_stems, cb.total_price,
              cb.status, cb.quality_photo_url, cb.quality_checked_at, cb.customer_approved_at,
              cb.created_at, cb.updated_at,
              o.order_number, o.status AS order_status,
              u.first_name, u.last_name
       FROM custom_bouquets cb
       JOIN orders o ON o.id = cb.order_id
       JOIN users u ON u.id = o.user_id
       ${where}
       ORDER BY cb.updated_at DESC
       LIMIT $${params.length - 1} OFFSET $${params.length}`, params);
        res.json({
            data: rows.rows,
            meta: {
                page,
                limit,
                total: count.rows[0].n,
            },
        });
    }
    catch (e) {
        if (e instanceof Error && e.message.startsWith("Invalid custom bouquet status")) {
            res.status(400).json({ error: e.message });
            return;
        }
        next(e);
    }
});
router.get("/custom-bouquets/summary", async (_req, res, next) => {
    try {
        const [countsByStatus, urgentQueue] = await Promise.all([
            pool.query(`SELECT status, COUNT(*)::int AS count
         FROM custom_bouquets
         WHERE order_id IS NOT NULL
         GROUP BY status`),
            pool.query(`SELECT COUNT(*)::int AS n
         FROM custom_bouquets
         WHERE order_id IS NOT NULL
           AND status IN ('pending', 'acknowledged', 'in_progress', 'quality_check', 'approved')`),
        ]);
        const statusCounts = Object.fromEntries(countsByStatus.rows.map((r) => [String(r.status), Number(r.count ?? 0)]));
        res.json({
            status_counts: statusCounts,
            urgent_queue: urgentQueue.rows[0].n,
        });
    }
    catch (e) {
        next(e);
    }
});
router.get("/custom-bouquets/:id", async (req, res, next) => {
    try {
        const bouquet = await pool.query(`SELECT cb.*, o.order_number, o.status AS order_status, o.payment_status,
              u.first_name, u.last_name, u.email
       FROM custom_bouquets cb
       JOIN orders o ON o.id = cb.order_id
       JOIN users u ON u.id = o.user_id
       WHERE cb.id = $1`, [req.params.id]);
        if (bouquet.rowCount === 0) {
            res.status(404).json({ error: "Custom bouquet not found" });
            return;
        }
        const [items, addOns, history] = await Promise.all([
            pool.query(`SELECT bfi.*, f.name AS flower_name
         FROM bouquet_flower_items bfi
         JOIN flowers f ON f.id = bfi.flower_id
         WHERE bfi.custom_bouquet_id = $1`, [req.params.id]),
            pool.query(`SELECT * FROM bouquet_addons WHERE custom_bouquet_id = $1`, [req.params.id]),
            pool.query(`SELECT from_status, to_status, changed_by_role, note, created_at
         FROM custom_bouquet_status_history
         WHERE custom_bouquet_id = $1
         ORDER BY created_at ASC`, [req.params.id]),
        ]);
        res.json({
            ...bouquet.rows[0],
            items: items.rows,
            add_ons: addOns.rows,
            status_history: history.rows,
        });
    }
    catch (e) {
        next(e);
    }
});
const statusPatchSchema = z.object({
    status: z.string().min(1),
    note: z.string().max(255).optional(),
});
router.patch("/custom-bouquets/:id/status", async (req, res, next) => {
    try {
        const body = statusPatchSchema.parse(req.body);
        const nextStatus = normalizeStatus(body.status);
        const client = await pool.connect();
        try {
            await client.query("BEGIN");
            const q = await client.query(`SELECT id, order_id, status
         FROM custom_bouquets
         WHERE id = $1`, [req.params.id]);
            if (q.rowCount === 0) {
                await client.query("ROLLBACK");
                res.status(404).json({ error: "Custom bouquet not found" });
                return;
            }
            const row = q.rows[0];
            const current = normalizeStatus(row.status);
            if (current === nextStatus) {
                await client.query("ROLLBACK");
                res.status(200).json({ id: row.id, status: current, unchanged: true });
                return;
            }
            if (!bouquetTransitions[current].includes(nextStatus)) {
                await client.query("ROLLBACK");
                res.status(409).json({ error: `Invalid transition from ${current} to ${nextStatus}` });
                return;
            }
            await client.query(`UPDATE custom_bouquets
         SET status = $1,
             prepared_by = COALESCE(prepared_by, $2),
             quality_checked_at = CASE WHEN $1 = 'quality_check' THEN NOW() ELSE quality_checked_at END,
             customer_approved_at = CASE WHEN $1 = 'approved' THEN NOW() ELSE customer_approved_at END,
             updated_at = NOW()
         WHERE id = $3`, [nextStatus, req.userId ?? null, row.id]);
            await writeBouquetHistory(client, {
                bouquetId: row.id,
                fromStatus: current,
                toStatus: nextStatus,
                changedBy: req.userId ?? null,
                changedByRole: req.userRole ?? "seller",
                note: body.note ?? null,
            });
            await syncOrderStatusFromBouquet(client, {
                orderId: row.order_id,
                bouquetStatus: nextStatus,
                changedBy: req.userId ?? null,
                changedByRole: req.userRole ?? "seller",
                note: body.note ?? `Bouquet moved to ${nextStatus}`,
            });
            await client.query("COMMIT");
            const updated = await pool.query(`SELECT * FROM custom_bouquets WHERE id = $1`, [row.id]);
            res.json(updated.rows[0]);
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
        if (e instanceof Error && e.message.startsWith("Invalid custom bouquet status")) {
            res.status(400).json({ error: e.message });
            return;
        }
        next(e);
    }
});
const qualityPhotoSchema = z.object({
    photo_url: z.string().url(),
    notes: z.string().max(1000).optional(),
});
router.post("/custom-bouquets/:id/quality-photo", async (req, res, next) => {
    try {
        const body = qualityPhotoSchema.parse(req.body);
        const client = await pool.connect();
        try {
            await client.query("BEGIN");
            const q = await client.query(`SELECT id, order_id, status FROM custom_bouquets WHERE id = $1`, [req.params.id]);
            if (q.rowCount === 0) {
                await client.query("ROLLBACK");
                res.status(404).json({ error: "Custom bouquet not found" });
                return;
            }
            const row = q.rows[0];
            const current = normalizeStatus(row.status);
            if (!["in_progress", "quality_check", "approved"].includes(current)) {
                await client.query("ROLLBACK");
                res.status(409).json({ error: "Quality photo can only be uploaded during in-progress/quality-check states" });
                return;
            }
            const nextStatus = current === "approved" ? "approved" : "quality_check";
            await client.query(`UPDATE custom_bouquets
         SET quality_photo_url = $1,
             quality_notes = $2,
             quality_checked_at = NOW(),
             status = $3,
             updated_at = NOW()
         WHERE id = $4`, [body.photo_url, body.notes ?? null, nextStatus, row.id]);
            if (current !== nextStatus) {
                await writeBouquetHistory(client, {
                    bouquetId: row.id,
                    fromStatus: current,
                    toStatus: nextStatus,
                    changedBy: req.userId ?? null,
                    changedByRole: req.userRole ?? "seller",
                    note: body.notes ?? "Quality photo uploaded",
                });
            }
            await client.query("COMMIT");
            const updated = await pool.query(`SELECT * FROM custom_bouquets WHERE id = $1`, [row.id]);
            res.json(updated.rows[0]);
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
const approvalSchema = z.object({
    approved: z.boolean(),
    note: z.string().max(255).optional(),
});
router.post("/custom-bouquets/:id/customer-approval", async (req, res, next) => {
    try {
        const body = approvalSchema.parse(req.body);
        const client = await pool.connect();
        try {
            await client.query("BEGIN");
            const q = await client.query(`SELECT id, order_id, status
         FROM custom_bouquets
         WHERE id = $1`, [req.params.id]);
            if (q.rowCount === 0) {
                await client.query("ROLLBACK");
                res.status(404).json({ error: "Custom bouquet not found" });
                return;
            }
            const row = q.rows[0];
            const current = normalizeStatus(row.status);
            if (current !== "quality_check" && current !== "approved") {
                await client.query("ROLLBACK");
                res.status(409).json({ error: "Customer approval can only be recorded during quality check" });
                return;
            }
            const nextStatus = body.approved ? "approved" : "in_progress";
            if (current !== nextStatus) {
                await client.query(`UPDATE custom_bouquets
           SET status = $1,
               customer_approved_at = CASE WHEN $1 = 'approved' THEN NOW() ELSE NULL END,
               updated_at = NOW()
           WHERE id = $2`, [nextStatus, row.id]);
                await writeBouquetHistory(client, {
                    bouquetId: row.id,
                    fromStatus: current,
                    toStatus: nextStatus,
                    changedBy: req.userId ?? null,
                    changedByRole: req.userRole ?? "seller",
                    note: body.note ?? (body.approved ? "Customer approved design" : "Customer requested revisions"),
                });
            }
            await syncOrderStatusFromBouquet(client, {
                orderId: row.order_id,
                bouquetStatus: nextStatus,
                changedBy: req.userId ?? null,
                changedByRole: req.userRole ?? "seller",
                note: body.note ?? "Customer approval updated",
            });
            await client.query("COMMIT");
            const updated = await pool.query(`SELECT * FROM custom_bouquets WHERE id = $1`, [row.id]);
            res.json(updated.rows[0]);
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
