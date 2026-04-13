import { Router } from "express";
import { z } from "zod";
import { pool } from "../db/pool.js";
import { requireAdmin, requireAuth } from "../middleware/authMiddleware.js";
import { env } from "../config/env.js";
const router = Router();
router.use(requireAuth, requireAdmin);
router.get("/users", async (_req, res, next) => {
    try {
        const r = await pool.query(`SELECT id, email, first_name, last_name, role, is_active, created_at
       FROM users
       ORDER BY created_at DESC`);
        res.json({ data: r.rows });
    }
    catch (e) {
        next(e);
    }
});
async function buildDashboardSnapshot() {
    const [users, products, flowers, orders, revenue, pendingOrders, customOrders, seller, recentOrders] = await Promise.all([
        pool.query(`SELECT COUNT(*)::int AS n FROM users`),
        pool.query(`SELECT COUNT(*)::int AS n FROM products WHERE is_active = true`),
        pool.query(`SELECT COUNT(*)::int AS n FROM flowers WHERE is_active = true`),
        pool.query(`SELECT COUNT(*)::int AS n FROM orders`),
        pool.query(`SELECT COALESCE(SUM(total_amount), 0)::numeric(12,2) AS total FROM orders WHERE status = 'delivered'`),
        pool.query(`SELECT COUNT(*)::int AS n FROM orders WHERE status = 'pending'`),
        pool.query(`SELECT COUNT(*)::int AS n FROM custom_bouquets WHERE order_id IS NOT NULL`),
        pool.query(`SELECT id, email, first_name, last_name, created_at
       FROM users
       WHERE role = 'seller'
       LIMIT 1`),
        pool.query(`SELECT o.id, o.order_number, o.total_amount, o.status, o.payment_status, o.created_at,
              u.first_name, u.last_name, u.email
       FROM orders o
       JOIN users u ON u.id = o.user_id
       ORDER BY o.created_at DESC
       LIMIT 10`),
    ]);
    return {
        totals: {
            users: users.rows[0].n,
            active_products: products.rows[0].n,
            active_flowers: flowers.rows[0].n,
            orders: orders.rows[0].n,
            delivered_revenue: revenue.rows[0].total,
            pending_orders: pendingOrders.rows[0].n,
            custom_bouquet_orders: customOrders.rows[0].n,
        },
        seller: seller.rowCount ? seller.rows[0] : null,
        recent_orders: recentOrders.rows,
    };
}
router.get("/overview", async (_req, res, next) => {
    try {
        res.json(await buildDashboardSnapshot());
    }
    catch (e) {
        next(e);
    }
});
router.get("/dashboard", async (_req, res, next) => {
    try {
        res.json(await buildDashboardSnapshot());
    }
    catch (e) {
        next(e);
    }
});
router.get("/dashboard/today", async (_req, res, next) => {
    try {
        const [todayOrders, todayRevenue, pending, recent] = await Promise.all([
            pool.query(`SELECT COUNT(*)::int AS n FROM orders WHERE created_at::date = CURRENT_DATE`),
            pool.query(`SELECT COALESCE(SUM(total_amount), 0)::numeric(12,2) AS total FROM orders WHERE created_at::date = CURRENT_DATE`),
            pool.query(`SELECT COUNT(*)::int AS n FROM orders WHERE status = 'pending'`),
            pool.query(`SELECT o.id, o.order_number, o.total_amount, o.status, o.created_at, u.first_name, u.last_name
         FROM orders o
         JOIN users u ON u.id = o.user_id
         ORDER BY o.created_at DESC
         LIMIT 5`),
        ]);
        res.json({
            today: {
                orders: todayOrders.rows[0].n,
                revenue: todayRevenue.rows[0].total,
                pending_orders: pending.rows[0].n,
            },
            recent_orders: recent.rows,
        });
    }
    catch (e) {
        next(e);
    }
});
router.get("/orders", async (req, res, next) => {
    try {
        const page = Math.max(1, Number(req.query.page ?? 1));
        const limit = Math.min(100, Math.max(1, Number(req.query.limit ?? 20)));
        const offset = (page - 1) * limit;
        const status = req.query.status?.trim();
        const type = req.query.type?.trim(); // custom|regular
        const params = [];
        let where = "WHERE 1=1";
        if (status) {
            params.push(status);
            where += ` AND o.status = $${params.length}`;
        }
        if (type === "custom") {
            where += " AND EXISTS (SELECT 1 FROM custom_bouquets cb WHERE cb.order_id = o.id)";
        }
        if (type === "regular") {
            where += " AND NOT EXISTS (SELECT 1 FROM custom_bouquets cb WHERE cb.order_id = o.id)";
        }
        const count = await pool.query(`SELECT COUNT(*)::int AS n
       FROM orders o
       ${where}`, params);
        params.push(limit, offset);
        const rows = await pool.query(`SELECT o.id, o.order_number, o.total_amount, o.status, o.payment_status, o.created_at,
              u.first_name, u.last_name, u.email,
              EXISTS (SELECT 1 FROM custom_bouquets cb WHERE cb.order_id = o.id) AS is_custom
       FROM orders o
       JOIN users u ON u.id = o.user_id
       ${where}
       ORDER BY o.created_at DESC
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
        next(e);
    }
});
router.get("/inventory/low-stock", async (_req, res, next) => {
    try {
        const rows = await pool.query(`SELECT id, name, stock_quantity, reserved_stock, (stock_quantity - COALESCE(reserved_stock, 0)) AS available
       FROM products
       WHERE is_active = true
         AND (stock_quantity - COALESCE(reserved_stock, 0)) <= 5
       ORDER BY available ASC, name ASC`);
        res.json({ data: rows.rows });
    }
    catch (e) {
        next(e);
    }
});
router.get("/inventory", async (req, res, next) => {
    try {
        const page = Math.max(1, Number(req.query.page ?? 1));
        const limit = Math.min(100, Math.max(1, Number(req.query.limit ?? 30)));
        const offset = (page - 1) * limit;
        const count = await pool.query(`SELECT COUNT(*)::int AS n
       FROM products
       WHERE is_active = true`);
        const rows = await pool.query(`SELECT id, name, stock_quantity, reserved_stock, (stock_quantity - COALESCE(reserved_stock, 0)) AS available,
              price, updated_at
       FROM products
       WHERE is_active = true
       ORDER BY name ASC
       LIMIT $1 OFFSET $2`, [limit, offset]);
        res.json({
            data: rows.rows,
            meta: { page, limit, total: count.rows[0].n },
        });
    }
    catch (e) {
        next(e);
    }
});
const adjustInventorySchema = z.object({
    quantity_delta: z.number().int().refine((v) => v !== 0, {
        message: "quantity_delta cannot be zero",
    }),
    reason: z.string().max(255).optional(),
});
router.patch("/inventory/:productId", async (req, res, next) => {
    try {
        const body = adjustInventorySchema.parse(req.body);
        const product = await pool.query(`SELECT id, stock_quantity, reserved_stock
       FROM products
       WHERE id = $1 AND is_active = true`, [req.params.productId]);
        if (product.rowCount === 0) {
            res.status(404).json({ error: "Product not found" });
            return;
        }
        const currentStock = Number(product.rows[0].stock_quantity);
        const reserved = Number(product.rows[0].reserved_stock);
        const nextStock = currentStock + body.quantity_delta;
        if (nextStock < 0) {
            res.status(400).json({ error: "Stock cannot go below zero" });
            return;
        }
        if (nextStock < reserved) {
            res.status(409).json({
                error: "Cannot set stock below reserved quantity",
            });
            return;
        }
        await pool.query(`UPDATE products
       SET stock_quantity = $1, updated_at = NOW()
       WHERE id = $2`, [nextStock, req.params.productId]);
        await pool.query(`INSERT INTO inventory_transactions (product_id, quantity_delta, reason, created_by)
       VALUES ($1, $2, $3, $4)`, [req.params.productId, body.quantity_delta, body.reason ?? null, req.userId ?? null]);
        const updated = await pool.query(`SELECT id, name, stock_quantity, reserved_stock, (stock_quantity - COALESCE(reserved_stock, 0)) AS available,
              price, updated_at
       FROM products
       WHERE id = $1`, [req.params.productId]);
        res.json(updated.rows[0]);
    }
    catch (e) {
        next(e);
    }
});
router.get("/inventory/history", async (req, res, next) => {
    try {
        const limit = Math.min(200, Math.max(1, Number(req.query.limit ?? 50)));
        const rows = await pool.query(`SELECT it.id, it.product_id, p.name AS product_name, it.quantity_delta, it.reason, it.created_at,
              u.email AS created_by_email
       FROM inventory_transactions it
       JOIN products p ON p.id = it.product_id
       LEFT JOIN users u ON u.id = it.created_by
       ORDER BY it.created_at DESC
       LIMIT $1`, [limit]);
        res.json({ data: rows.rows });
    }
    catch (e) {
        next(e);
    }
});
router.get("/customers", async (req, res, next) => {
    try {
        const page = Math.max(1, Number(req.query.page ?? 1));
        const limit = Math.min(100, Math.max(1, Number(req.query.limit ?? 20)));
        const offset = (page - 1) * limit;
        const search = req.query.search?.trim().toLowerCase();
        const params = [];
        let where = "WHERE u.role = 'customer'";
        if (search) {
            params.push(`%${search}%`);
            where += ` AND (LOWER(u.email) LIKE $${params.length} OR LOWER(u.first_name) LIKE $${params.length} OR LOWER(u.last_name) LIKE $${params.length})`;
        }
        const count = await pool.query(`SELECT COUNT(*)::int AS n
       FROM users u
       ${where}`, params);
        params.push(limit, offset);
        const rows = await pool.query(`SELECT u.id, u.email, u.first_name, u.last_name, u.phone_number, u.created_at, u.last_login, u.is_active,
              COALESCE(o.total_orders, 0) AS total_orders,
              COALESCE(o.total_spent, 0)::numeric(12,2) AS total_spent,
              o.last_order_at
       FROM users u
       LEFT JOIN (
         SELECT user_id,
                COUNT(*)::int AS total_orders,
                COALESCE(SUM(total_amount), 0)::numeric(12,2) AS total_spent,
                MAX(created_at) AS last_order_at
         FROM orders
         GROUP BY user_id
       ) o ON o.user_id = u.id
       ${where}
       ORDER BY u.created_at DESC
       LIMIT $${params.length - 1} OFFSET $${params.length}`, params);
        res.json({
            data: rows.rows,
            meta: { page, limit, total: count.rows[0].n },
        });
    }
    catch (e) {
        next(e);
    }
});
router.get("/customers/:id", async (req, res, next) => {
    try {
        const row = await pool.query(`SELECT u.id, u.email, u.first_name, u.last_name, u.phone_number, u.created_at, u.last_login, u.is_active,
              COALESCE(o.total_orders, 0) AS total_orders,
              COALESCE(o.total_spent, 0)::numeric(12,2) AS total_spent,
              o.last_order_at
       FROM users u
       LEFT JOIN (
         SELECT user_id,
                COUNT(*)::int AS total_orders,
                COALESCE(SUM(total_amount), 0)::numeric(12,2) AS total_spent,
                MAX(created_at) AS last_order_at
         FROM orders
         GROUP BY user_id
       ) o ON o.user_id = u.id
       WHERE u.id = $1 AND u.role = 'customer'`, [req.params.id]);
        if (row.rowCount === 0) {
            res.status(404).json({ error: "Customer not found" });
            return;
        }
        const addresses = await pool.query(`SELECT id, label, street_address, city, state, postal_code, country, is_default, created_at
       FROM addresses
       WHERE user_id = $1
       ORDER BY is_default DESC, created_at DESC`, [req.params.id]);
        res.json({ ...row.rows[0], addresses: addresses.rows });
    }
    catch (e) {
        next(e);
    }
});
router.get("/customers/:id/orders", async (req, res, next) => {
    try {
        const page = Math.max(1, Number(req.query.page ?? 1));
        const limit = Math.min(100, Math.max(1, Number(req.query.limit ?? 20)));
        const offset = (page - 1) * limit;
        const count = await pool.query(`SELECT COUNT(*)::int AS n
       FROM orders
       WHERE user_id = $1`, [req.params.id]);
        const rows = await pool.query(`SELECT id, order_number, total_amount, status, payment_status, created_at, updated_at
       FROM orders
       WHERE user_id = $1
       ORDER BY created_at DESC
       LIMIT $2 OFFSET $3`, [req.params.id, limit, offset]);
        res.json({
            data: rows.rows,
            meta: { page, limit, total: count.rows[0].n },
        });
    }
    catch (e) {
        next(e);
    }
});
router.get("/analytics/sales", async (req, res, next) => {
    try {
        const days = Math.min(365, Math.max(1, Number(req.query.days ?? 30)));
        const summary = await pool.query(`SELECT
         COUNT(*)::int AS total_orders,
         COALESCE(SUM(total_amount), 0)::numeric(12,2) AS total_revenue,
         COALESCE(AVG(total_amount), 0)::numeric(12,2) AS average_order_value,
         COUNT(*) FILTER (WHERE status IN ('delivered','completed'))::int AS successful_orders
       FROM orders
       WHERE created_at >= NOW() - ($1::text || ' days')::interval`, [days]);
        const trend = await pool.query(`SELECT
         DATE(created_at) AS date,
         COUNT(*)::int AS orders,
         COALESCE(SUM(total_amount), 0)::numeric(12,2) AS revenue
       FROM orders
       WHERE created_at >= NOW() - ($1::text || ' days')::interval
       GROUP BY DATE(created_at)
       ORDER BY DATE(created_at) ASC`, [days]);
        const customVsRegular = await pool.query(`SELECT
         COUNT(*) FILTER (WHERE EXISTS (SELECT 1 FROM custom_bouquets cb WHERE cb.order_id = o.id))::int AS custom_orders,
         COUNT(*) FILTER (WHERE NOT EXISTS (SELECT 1 FROM custom_bouquets cb WHERE cb.order_id = o.id))::int AS regular_orders
       FROM orders o
       WHERE o.created_at >= NOW() - ($1::text || ' days')::interval`, [days]);
        res.json({
            period_days: days,
            summary: summary.rows[0],
            trend: trend.rows,
            split: customVsRegular.rows[0],
        });
    }
    catch (e) {
        next(e);
    }
});
router.get("/analytics/flowers", async (req, res, next) => {
    try {
        const limit = Math.min(20, Math.max(1, Number(req.query.limit ?? 10)));
        const topProducts = await pool.query(`SELECT
         p.id AS item_id,
         p.name AS item_name,
         COALESCE(SUM(oi.quantity), 0)::int AS units_sold,
         COALESCE(SUM(oi.subtotal), 0)::numeric(12,2) AS revenue,
         'product'::text AS item_type
       FROM order_items oi
       JOIN orders o ON o.id = oi.order_id
       JOIN products p ON p.id = oi.product_id
       WHERE o.status IN ('delivered', 'completed')
       GROUP BY p.id, p.name
       ORDER BY units_sold DESC, revenue DESC
       LIMIT $1`, [limit]);
        const topFlowers = await pool.query(`SELECT
         f.id AS item_id,
         f.name AS item_name,
         COALESCE(SUM(bfi.quantity), 0)::int AS units_sold,
         COALESCE(SUM(bfi.subtotal), 0)::numeric(12,2) AS revenue,
         'flower'::text AS item_type
       FROM bouquet_flower_items bfi
       JOIN custom_bouquets cb ON cb.id = bfi.custom_bouquet_id
       JOIN orders o ON o.id = cb.order_id
       JOIN flowers f ON f.id = bfi.flower_id
       WHERE o.status IN ('delivered', 'completed')
       GROUP BY f.id, f.name
       ORDER BY units_sold DESC, revenue DESC
       LIMIT $1`, [limit]);
        res.json({
            products: topProducts.rows,
            flowers: topFlowers.rows,
        });
    }
    catch (e) {
        next(e);
    }
});
router.get("/reports/revenue", async (req, res, next) => {
    try {
        const from = req.query.from?.trim();
        const to = req.query.to?.trim();
        const where = [];
        const params = [];
        if (from) {
            params.push(from);
            where.push(`o.created_at::date >= $${params.length}::date`);
        }
        if (to) {
            params.push(to);
            where.push(`o.created_at::date <= $${params.length}::date`);
        }
        const whereSql = where.length > 0 ? `WHERE ${where.join(" AND ")}` : "";
        const rows = await pool.query(`SELECT
         DATE(o.created_at) AS date,
         COUNT(*)::int AS orders,
         COALESCE(SUM(o.total_amount), 0)::numeric(12,2) AS revenue
       FROM orders o
       ${whereSql}
       GROUP BY DATE(o.created_at)
       ORDER BY DATE(o.created_at) ASC`, params);
        const totals = await pool.query(`SELECT
         COUNT(*)::int AS total_orders,
         COALESCE(SUM(o.total_amount), 0)::numeric(12,2) AS total_revenue
       FROM orders o
       ${whereSql}`, params);
        res.json({
            filters: { from: from ?? null, to: to ?? null },
            totals: totals.rows[0],
            data: rows.rows,
        });
    }
    catch (e) {
        next(e);
    }
});
const promotionSchema = z.object({
    code: z.string().min(2).max(50),
    name: z.string().min(2).max(120),
    description: z.string().optional(),
    discount_type: z.enum(["percentage", "fixed"]),
    discount_value: z.number().positive(),
    apply_to: z.enum(["all", "products", "custom_orders"]).default("all"),
    min_purchase: z.number().nonnegative().optional(),
    usage_limit: z.number().int().positive().optional(),
    starts_at: z.string().datetime().optional(),
    ends_at: z.string().datetime().optional(),
    is_active: z.boolean().optional(),
});
router.get("/promotions", async (req, res, next) => {
    try {
        const activeOnly = String(req.query.active ?? "").toLowerCase() === "true";
        const rows = await pool.query(`SELECT *
       FROM promotions
       ${activeOnly ? "WHERE is_active = true" : ""}
       ORDER BY created_at DESC`);
        res.json({ data: rows.rows });
    }
    catch (e) {
        next(e);
    }
});
router.post("/promotions", async (req, res, next) => {
    try {
        const body = promotionSchema.parse(req.body);
        if (body.ends_at && body.starts_at && new Date(body.ends_at) <= new Date(body.starts_at)) {
            res.status(400).json({ error: "ends_at must be greater than starts_at" });
            return;
        }
        const created = await pool.query(`INSERT INTO promotions
        (code, name, description, discount_type, discount_value, apply_to, min_purchase, usage_limit, starts_at, ends_at, is_active, created_by)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12)
       RETURNING *`, [
            body.code.trim().toUpperCase(),
            body.name.trim(),
            body.description ?? null,
            body.discount_type,
            body.discount_value,
            body.apply_to,
            body.min_purchase ?? null,
            body.usage_limit ?? null,
            body.starts_at ?? null,
            body.ends_at ?? null,
            body.is_active ?? true,
            req.userId ?? null,
        ]);
        res.status(201).json(created.rows[0]);
    }
    catch (e) {
        if (e.code === "23505") {
            res.status(409).json({ error: "Promotion code already exists" });
            return;
        }
        next(e);
    }
});
router.patch("/promotions/:id", async (req, res, next) => {
    try {
        const body = promotionSchema.partial().parse(req.body);
        const keys = Object.keys(body).filter((k) => body[k] !== undefined);
        if (keys.length === 0) {
            const existing = await pool.query(`SELECT * FROM promotions WHERE id = $1`, [req.params.id]);
            if (existing.rowCount === 0) {
                res.status(404).json({ error: "Promotion not found" });
                return;
            }
            res.json(existing.rows[0]);
            return;
        }
        const mappedKeys = keys.map((k) => (k === "code" ? "code" : k));
        const sets = mappedKeys.map((k, i) => `${k} = $${i + 1}`).join(", ");
        const vals = mappedKeys.map((k) => {
            if (k === "code")
                return body.code.trim().toUpperCase();
            return body[k];
        });
        vals.push(req.params.id);
        const updated = await pool.query(`UPDATE promotions
       SET ${sets}, updated_at = NOW()
       WHERE id = $${vals.length}
       RETURNING *`, vals);
        if (updated.rowCount === 0) {
            res.status(404).json({ error: "Promotion not found" });
            return;
        }
        res.json(updated.rows[0]);
    }
    catch (e) {
        if (e.code === "23505") {
            res.status(409).json({ error: "Promotion code already exists" });
            return;
        }
        next(e);
    }
});
router.delete("/promotions/:id", async (req, res, next) => {
    try {
        const deleted = await pool.query(`DELETE FROM promotions
       WHERE id = $1
       RETURNING id`, [req.params.id]);
        if (deleted.rowCount === 0) {
            res.status(404).json({ error: "Promotion not found" });
            return;
        }
        res.json({ ok: true });
    }
    catch (e) {
        next(e);
    }
});
const shopSettingsSchema = z.object({
    shop_name: z.string().min(1).max(120).optional(),
    shop_description: z.string().optional(),
    contact_phone: z.string().optional(),
    contact_email: z.string().email().optional(),
    cod_instructions: z.string().optional(),
});
const businessHoursSchema = z.record(z.string(), z.object({
    open: z.string().optional(),
    close: z.string().optional(),
    closed: z.boolean().optional(),
}));
const deliveryZoneSchema = z.array(z.object({
    name: z.string().min(1),
    fee: z.number().nonnegative(),
    max_distance_km: z.number().positive().optional(),
    active: z.boolean().optional(),
}));
async function getSingleShopSettings() {
    const row = await pool.query(`SELECT id, shop_name, shop_description, contact_phone, contact_email, cod_instructions, business_hours, delivery_zones,
            created_at, updated_at
     FROM shop_settings
     ORDER BY created_at ASC
     LIMIT 1`);
    if ((row.rowCount ?? 0) > 0)
        return row.rows[0];
    const created = await pool.query(`INSERT INTO shop_settings (shop_name) VALUES ('CraftEst') RETURNING *`);
    return created.rows[0];
}
router.get("/settings", async (_req, res, next) => {
    try {
        res.json(await getSingleShopSettings());
    }
    catch (e) {
        next(e);
    }
});
router.get("/settings/access-control", async (_req, res, next) => {
    try {
        const [configuredAdminUsers, configuredSellerUser, adminCount, sellerCount] = await Promise.all([
            env.adminEmails.length > 0
                ? pool.query(`SELECT id, email, first_name, last_name, role
                 FROM users
                 WHERE LOWER(email) = ANY($1::text[])
                 ORDER BY created_at ASC`, [env.adminEmails])
                : Promise.resolve({ rows: [] }),
            env.sellerEmail
                ? pool.query(`SELECT id, email, first_name, last_name, role
                 FROM users
                 WHERE LOWER(email) = $1
                 LIMIT 1`, [env.sellerEmail])
                : Promise.resolve({ rows: [] }),
            pool.query(`SELECT COUNT(*)::int AS n FROM users WHERE role = 'admin'`),
            pool.query(`SELECT COUNT(*)::int AS n FROM users WHERE role = 'seller'`),
        ]);
        res.json({
            policy: {
                admin_emails: env.adminEmails,
                seller_email: env.sellerEmail,
                enforce_single_seller: true,
                enforce_configured_admins: env.adminEmails.length > 0,
            },
            configured_accounts: {
                admins: configuredAdminUsers.rows,
                seller: configuredSellerUser.rows[0] ?? null,
            },
            role_totals: {
                admins: adminCount.rows[0].n,
                sellers: sellerCount.rows[0].n,
            },
            notes: [
                "Configured seller account cannot be demoted.",
                "Configured admin account(s) cannot be demoted.",
                "Only configured seller email can hold seller role.",
            ],
        });
    }
    catch (e) {
        next(e);
    }
});
router.patch("/settings", async (req, res, next) => {
    try {
        const body = shopSettingsSchema.parse(req.body);
        const settings = await getSingleShopSettings();
        const keys = Object.keys(body).filter((k) => body[k] !== undefined);
        if (keys.length === 0) {
            res.json(settings);
            return;
        }
        const sets = keys.map((k, i) => `${k} = $${i + 1}`).join(", ");
        const vals = keys.map((k) => body[k]);
        vals.push(req.userId ?? null, settings.id);
        const updated = await pool.query(`UPDATE shop_settings
       SET ${sets}, updated_by = $${vals.length - 1}, updated_at = NOW()
       WHERE id = $${vals.length}
       RETURNING *`, vals);
        res.json(updated.rows[0]);
    }
    catch (e) {
        next(e);
    }
});
router.get("/settings/business-hours", async (_req, res, next) => {
    try {
        const settings = await getSingleShopSettings();
        res.json({
            business_hours: settings.business_hours ?? {},
        });
    }
    catch (e) {
        next(e);
    }
});
router.patch("/settings/business-hours", async (req, res, next) => {
    try {
        const businessHours = businessHoursSchema.parse(req.body?.business_hours ?? req.body);
        const settings = await getSingleShopSettings();
        const updated = await pool.query(`UPDATE shop_settings
       SET business_hours = $1::jsonb, updated_by = $2, updated_at = NOW()
       WHERE id = $3
       RETURNING business_hours`, [JSON.stringify(businessHours), req.userId ?? null, settings.id]);
        res.json({ business_hours: updated.rows[0].business_hours });
    }
    catch (e) {
        next(e);
    }
});
router.get("/settings/delivery-zones", async (_req, res, next) => {
    try {
        const settings = await getSingleShopSettings();
        res.json({
            delivery_zones: settings.delivery_zones ?? [],
        });
    }
    catch (e) {
        next(e);
    }
});
router.patch("/settings/delivery-zones", async (req, res, next) => {
    try {
        const deliveryZones = deliveryZoneSchema.parse(req.body?.delivery_zones ?? req.body);
        const settings = await getSingleShopSettings();
        const updated = await pool.query(`UPDATE shop_settings
       SET delivery_zones = $1::jsonb, updated_by = $2, updated_at = NOW()
       WHERE id = $3
       RETURNING delivery_zones`, [JSON.stringify(deliveryZones), req.userId ?? null, settings.id]);
        res.json({ delivery_zones: updated.rows[0].delivery_zones });
    }
    catch (e) {
        next(e);
    }
});
const roleSchema = z.object({
    role: z.enum(["customer", "seller", "admin"]),
});
router.patch("/users/:id/role", async (req, res, next) => {
    try {
        const body = roleSchema.parse(req.body);
        const target = await pool.query(`SELECT id, email, role FROM users WHERE id = $1`, [req.params.id]);
        if (target.rowCount === 0) {
            res.status(404).json({ error: "User not found" });
            return;
        }
        const targetUser = target.rows[0];
        const targetEmail = targetUser.email.toLowerCase();
        if (body.role === "seller" && env.sellerEmail && targetEmail !== env.sellerEmail) {
            res.status(409).json({
                error: `Seller role is restricted to configured seller account (${env.sellerEmail})`,
            });
            return;
        }
        if (body.role === "admin" && env.adminEmails.length > 0 && !env.adminEmails.includes(targetEmail)) {
            res.status(409).json({
                error: "Admin role is restricted to emails configured in ADMIN_EMAILS",
            });
            return;
        }
        if (targetUser.role === "seller" &&
            env.sellerEmail &&
            targetEmail === env.sellerEmail &&
            body.role !== "seller") {
            res.status(409).json({ error: "Configured seller account cannot be demoted" });
            return;
        }
        if (targetUser.role === "admin" &&
            env.adminEmails.length > 0 &&
            env.adminEmails.includes(targetEmail) &&
            body.role !== "admin") {
            res.status(409).json({ error: "Configured admin account cannot be demoted" });
            return;
        }
        const r = await pool.query(`UPDATE users
       SET role = $1, updated_at = NOW()
       WHERE id = $2
       RETURNING id, email, first_name, last_name, role`, [body.role, req.params.id]);
        if (r.rowCount === 0) {
            res.status(404).json({ error: "User not found" });
            return;
        }
        res.json(r.rows[0]);
    }
    catch (e) {
        if (e.code === "23505") {
            res.status(409).json({ error: "Only one seller account is allowed" });
            return;
        }
        next(e);
    }
});
const deliveryStatusSchema = z.enum([
    "assigned",
    "picked_up",
    "in_transit",
    "delivered",
    "failed",
]);
const createDeliveryPersonnelSchema = z.object({
    name: z.string().min(1),
    phone: z.string().optional(),
    email: z.string().email().optional(),
    address: z.string().optional(),
    vehicle_type: z.string().optional(),
    license_plate: z.string().optional(),
    is_active: z.boolean().optional(),
});
router.get("/deliveries", async (_req, res, next) => {
    try {
        const rows = await pool.query(`SELECT *
       FROM delivery_personnel
       ORDER BY is_active DESC, created_at DESC`);
        res.json({ data: rows.rows });
    }
    catch (e) {
        next(e);
    }
});
router.post("/deliveries", async (req, res, next) => {
    try {
        const body = createDeliveryPersonnelSchema.parse(req.body);
        const created = await pool.query(`INSERT INTO delivery_personnel
        (name, phone, email, address, vehicle_type, license_plate, is_active)
       VALUES ($1,$2,$3,$4,$5,$6,$7)
       RETURNING *`, [
            body.name,
            body.phone ?? null,
            body.email ?? null,
            body.address ?? null,
            body.vehicle_type ?? null,
            body.license_plate ?? null,
            body.is_active ?? true,
        ]);
        res.status(201).json(created.rows[0]);
    }
    catch (e) {
        next(e);
    }
});
router.patch("/deliveries/:id", async (req, res, next) => {
    try {
        const body = createDeliveryPersonnelSchema.partial().parse(req.body);
        const keys = Object.keys(body).filter((k) => body[k] !== undefined);
        if (keys.length === 0) {
            const existing = await pool.query(`SELECT * FROM delivery_personnel WHERE id = $1`, [req.params.id]);
            if (existing.rowCount === 0) {
                res.status(404).json({ error: "Delivery personnel not found" });
                return;
            }
            res.json(existing.rows[0]);
            return;
        }
        const sets = keys.map((k, i) => `${k} = $${i + 1}`).join(", ");
        const vals = keys.map((k) => body[k]);
        vals.push(req.params.id);
        const updated = await pool.query(`UPDATE delivery_personnel
       SET ${sets}, updated_at = NOW()
       WHERE id = $${vals.length}
       RETURNING *`, vals);
        if (updated.rowCount === 0) {
            res.status(404).json({ error: "Delivery personnel not found" });
            return;
        }
        res.json(updated.rows[0]);
    }
    catch (e) {
        next(e);
    }
});
const assignDeliverySchema = z.object({
    delivery_personnel_id: z.string().uuid(),
    note: z.string().max(255).optional(),
});
router.post("/orders/:id/assign-delivery", async (req, res, next) => {
    try {
        const body = assignDeliverySchema.parse(req.body);
        const [order, rider] = await Promise.all([
            pool.query(`SELECT id, status FROM orders WHERE id = $1`, [req.params.id]),
            pool.query(`SELECT id, is_active
         FROM delivery_personnel
         WHERE id = $1`, [body.delivery_personnel_id]),
        ]);
        if (order.rowCount === 0) {
            res.status(404).json({ error: "Order not found" });
            return;
        }
        if (rider.rowCount === 0 || !rider.rows[0].is_active) {
            res.status(400).json({ error: "Delivery personnel is missing or inactive" });
            return;
        }
        const currentOrderStatus = String(order.rows[0].status ?? "").toLowerCase();
        if (currentOrderStatus !== "ready" && currentOrderStatus !== "out_for_delivery") {
            res.status(409).json({ error: "Order must be in ready/out_for_delivery status before assignment" });
            return;
        }
        await pool.query(`INSERT INTO delivery_assignments (delivery_personnel_id, order_id, status, notes)
       VALUES ($1, $2, 'assigned', $3)
       ON CONFLICT (order_id) DO UPDATE
       SET delivery_personnel_id = EXCLUDED.delivery_personnel_id,
           status = 'assigned',
           notes = EXCLUDED.notes`, [body.delivery_personnel_id, req.params.id, body.note ?? null]);
        const assignment = await pool.query(`SELECT da.*, dp.name AS delivery_name, dp.phone AS delivery_phone
       FROM delivery_assignments da
       JOIN delivery_personnel dp ON dp.id = da.delivery_personnel_id
       WHERE da.order_id = $1`, [req.params.id]);
        res.json(assignment.rows[0]);
    }
    catch (e) {
        next(e);
    }
});
const updateDeliveryStatusSchema = z.object({
    status: deliveryStatusSchema,
    note: z.string().max(255).optional(),
});
router.patch("/orders/:id/delivery-status", async (req, res, next) => {
    try {
        const body = updateDeliveryStatusSchema.parse(req.body);
        const q = await pool.query(`SELECT da.id, da.order_id, da.status
       FROM delivery_assignments da
       WHERE da.order_id = $1`, [req.params.id]);
        if (q.rowCount === 0) {
            res.status(404).json({ error: "Delivery assignment not found" });
            return;
        }
        await pool.query(`UPDATE delivery_assignments
       SET status = $1,
           pickup_time = CASE WHEN $1 = 'picked_up' AND pickup_time IS NULL THEN NOW() ELSE pickup_time END,
           delivery_time = CASE WHEN $1 = 'delivered' THEN NOW() ELSE delivery_time END,
           notes = COALESCE($2, notes)
       WHERE order_id = $3`, [body.status, body.note ?? null, req.params.id]);
        if (body.status === "delivered") {
            await pool.query(`UPDATE delivery_personnel dp
         SET total_deliveries = total_deliveries + 1,
             successful_deliveries = successful_deliveries + 1,
             updated_at = NOW()
         FROM delivery_assignments da
         WHERE da.order_id = $1 AND da.delivery_personnel_id = dp.id`, [req.params.id]);
            await pool.query(`UPDATE orders
         SET status = 'delivered',
             delivered_at = NOW(),
             updated_at = NOW()
         WHERE id = $1`, [req.params.id]);
        }
        const updated = await pool.query(`SELECT da.*, dp.name AS delivery_name, dp.phone AS delivery_phone
       FROM delivery_assignments da
       JOIN delivery_personnel dp ON dp.id = da.delivery_personnel_id
       WHERE da.order_id = $1`, [req.params.id]);
        res.json(updated.rows[0]);
    }
    catch (e) {
        next(e);
    }
});
const deliveryProofSchema = z.object({
    proof_image_url: z.string().url(),
    note: z.string().max(1000).optional(),
});
router.post("/orders/:id/delivery-proof", async (req, res, next) => {
    try {
        const body = deliveryProofSchema.parse(req.body);
        const assignment = await pool.query(`UPDATE delivery_assignments
       SET delivery_proof_photo = $1,
           notes = CASE
             WHEN $2 IS NULL THEN notes
             WHEN notes IS NULL OR notes = '' THEN $2
             ELSE notes || '; ' || $2
           END
       WHERE order_id = $3
       RETURNING *`, [body.proof_image_url, body.note ?? null, req.params.id]);
        if (assignment.rowCount === 0) {
            res.status(404).json({ error: "Delivery assignment not found" });
            return;
        }
        res.json(assignment.rows[0]);
    }
    catch (e) {
        next(e);
    }
});
router.get("/delivery-assignments", async (req, res, next) => {
    try {
        const status = req.query.status?.trim();
        const params = [];
        let where = "";
        if (status) {
            params.push(status);
            where = `WHERE da.status = $${params.length}`;
        }
        const rows = await pool.query(`SELECT da.id, da.order_id, da.delivery_personnel_id, da.assigned_at, da.pickup_time, da.delivery_time,
              da.status, da.notes, da.delivery_proof_photo,
              dp.name AS delivery_name, dp.phone AS delivery_phone,
              o.order_number, o.status AS order_status, o.payment_status, o.total_amount,
              u.first_name, u.last_name
       FROM delivery_assignments da
       JOIN delivery_personnel dp ON dp.id = da.delivery_personnel_id
       JOIN orders o ON o.id = da.order_id
       JOIN users u ON u.id = o.user_id
       ${where}
       ORDER BY da.assigned_at DESC`, params);
        res.json({ data: rows.rows });
    }
    catch (e) {
        next(e);
    }
});
export default router;
