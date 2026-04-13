import { verifyAccessToken } from "../utils/jwt.js";
import { env } from "../config/env.js";
export function requireAuth(req, res, next) {
    const h = req.headers.authorization;
    if (!h?.startsWith("Bearer ")) {
        res.status(401).json({ error: "Unauthorized" });
        return;
    }
    try {
        const payload = verifyAccessToken(h.slice(7));
        req.userId = payload.sub;
        req.userEmail = payload.email;
        req.userRole = payload.role;
        next();
    }
    catch {
        res.status(401).json({ error: "Invalid or expired token" });
    }
}
export function requireAdmin(req, res, next) {
    if (req.userRole === "admin") {
        next();
        return;
    }
    if (!req.userEmail && !req.userId) {
        res.status(401).json({ error: "Unauthorized" });
        return;
    }
    if (env.adminEmails.length > 0 && req.userEmail && env.adminEmails.includes(req.userEmail.toLowerCase())) {
        res.status(403).json({ error: "Token role is not admin. Please sign in again." });
        return;
    }
    res.status(403).json({ error: "Admin only" });
}
export function requireSellerOrAdmin(req, res, next) {
    if (req.userRole === "seller" || req.userRole === "admin") {
        next();
        return;
    }
    res.status(403).json({ error: "Seller or admin only" });
}
