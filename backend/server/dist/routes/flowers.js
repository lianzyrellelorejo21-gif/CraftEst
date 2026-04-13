import { Router } from "express";
import { z } from "zod";
import { pool } from "../db/pool.js";
import { requireAdmin, requireAuth } from "../middleware/authMiddleware.js";
const router = Router();
router.get("/", async (req, res, next) => {
    try {
        const category = req.query.category?.trim();
        const premium = req.query.premium;
        const params = [];
        let where = "WHERE is_active = true";
        if (category) {
            params.push(category);
            where += ` AND category = $${params.length}`;
        }
        if (premium === "true" || premium === "false") {
            params.push(premium === "true");
            where += ` AND is_premium = $${params.length}`;
        }
        const q = await pool.query(`SELECT *
       FROM flowers
       ${where}
       ORDER BY created_at DESC
       LIMIT 200`, params);
        res.json({ data: q.rows });
    }
    catch (e) {
        next(e);
    }
});
router.get("/search", async (req, res, next) => {
    try {
        const s = String(req.query.q ?? "").trim();
        if (!s) {
            res.json({ data: [] });
            return;
        }
        const q = await pool.query(`SELECT * FROM flowers
       WHERE is_active = true
         AND (name ILIKE $1 OR category ILIKE $1 OR COALESCE(description,'') ILIKE $1)
       ORDER BY name
       LIMIT 100`, [`%${s}%`]);
        res.json({ data: q.rows });
    }
    catch (e) {
        next(e);
    }
});
router.get("/category/:category", async (req, res, next) => {
    try {
        const q = await pool.query(`SELECT * FROM flowers
       WHERE is_active = true AND category = $1
       ORDER BY name`, [req.params.category]);
        res.json({ data: q.rows });
    }
    catch (e) {
        next(e);
    }
});
router.get("/:id", async (req, res, next) => {
    try {
        const q = await pool.query(`SELECT * FROM flowers WHERE id = $1`, [req.params.id]);
        if (q.rowCount === 0) {
            res.status(404).json({ error: "Flower not found" });
            return;
        }
        res.json(q.rows[0]);
    }
    catch (e) {
        next(e);
    }
});
const adminFlowerSchema = z.object({
    name: z.string().min(1),
    description: z.string().optional(),
    category: z.string().min(1),
    subcategory: z.string().optional(),
    price_per_stem: z.number().positive(),
    available_stock: z.number().int().min(0).default(0),
    colors: z.array(z.string()).default([]),
    image_url: z.string().optional(),
    thumbnail_url: z.string().optional(),
    season: z.string().optional(),
    care_instructions: z.string().optional(),
    is_premium: z.boolean().default(false),
    is_active: z.boolean().default(true),
});
router.post("/", requireAuth, requireAdmin, async (req, res, next) => {
    try {
        const body = adminFlowerSchema.parse(req.body);
        const q = await pool.query(`INSERT INTO flowers
      (name, description, category, subcategory, price_per_stem, available_stock, colors, image_url, thumbnail_url, season, care_instructions, is_premium, is_active)
      VALUES ($1,$2,$3,$4,$5,$6,$7::jsonb,$8,$9,$10,$11,$12,$13)
      RETURNING *`, [
            body.name,
            body.description ?? null,
            body.category,
            body.subcategory ?? null,
            body.price_per_stem,
            body.available_stock,
            JSON.stringify(body.colors),
            body.image_url ?? null,
            body.thumbnail_url ?? null,
            body.season ?? null,
            body.care_instructions ?? null,
            body.is_premium,
            body.is_active,
        ]);
        res.status(201).json(q.rows[0]);
    }
    catch (e) {
        next(e);
    }
});
export default router;
