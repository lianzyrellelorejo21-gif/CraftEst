import { Router } from "express";
import { z } from "zod";
import { pool } from "../db/pool.js";
import { requireAdmin, requireAuth } from "../middleware/authMiddleware.js";
const router = Router();
router.get("/:orderId", requireAuth, async (req, res, next) => {
    try {
        const r = await pool.query(`SELECT pay.* FROM payments pay
       JOIN orders o ON o.id = pay.order_id
       WHERE pay.order_id = $1 AND o.user_id = $2`, [req.params.orderId, req.userId]);
        if (r.rowCount === 0) {
            res.status(404).json({ error: "Payment not found" });
            return;
        }
        res.json(r.rows[0]);
    }
    catch (e) {
        next(e);
    }
});
const confirmPaymentSchema = z.object({
    amount: z.number().positive().optional(),
    notes: z.string().max(1000).optional(),
    delivery_personnel_id: z.string().uuid().optional(),
    payment_received_at: z.string().datetime().optional(),
});
router.post("/:orderId/confirm", requireAuth, requireAdmin, async (req, res, next) => {
    try {
        const body = confirmPaymentSchema.parse(req.body ?? {});
        const r = await pool.query(`SELECT id FROM orders WHERE id = $1`, [req.params.orderId]);
        if (r.rowCount === 0) {
            res.status(404).json({ error: "Order not found" });
            return;
        }
        if (body.delivery_personnel_id) {
            const dp = await pool.query(`SELECT id FROM delivery_personnel WHERE id = $1`, [body.delivery_personnel_id]);
            if (dp.rowCount === 0) {
                res.status(400).json({ error: "Delivery personnel not found" });
                return;
            }
        }
        const paymentRow = await pool.query(`SELECT amount FROM payments WHERE order_id = $1`, [req.params.orderId]);
        const collectedAmount = body.amount ?? Number(paymentRow.rows[0]?.amount ?? 0);
        const receivedAt = body.payment_received_at ?? new Date().toISOString();
        await pool.query(`UPDATE payments SET
         status = 'completed',
         notes = $2,
         collected_note = $2,
         payment_received_at = $3::timestamp,
         collected_amount = $4,
         collected_by_delivery_id = COALESCE($5, collected_by_delivery_id),
         updated_at = NOW()
       WHERE order_id = $1`, [req.params.orderId, body.notes ?? null, receivedAt, collectedAmount, body.delivery_personnel_id ?? null]);
        await pool.query(`UPDATE orders SET payment_status = 'completed', updated_at = NOW() WHERE id = $1`, [req.params.orderId]);
        const p = await pool.query(`SELECT * FROM payments WHERE order_id = $1`, [req.params.orderId]);
        res.json(p.rows[0]);
    }
    catch (e) {
        next(e);
    }
});
export default router;
