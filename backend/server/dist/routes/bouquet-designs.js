import { Router } from "express";
import { randomBytes } from "crypto";
import { z } from "zod";
import { pool } from "../db/pool.js";
import { requireAuth } from "../middleware/authMiddleware.js";
const router = Router();
const schema = z.object({
    design_name: z.string().min(1),
    description: z.string().optional(),
    flowers_composition: z.array(z.record(z.any())).default([]),
    arrangement_style: z.string().optional(),
    vase_type: z.string().optional(),
    wrapping_type: z.string().optional(),
    preview_image_url: z.string().optional(),
    is_template: z.boolean().default(false),
    is_public: z.boolean().default(false),
});
router.post("/", requireAuth, async (req, res, next) => {
    try {
        const body = schema.parse(req.body);
        const shareToken = randomBytes(16).toString("hex");
        const q = await pool.query(`INSERT INTO saved_bouquet_designs
      (user_id, design_name, description, flowers_composition, arrangement_style, vase_type, wrapping_type, preview_image_url, is_template, is_public, share_token)
      VALUES ($1,$2,$3,$4::jsonb,$5,$6,$7,$8,$9,$10,$11)
      RETURNING *`, [
            req.userId,
            body.design_name,
            body.description ?? null,
            JSON.stringify(body.flowers_composition),
            body.arrangement_style ?? null,
            body.vase_type ?? null,
            body.wrapping_type ?? null,
            body.preview_image_url ?? null,
            body.is_template,
            body.is_public,
            shareToken,
        ]);
        res.status(201).json(q.rows[0]);
    }
    catch (e) {
        next(e);
    }
});
router.get("/", requireAuth, async (req, res, next) => {
    try {
        const q = await pool.query(`SELECT * FROM saved_bouquet_designs WHERE user_id = $1 ORDER BY created_at DESC`, [req.userId]);
        res.json({ data: q.rows });
    }
    catch (e) {
        next(e);
    }
});
router.get("/public", async (_req, res, next) => {
    try {
        const q = await pool.query(`SELECT id, design_name, description, arrangement_style, vase_type, wrapping_type, preview_image_url, is_template, share_token, view_count, created_at
       FROM saved_bouquet_designs
       WHERE is_public = true OR is_template = true
       ORDER BY created_at DESC
       LIMIT 100`);
        res.json({ data: q.rows });
    }
    catch (e) {
        next(e);
    }
});
router.get("/:id/share", async (req, res, next) => {
    try {
        const q = await pool.query(`SELECT * FROM saved_bouquet_designs WHERE id = $1`, [req.params.id]);
        if (q.rowCount === 0) {
            res.status(404).json({ error: "Design not found" });
            return;
        }
        await pool.query(`UPDATE saved_bouquet_designs SET view_count = view_count + 1 WHERE id = $1`, [req.params.id]);
        res.json(q.rows[0]);
    }
    catch (e) {
        next(e);
    }
});
router.delete("/:id", requireAuth, async (req, res, next) => {
    try {
        const q = await pool.query(`DELETE FROM saved_bouquet_designs WHERE id = $1 AND user_id = $2 RETURNING id`, [req.params.id, req.userId]);
        if (q.rowCount === 0) {
            res.status(404).json({ error: "Design not found" });
            return;
        }
        res.json({ ok: true });
    }
    catch (e) {
        next(e);
    }
});
export default router;
