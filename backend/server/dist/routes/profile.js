import { Router } from "express";
import { z } from "zod";
import { pool } from "../db/pool.js";
import { requireAuth } from "../middleware/authMiddleware.js";
import { hashPassword, verifyPassword } from "../utils/password.js";
const router = Router();
router.use(requireAuth);
router.get("/", async (req, res, next) => {
    try {
        const r = await pool.query(`SELECT id, email, role, phone_number, first_name, last_name, created_at, last_login FROM users WHERE id = $1`, [req.userId]);
        if (r.rowCount === 0) {
            res.status(404).json({ error: "Not found" });
            return;
        }
        res.json(r.rows[0]);
    }
    catch (e) {
        next(e);
    }
});
const patchSchema = z.object({
    phone_number: z.string().optional(),
    first_name: z.string().optional(),
    last_name: z.string().optional(),
});
router.patch("/", async (req, res, next) => {
    try {
        const body = patchSchema.parse(req.body);
        const fields = [];
        const vals = [];
        let i = 1;
        if (body.phone_number !== undefined) {
            fields.push(`phone_number = $${i++}`);
            vals.push(body.phone_number);
        }
        if (body.first_name !== undefined) {
            fields.push(`first_name = $${i++}`);
            vals.push(body.first_name);
        }
        if (body.last_name !== undefined) {
            fields.push(`last_name = $${i++}`);
            vals.push(body.last_name);
        }
        if (fields.length === 0) {
            res.json({ ok: true });
            return;
        }
        fields.push(`updated_at = NOW()`);
        vals.push(req.userId);
        await pool.query(`UPDATE users SET ${fields.join(", ")} WHERE id = $${i}`, vals);
        const r = await pool.query(`SELECT id, email, role, phone_number, first_name, last_name, created_at FROM users WHERE id = $1`, [req.userId]);
        res.json(r.rows[0]);
    }
    catch (e) {
        next(e);
    }
});
const pwdSchema = z.object({
    current_password: z.string(),
    new_password: z.string().min(8),
});
router.post("/change-password", async (req, res, next) => {
    try {
        const body = pwdSchema.parse(req.body);
        const r = await pool.query(`SELECT password_hash FROM users WHERE id = $1`, [req.userId]);
        const ok = await verifyPassword(body.current_password, r.rows[0].password_hash);
        if (!ok) {
            res.status(400).json({ error: "Current password incorrect" });
            return;
        }
        const h = await hashPassword(body.new_password);
        await pool.query(`UPDATE users SET password_hash = $1, updated_at = NOW() WHERE id = $2`, [h, req.userId]);
        res.json({ ok: true });
    }
    catch (e) {
        next(e);
    }
});
export default router;
