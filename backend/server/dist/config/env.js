import "dotenv/config";
function req(name, fallback) {
    const v = process.env[name] ?? fallback;
    if (v === undefined)
        throw new Error(`Missing env: ${name}`);
    return v;
}
export const env = {
    port: Number(process.env.PORT ?? 3000),
    databaseUrl: req("DATABASE_URL", "postgresql://postgres:postgres@localhost:5432/flower_shop_db"),
    jwtAccessSecret: req("JWT_ACCESS_SECRET", "dev-access-secret"),
    jwtRefreshSecret: req("JWT_REFRESH_SECRET", "dev-refresh-secret"),
    jwtAccessExpires: process.env.JWT_ACCESS_EXPIRES ?? "15m",
    jwtRefreshExpires: process.env.JWT_REFRESH_EXPIRES ?? "7d",
    corsOrigin: process.env.CORS_ORIGIN ?? "*",
    rateLimitWindowMs: Number(process.env.RATE_LIMIT_WINDOW_MS ?? 60000),
    rateLimitMaxRequests: Number(process.env.RATE_LIMIT_MAX_REQUESTS ?? 120),
    adminEmails: (process.env.ADMIN_EMAILS ?? "")
        .split(",")
        .map((s) => s.trim().toLowerCase())
        .filter(Boolean),
    sellerEmail: (process.env.SELLER_EMAIL ?? "").trim().toLowerCase(),
};
