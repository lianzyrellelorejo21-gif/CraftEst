import { Router } from "express";
import { randomUUID } from "crypto";
import { z } from "zod";
import { pool } from "../db/pool.js";
import { requireAuth } from "../middleware/authMiddleware.js";
const router = Router();
router.use(requireAuth);
const itemSchema = z.object({
    flower_id: z.string().uuid(),
    quantity: z.number().int().positive(),
    color_variant: z.string().optional(),
});
const addonSchema = z.object({
    addon_name: z.string().min(1),
    addon_type: z.string().min(1).default("addon"),
    addon_price: z.number().min(0),
});
const bouquetSchema = z.object({
    design_name: z.string().optional(),
    arrangement_style: z.string().min(1),
    vase_type: z.string().optional(),
    wrapping_type: z.string().optional(),
    special_instructions: z.string().optional(),
    items: z.array(itemSchema).min(1),
    add_ons: z.array(addonSchema).default([]),
    is_draft: z.boolean().default(true),
});
function calcFees(style, vase, wrapping) {
    const s = style.toLowerCase();
    const v = (vase ?? "").toLowerCase();
    const w = (wrapping ?? "").toLowerCase();
    const arrangementFee = s.includes("cascad") ? 300 : s.includes("premium") ? 400 : 200;
    const vaseFee = v.includes("gold") ? 500 : v.includes("ceramic") ? 250 : v.includes("glass") ? 150 : 0;
    const wrappingFee = w.includes("gold") ? 100 : w.includes("premium") ? 50 : w.includes("cellophane") ? 30 : w.includes("kraft") ? 20 : 0;
    return { arrangementFee, vaseFee, wrappingFee };
}
async function computePricing(items, style, vase, wrapping, addOns = []) {
    if (items.length === 0) {
        return { basePrice: 0, arrangementFee: 0, vaseFee: 0, wrappingFee: 0, addOnsFee: 0, totalPrice: 0 };
    }
    const ids = items.map((i) => i.flower_id);
    const q = await pool.query(`SELECT id, price_per_stem, available_stock, reserved_stock, name
     FROM flowers
     WHERE id = ANY($1::uuid[]) AND is_active = true`, [ids]);
    const byId = new Map();
    for (const row of q.rows) {
        byId.set(row.id, {
            price: Number(row.price_per_stem),
            stock: Number(row.available_stock),
            reserved: Number(row.reserved_stock),
            name: row.name,
        });
    }
    let basePrice = 0;
    for (const it of items) {
        const f = byId.get(it.flower_id);
        if (!f)
            throw new Error("One or more flowers are invalid/inactive");
        if (f.stock - f.reserved < it.quantity)
            throw new Error(`Insufficient stock for ${f.name}`);
        basePrice += f.price * it.quantity;
    }
    const { arrangementFee, vaseFee, wrappingFee } = calcFees(style, vase, wrapping);
    const addOnsFee = addOns.reduce((sum, a) => sum + Number(a.addon_price || 0), 0);
    const totalPrice = basePrice + arrangementFee + vaseFee + wrappingFee + addOnsFee;
    return { basePrice, arrangementFee, vaseFee, wrappingFee, addOnsFee, totalPrice };
}
router.post("/validate", async (req, res, next) => {
    try {
        const body = bouquetSchema.parse(req.body);
        const totalStems = body.items.reduce((sum, i) => sum + i.quantity, 0);
        if (totalStems < 3) {
            res.status(400).json({ valid: false, error: "Minimum 3 stems required" });
            return;
        }
        if (totalStems > 100) {
            res.status(400).json({ valid: false, error: "Maximum 100 stems allowed" });
            return;
        }
        await computePricing(body.items, body.arrangement_style, body.vase_type, body.wrapping_type, body.add_ons);
        res.json({ valid: true, total_stems: totalStems });
    }
    catch (e) {
        if (e instanceof Error) {
            res.status(400).json({ valid: false, error: e.message });
            return;
        }
        next(e);
    }
});
router.post("/price-calc", async (req, res, next) => {
    try {
        const body = bouquetSchema.parse(req.body);
        const pricing = await computePricing(body.items, body.arrangement_style, body.vase_type, body.wrapping_type, body.add_ons);
        res.json(pricing);
    }
    catch (e) {
        if (e instanceof Error) {
            res.status(400).json({ error: e.message });
            return;
        }
        next(e);
    }
});
router.post("/preview", async (_req, res) => {
    res.json({
        preview_image_url: "https://placehold.co/800x800/png?text=Bouquet+Preview",
        note: "Placeholder preview. Replace with real renderer/canvas service.",
    });
});
router.post("/", async (req, res, next) => {
    try {
        const body = bouquetSchema.parse(req.body);
        const pricing = await computePricing(body.items, body.arrangement_style, body.vase_type, body.wrapping_type, body.add_ons);
        const totalStems = body.items.reduce((sum, i) => sum + i.quantity, 0);
        const bouquetId = randomUUID();
        const client = await pool.connect();
        try {
            await client.query("BEGIN");
            await client.query(`INSERT INTO custom_bouquets
        (id, user_id, design_name, arrangement_style, total_stems, vase_type, wrapping_type, special_instructions,
         base_price, arrangement_fee, vase_fee, wrapping_fee, total_price, is_draft, status)
        VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15)`, [
                bouquetId,
                req.userId,
                body.design_name ?? null,
                body.arrangement_style,
                totalStems,
                body.vase_type ?? null,
                body.wrapping_type ?? null,
                body.special_instructions ?? null,
                pricing.basePrice,
                pricing.arrangementFee,
                pricing.vaseFee,
                pricing.wrappingFee,
                pricing.totalPrice,
                body.is_draft,
                body.is_draft ? "draft" : "pending",
            ]);
            for (const item of body.items) {
                const flower = await client.query(`SELECT price_per_stem FROM flowers WHERE id = $1`, [item.flower_id]);
                const unit = Number(flower.rows[0].price_per_stem);
                await client.query(`INSERT INTO bouquet_flower_items
          (custom_bouquet_id, flower_id, quantity, color_variant, unit_price, subtotal)
          VALUES ($1,$2,$3,$4,$5,$6)`, [bouquetId, item.flower_id, item.quantity, item.color_variant ?? null, unit, unit * item.quantity]);
            }
            for (const addon of body.add_ons) {
                await client.query(`INSERT INTO bouquet_addons (custom_bouquet_id, addon_name, addon_type, addon_price)
           VALUES ($1,$2,$3,$4)`, [bouquetId, addon.addon_name, addon.addon_type, addon.addon_price]);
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
        const q = await pool.query(`SELECT * FROM custom_bouquets WHERE id = $1`, [bouquetId]);
        res.status(201).json(q.rows[0]);
    }
    catch (e) {
        if (e instanceof Error) {
            res.status(400).json({ error: e.message });
            return;
        }
        next(e);
    }
});
router.get("/:id", async (req, res, next) => {
    try {
        const b = await pool.query(`SELECT * FROM custom_bouquets WHERE id = $1 AND user_id = $2`, [
            req.params.id,
            req.userId,
        ]);
        if (b.rowCount === 0) {
            res.status(404).json({ error: "Custom bouquet not found" });
            return;
        }
        const items = await pool.query(`SELECT bfi.*, f.name AS flower_name
       FROM bouquet_flower_items bfi
       JOIN flowers f ON f.id = bfi.flower_id
       WHERE bfi.custom_bouquet_id = $1`, [req.params.id]);
        const addOns = await pool.query(`SELECT * FROM bouquet_addons WHERE custom_bouquet_id = $1`, [req.params.id]);
        res.json({ ...b.rows[0], items: items.rows, add_ons: addOns.rows });
    }
    catch (e) {
        next(e);
    }
});
router.patch("/:id", async (req, res, next) => {
    try {
        const body = bouquetSchema.partial().parse(req.body);
        const own = await pool.query(`SELECT id, is_draft FROM custom_bouquets WHERE id = $1 AND user_id = $2`, [
            req.params.id,
            req.userId,
        ]);
        if (own.rowCount === 0) {
            res.status(404).json({ error: "Custom bouquet not found" });
            return;
        }
        if (!own.rows[0].is_draft) {
            res.status(400).json({ error: "Only draft bouquets can be updated" });
            return;
        }
        const fields = [];
        const values = [];
        let i = 1;
        const map = [
            ["design_name", "design_name"],
            ["arrangement_style", "arrangement_style"],
            ["vase_type", "vase_type"],
            ["wrapping_type", "wrapping_type"],
            ["special_instructions", "special_instructions"],
            ["is_draft", "is_draft"],
        ];
        for (const [k, col] of map) {
            const v = body[k];
            if (v !== undefined) {
                fields.push(`${col} = $${i++}`);
                values.push(v);
            }
        }
        fields.push("updated_at = NOW()");
        values.push(req.params.id, req.userId);
        if (fields.length > 1) {
            await pool.query(`UPDATE custom_bouquets SET ${fields.join(", ")} WHERE id = $${values.length - 1} AND user_id = $${values.length}`, values);
        }
        const q = await pool.query(`SELECT * FROM custom_bouquets WHERE id = $1`, [req.params.id]);
        res.json(q.rows[0]);
    }
    catch (e) {
        next(e);
    }
});
router.post("/:id/finalize", async (req, res, next) => {
    try {
        const q = await pool.query(`UPDATE custom_bouquets
       SET is_draft = false, status = 'pending', updated_at = NOW()
       WHERE id = $1 AND user_id = $2 AND is_draft = true
       RETURNING *`, [req.params.id, req.userId]);
        if (q.rowCount === 0) {
            res.status(404).json({ error: "Draft custom bouquet not found" });
            return;
        }
        res.json(q.rows[0]);
    }
    catch (e) {
        next(e);
    }
});
router.delete("/:id", async (req, res, next) => {
    try {
        const q = await pool.query(`DELETE FROM custom_bouquets WHERE id = $1 AND user_id = $2 AND is_draft = true RETURNING id`, [req.params.id, req.userId]);
        if (q.rowCount === 0) {
            res.status(404).json({ error: "Draft bouquet not found" });
            return;
        }
        res.json({ ok: true });
    }
    catch (e) {
        next(e);
    }
});
export default router;
