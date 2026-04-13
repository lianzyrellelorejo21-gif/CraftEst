import { Router } from "express";
import { z } from "zod";
import { pool } from "../db/pool.js";
import { requireAuth } from "../middleware/authMiddleware.js";
const router = Router();
router.use(requireAuth);
router.get("/", async (req, res, next) => {
    try {
        const r = await pool.query(`SELECT * FROM addresses WHERE user_id = $1 ORDER BY is_default DESC, created_at DESC`, [req.userId]);
        res.json({ data: r.rows });
    }
    catch (e) {
        next(e);
    }
});
const addrSchema = z.object({
    label: z.string().optional(),
    street_address: z.string().min(1),
    city: z.string().min(1),
    state: z.string().optional(),
    postal_code: z.string().optional(),
    country: z.string().optional(),
    latitude: z.number().optional(),
    longitude: z.number().optional(),
    is_default: z.boolean().optional(),
});
router.post("/", async (req, res, next) => {
    try {
        const body = addrSchema.parse(req.body);
        if (body.is_default) {
            await pool.query(`UPDATE addresses SET is_default = false WHERE user_id = $1`, [req.userId]);
        }
        const r = await pool.query(`INSERT INTO addresses (user_id, label, street_address, city, state, postal_code, country, latitude, longitude, is_default)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10)
       RETURNING *`, [
            req.userId,
            body.label ?? null,
            body.street_address,
            body.city,
            body.state ?? null,
            body.postal_code ?? null,
            body.country ?? "Philippines",
            body.latitude ?? null,
            body.longitude ?? null,
            body.is_default ?? false,
        ]);
        res.status(201).json(r.rows[0]);
    }
    catch (e) {
        next(e);
    }
});
router.patch("/:id", async (req, res, next) => {
    try {
        const body = addrSchema.partial().parse(req.body);
        const own = await pool.query(`SELECT id FROM addresses WHERE id = $1 AND user_id = $2`, [
            req.params.id,
            req.userId,
        ]);
        if (own.rowCount === 0) {
            res.status(404).json({ error: "Not found" });
            return;
        }
        if (body.is_default) {
            await pool.query(`UPDATE addresses SET is_default = false WHERE user_id = $1`, [req.userId]);
        }
        const keys = Object.keys(body).filter((k) => body[k] !== undefined);
        if (keys.length === 0) {
            const r = await pool.query(`SELECT * FROM addresses WHERE id = $1`, [req.params.id]);
            res.json(r.rows[0]);
            return;
        }
        const sets = keys.map((k, i) => `${k} = $${i + 1}`).join(", ");
        const vals = keys.map((k) => body[k]);
        vals.push(req.params.id, req.userId);
        await pool.query(`UPDATE addresses SET ${sets}, updated_at = NOW() WHERE id = $${vals.length - 1} AND user_id = $${vals.length}`, vals);
        const r = await pool.query(`SELECT * FROM addresses WHERE id = $1`, [req.params.id]);
        res.json(r.rows[0]);
    }
    catch (e) {
        next(e);
    }
});
router.delete("/:id", async (req, res, next) => {
    try {
        const r = await pool.query(`DELETE FROM addresses WHERE id = $1 AND user_id = $2 RETURNING id`, [
            req.params.id,
            req.userId,
        ]);
        if (r.rowCount === 0) {
            res.status(404).json({ error: "Not found" });
            return;
        }
        res.json({ ok: true });
    }
    catch (e) {
        next(e);
    }
});
export default router;
