import { Router } from "express";
import { z } from "zod";
import { pool } from "../db/pool.js";
import { requireAuth } from "../middleware/authMiddleware.js";
const router = Router();
router.get("/", async (req, res, next) => {
    try {
        const page = Math.max(1, Number(req.query.page ?? 1));
        const limit = Math.min(50, Math.max(1, Number(req.query.limit ?? 20)));
        const offset = (page - 1) * limit;
        const category = req.query.category_id;
        const minPrice = Number(req.query.min_price ?? NaN);
        const maxPrice = Number(req.query.max_price ?? NaN);
        const minRating = Number(req.query.min_rating ?? NaN);
        const available = String(req.query.available ?? "").toLowerCase() === "true";
        const sortBy = String(req.query.sort_by ?? "newest").toLowerCase();
        let where = "WHERE p.is_active = true";
        const params = [];
        if (category) {
            params.push(category);
            where += ` AND p.category_id = $${params.length}`;
        }
        if (!Number.isNaN(minPrice)) {
            params.push(minPrice);
            where += ` AND p.price >= $${params.length}`;
        }
        if (!Number.isNaN(maxPrice)) {
            params.push(maxPrice);
            where += ` AND p.price <= $${params.length}`;
        }
        if (!Number.isNaN(minRating)) {
            params.push(minRating);
            where += ` AND p.rating >= $${params.length}`;
        }
        if (available) {
            where += ` AND (p.stock_quantity - COALESCE(p.reserved_stock, 0)) > 0`;
        }
        const sortClauseByKey = {
            newest: "p.created_at DESC",
            price_asc: "p.price ASC, p.created_at DESC",
            price_desc: "p.price DESC, p.created_at DESC",
            rating_desc: "p.rating DESC, p.review_count DESC, p.created_at DESC",
            name_asc: "p.name ASC",
            name_desc: "p.name DESC",
        };
        const orderBy = sortClauseByKey[sortBy] ?? sortClauseByKey.newest;
        const countR = await pool.query(`SELECT COUNT(*)::int AS c FROM products p ${where}`, params);
        const total = countR.rows[0].c;
        params.push(limit, offset);
        const r = await pool.query(`SELECT p.*, c.name AS category_name, c.slug AS category_slug
       FROM products p
       LEFT JOIN categories c ON c.id = p.category_id
       ${where}
       ORDER BY ${orderBy}
       LIMIT $${params.length - 1} OFFSET $${params.length}`, params);
        res.json({
            data: r.rows,
            meta: { page, limit, total, pages: Math.ceil(total / limit) },
        });
    }
    catch (e) {
        next(e);
    }
});
router.get("/search", async (req, res, next) => {
    try {
        const q = String(req.query.q ?? "").trim();
        const category = req.query.category_id?.trim();
        const minPrice = Number(req.query.min_price ?? NaN);
        const maxPrice = Number(req.query.max_price ?? NaN);
        const minRating = Number(req.query.min_rating ?? NaN);
        const available = String(req.query.available ?? "").toLowerCase() === "true";
        const sortBy = String(req.query.sort_by ?? "name_asc").toLowerCase();
        if (!q) {
            res.json({ data: [] });
            return;
        }
        const like = `%${q}%`;
        const params = [like];
        let where = `WHERE p.is_active = true AND (p.name ILIKE $1 OR p.description ILIKE $1)`;
        if (category) {
            params.push(category);
            where += ` AND p.category_id = $${params.length}`;
        }
        if (!Number.isNaN(minPrice)) {
            params.push(minPrice);
            where += ` AND p.price >= $${params.length}`;
        }
        if (!Number.isNaN(maxPrice)) {
            params.push(maxPrice);
            where += ` AND p.price <= $${params.length}`;
        }
        if (!Number.isNaN(minRating)) {
            params.push(minRating);
            where += ` AND p.rating >= $${params.length}`;
        }
        if (available) {
            where += ` AND (p.stock_quantity - COALESCE(p.reserved_stock, 0)) > 0`;
        }
        const sortClauseByKey = {
            newest: "p.created_at DESC",
            price_asc: "p.price ASC, p.created_at DESC",
            price_desc: "p.price DESC, p.created_at DESC",
            rating_desc: "p.rating DESC, p.review_count DESC, p.created_at DESC",
            name_asc: "p.name ASC",
            name_desc: "p.name DESC",
        };
        const orderBy = sortClauseByKey[sortBy] ?? sortClauseByKey.name_asc;
        const r = await pool.query(`SELECT p.*, c.name AS category_name
       FROM products p
       LEFT JOIN categories c ON c.id = p.category_id
       ${where}
       ORDER BY ${orderBy}
       LIMIT 50`, params);
        res.json({ data: r.rows });
    }
    catch (e) {
        next(e);
    }
});
router.get("/:id", async (req, res, next) => {
    try {
        const r = await pool.query(`SELECT p.*, c.name AS category_name, c.slug AS category_slug
       FROM products p
       LEFT JOIN categories c ON c.id = p.category_id
       WHERE p.id = $1`, [req.params.id]);
        if (r.rowCount === 0) {
            res.status(404).json({ error: "Product not found" });
            return;
        }
        res.json(r.rows[0]);
    }
    catch (e) {
        next(e);
    }
});
const reviewSchema = z.object({
    rating: z.number().int().min(1).max(5),
    comment: z.string().optional(),
});
router.get("/:id/reviews", async (req, res, next) => {
    try {
        const r = await pool.query(`SELECT r.*, u.first_name, u.last_name
       FROM reviews r
       JOIN users u ON u.id = r.user_id
       WHERE r.product_id = $1
       ORDER BY r.created_at DESC`, [req.params.id]);
        res.json({ data: r.rows });
    }
    catch (e) {
        next(e);
    }
});
router.post("/:id/reviews", requireAuth, async (req, res, next) => {
    try {
        const body = reviewSchema.parse(req.body);
        await pool.query(`INSERT INTO reviews (product_id, user_id, rating, comment)
       VALUES ($1, $2, $3, $4)
       ON CONFLICT (product_id, user_id) DO UPDATE SET
         rating = EXCLUDED.rating,
         comment = EXCLUDED.comment,
         updated_at = NOW()`, [req.params.id, req.userId, body.rating, body.comment ?? null]);
        const avg = await pool.query(`SELECT COALESCE(AVG(rating)::numeric(3,2),0) AS avg, COUNT(*)::int AS cnt FROM reviews WHERE product_id = $1`, [req.params.id]);
        await pool.query(`UPDATE products SET rating = $1, review_count = $2, updated_at = NOW() WHERE id = $3`, [avg.rows[0].avg, avg.rows[0].cnt, req.params.id]);
        res.status(201).json({ ok: true });
    }
    catch (e) {
        if (e.code === "23503") {
            res.status(404).json({ error: "Product not found" });
            return;
        }
        next(e);
    }
});
export default router;
