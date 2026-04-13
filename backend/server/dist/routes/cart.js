import { Router } from "express";
import { z } from "zod";
import { pool } from "../db/pool.js";
import { requireAuth } from "../middleware/authMiddleware.js";
const router = Router();
router.use(requireAuth);
router.get("/", async (req, res, next) => {
    try {
        const [productItems, customBouquets] = await Promise.all([
            pool.query(`SELECT ci.*, p.name, p.price, p.image_urls, p.stock_quantity
         FROM cart_items ci
         JOIN products p ON p.id = ci.product_id
         WHERE ci.user_id = $1
         ORDER BY ci.added_at DESC`, [req.userId]),
            pool.query(`SELECT ccb.id AS cart_custom_bouquet_id, cb.id AS custom_bouquet_id, cb.design_name, cb.arrangement_style, cb.total_stems, cb.total_price, cb.status
         FROM cart_custom_bouquets ccb
         JOIN custom_bouquets cb ON cb.id = ccb.custom_bouquet_id
         WHERE ccb.user_id = $1
         ORDER BY ccb.added_at DESC`, [req.userId]),
        ]);
        const productsSubtotal = productItems.rows.reduce((sum, r) => sum + Number(r.price) * Number(r.quantity), 0);
        const bouquetsSubtotal = customBouquets.rows.reduce((sum, r) => sum + Number(r.total_price), 0);
        res.json({
            data: {
                products: productItems.rows,
                custom_bouquets: customBouquets.rows,
            },
            summary: {
                products_subtotal: productsSubtotal,
                custom_bouquets_subtotal: bouquetsSubtotal,
                total: productsSubtotal + bouquetsSubtotal,
            },
        });
    }
    catch (e) {
        next(e);
    }
});
const addSchema = z.object({
    product_id: z.string().uuid(),
    quantity: z.number().int().positive().default(1),
});
router.post("/items", async (req, res, next) => {
    try {
        const body = addSchema.parse(req.body);
        const p = await pool.query(`SELECT id, stock_quantity, reserved_stock
       FROM products
       WHERE id = $1 AND is_active = true`, [body.product_id]);
        if (p.rowCount === 0) {
            res.status(404).json({ error: "Product not found" });
            return;
        }
        const upsert = await pool.query(`INSERT INTO cart_items (user_id, product_id, quantity)
       VALUES ($1, $2, $3)
       ON CONFLICT (user_id, product_id) DO UPDATE SET
         quantity = cart_items.quantity + EXCLUDED.quantity,
         updated_at = NOW()
       WHERE (
         SELECT (pr.stock_quantity - pr.reserved_stock)
         FROM products pr
         WHERE pr.id = cart_items.product_id
       ) >= (cart_items.quantity + EXCLUDED.quantity)
       RETURNING id, quantity`, [req.userId, body.product_id, body.quantity]);
        if (upsert.rowCount === 0) {
            res.status(400).json({ error: "Insufficient stock" });
            return;
        }
        res.status(201).json({ ok: true });
    }
    catch (e) {
        next(e);
    }
});
const addCustomBouquetSchema = z.object({
    custom_bouquet_id: z.string().uuid(),
});
router.post("/custom-bouquets", async (req, res, next) => {
    try {
        const body = addCustomBouquetSchema.parse(req.body);
        const b = await pool.query(`SELECT id, user_id, order_id, is_draft, status
       FROM custom_bouquets
       WHERE id = $1`, [body.custom_bouquet_id]);
        if (b.rowCount === 0) {
            res.status(404).json({ error: "Custom bouquet not found" });
            return;
        }
        const row = b.rows[0];
        if (row.user_id !== req.userId) {
            res.status(403).json({ error: "Not allowed to add this bouquet" });
            return;
        }
        if (row.is_draft) {
            res.status(400).json({ error: "Only finalized bouquets can be added to cart" });
            return;
        }
        if (row.order_id) {
            res.status(400).json({ error: "Bouquet is already attached to an order" });
            return;
        }
        await pool.query(`INSERT INTO cart_custom_bouquets (user_id, custom_bouquet_id)
       VALUES ($1, $2)
       ON CONFLICT (user_id, custom_bouquet_id) DO NOTHING`, [req.userId, body.custom_bouquet_id]);
        res.status(201).json({ ok: true });
    }
    catch (e) {
        next(e);
    }
});
const patchSchema = z.object({ quantity: z.number().int().positive() });
router.patch("/items/:itemId", async (req, res, next) => {
    try {
        const body = patchSchema.parse(req.body);
        const own = await pool.query(`SELECT ci.id, p.stock_quantity, p.reserved_stock FROM cart_items ci
       JOIN products p ON p.id = ci.product_id
       WHERE ci.id = $1 AND ci.user_id = $2`, [req.params.itemId, req.userId]);
        if (own.rowCount === 0) {
            res.status(404).json({ error: "Cart item not found" });
            return;
        }
        const freeStock = Number(own.rows[0].stock_quantity) - Number(own.rows[0].reserved_stock);
        if (freeStock < body.quantity) {
            res.status(400).json({ error: "Insufficient stock" });
            return;
        }
        await pool.query(`UPDATE cart_items SET quantity = $1, updated_at = NOW() WHERE id = $2 AND user_id = $3`, [body.quantity, req.params.itemId, req.userId]);
        res.json({ ok: true });
    }
    catch (e) {
        next(e);
    }
});
router.delete("/items/:itemId", async (req, res, next) => {
    try {
        const r = await pool.query(`DELETE FROM cart_items WHERE id = $1 AND user_id = $2 RETURNING id`, [
            req.params.itemId,
            req.userId,
        ]);
        if (r.rowCount === 0) {
            res.status(404).json({ error: "Cart item not found" });
            return;
        }
        res.json({ ok: true });
    }
    catch (e) {
        next(e);
    }
});
router.delete("/custom-bouquets/:customBouquetId", async (req, res, next) => {
    try {
        const q = await pool.query(`DELETE FROM cart_custom_bouquets
       WHERE user_id = $1 AND custom_bouquet_id = $2
       RETURNING id`, [req.userId, req.params.customBouquetId]);
        if (q.rowCount === 0) {
            res.status(404).json({ error: "Custom bouquet cart item not found" });
            return;
        }
        res.json({ ok: true });
    }
    catch (e) {
        next(e);
    }
});
router.delete("/", async (req, res, next) => {
    try {
        await pool.query(`DELETE FROM cart_items WHERE user_id = $1`, [req.userId]);
        await pool.query(`DELETE FROM cart_custom_bouquets WHERE user_id = $1`, [req.userId]);
        res.json({ ok: true });
    }
    catch (e) {
        next(e);
    }
});
export default router;
