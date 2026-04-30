import express from "express";
import cors from "cors";
import helmet from "helmet";
import { rateLimit } from "express-rate-limit";
import { env } from "./config/env.js";
import { pool } from "./db/pool.js";
import { errorMiddleware } from "./middleware/errorMiddleware.js";
import { requestContextMiddleware } from "./middleware/requestContextMiddleware.js";
import { getCounters, setCounter } from "./observability/metrics.js";
import authRoutes from "./routes/auth.js";
import productRoutes from "./routes/products.js";
import categoryRoutes from "./routes/categories.js";
import cartRoutes from "./routes/cart.js";
import orderRoutes from "./routes/orders.js";
import checkoutRoutes from "./routes/checkout.js";
import paymentRoutes from "./routes/payments.js";
import profileRoutes from "./routes/profile.js";
import addressRoutes from "./routes/addresses.js";
import adminRoutes from "./routes/admin.js";
import sellerRoutes from "./routes/seller.js";
import flowersRoutes from "./routes/flowers.js";
import customBouquetRoutes from "./routes/custom-bouquets.js";
import bouquetDesignRoutes from "./routes/bouquet-designs.js";
export function createApp() {
    const app = express();
    const allowedOrigins = env.corsOrigin
        .split(",")
        .map((v) => v.trim())
        .filter(Boolean);
    app.use(requestContextMiddleware);
    app.use(cors({
        origin(origin, callback) {
            if (!origin) {
                callback(null, true);
                return;
            }
            if (allowedOrigins.length === 0 || allowedOrigins[0] === "*") {
                callback(null, true);
                return;
            }
            if (allowedOrigins.includes(origin)) {
                callback(null, true);
                return;
            }
            callback(new Error("CORS origin blocked"));
        },
        credentials: false,
        methods: ["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
        allowedHeaders: ["Content-Type", "Authorization", "x-request-id"],
    }));
    // Security Middlewares (placed after CORS to not block preflight requests with rate limits)
    app.use(helmet());
    app.use(rateLimit({
        windowMs: 15 * 60 * 1000, // 15 minutes
        max: 100, // Limit each IP to 100 requests per `window`
        standardHeaders: true, // Return rate limit info in the `RateLimit-*` headers
        legacyHeaders: false, // Disable the `X-RateLimit-*` headers
    }));
    app.use(express.json());
    app.get("/health", (_req, res) => res.json({ ok: true }));
    app.get("/metrics/basic", async (_req, res, next) => {
        try {
            const [lowStock, ordersToday] = await Promise.all([
                pool.query(`SELECT COUNT(*)::int AS n
           FROM products
           WHERE is_active = true
             AND (stock_quantity - COALESCE(reserved_stock, 0)) <= 5`),
                pool.query(`SELECT COUNT(*)::int AS n
           FROM orders
           WHERE created_at::date = CURRENT_DATE`),
            ]);
            setCounter("low_stock_products_count", lowStock.rows[0].n);
            res.json({
                timestamp: new Date().toISOString(),
                orders_today: ordersToday.rows[0].n,
                counters: getCounters(),
            });
        }
        catch (e) {
            next(e);
        }
    });
    app.use("/api/auth", authRoutes);
    app.use("/api/products", productRoutes);
    app.use("/api/categories", categoryRoutes);
    app.use("/api/cart", cartRoutes);
    app.use("/api/orders", orderRoutes);
    app.use("/api/checkout", checkoutRoutes);
    app.use("/api/payments", paymentRoutes);
    app.use("/api/profile", profileRoutes);
    app.use("/api/addresses", addressRoutes);
    app.use("/api/admin", adminRoutes);
    app.use("/api/seller", sellerRoutes);
    app.use("/api/flowers", flowersRoutes);
    app.use("/api/custom-bouquets", customBouquetRoutes);
    app.use("/api/bouquet-designs", bouquetDesignRoutes);
    app.use(errorMiddleware);
    return app;
}
