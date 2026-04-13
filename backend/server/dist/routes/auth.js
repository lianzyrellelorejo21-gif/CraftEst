import { Router } from "express";
import { z } from "zod";
import { pool } from "../db/pool.js";
import { hashPassword, verifyPassword } from "../utils/password.js";
import { hashToken, randomRefreshToken, signAccessToken, } from "../utils/jwt.js";
import { requireAuth } from "../middleware/authMiddleware.js";
import { env } from "../config/env.js";
const router = Router();
const registerSchema = z.object({
    email: z.string().email(),
    password: z.string().min(8),
    phone_number: z.string().min(5),
    first_name: z.string().min(1),
    last_name: z.string().min(1),
});
function resolveConfiguredRole(email) {
    if (env.adminEmails.includes(email))
        return "admin";
    if (env.sellerEmail && email === env.sellerEmail)
        return "seller";
    return "customer";
}
router.post("/register", async (req, res, next) => {
    try {
        const body = registerSchema.parse(req.body);
        const normalizedEmail = body.email.toLowerCase();
        const role = resolveConfiguredRole(normalizedEmail);
        const pw = await hashPassword(body.password);
        const r = await pool.query(`INSERT INTO users (email, phone_number, first_name, last_name, password_hash, role)
       VALUES ($1,$2,$3,$4,$5,$6)
       RETURNING id, email, phone_number, first_name, last_name, role, created_at`, [normalizedEmail, body.phone_number, body.first_name, body.last_name, pw, role]);
        const user = r.rows[0];
        const accessToken = signAccessToken({ sub: user.id, email: user.email, role: user.role });
        const refresh = randomRefreshToken();
        const rtHash = hashToken(refresh);
        const days = 7;
        await pool.query(`INSERT INTO refresh_tokens (user_id, token_hash, expires_at)
       VALUES ($1, $2, NOW() + INTERVAL '${days} days')`, [user.id, rtHash]);
        res.status(201).json({
            user,
            accessToken,
            refreshToken: refresh,
        });
    }
    catch (e) {
        if (e.code === "23505") {
            res.status(409).json({ error: "Email already registered" });
            return;
        }
        next(e);
    }
});
const loginSchema = z.object({
    email: z.string().email(),
    password: z.string(),
});
router.post("/login", async (req, res, next) => {
    try {
        const body = loginSchema.parse(req.body);
        const normalizedEmail = body.email.toLowerCase();
        const r = await pool.query(`SELECT id, email, role, password_hash, is_active FROM users WHERE email = $1`, [normalizedEmail]);
        if (r.rowCount === 0) {
            res.status(401).json({ error: "Invalid credentials" });
            return;
        }
        const row = r.rows[0];
        if (!row.is_active) {
            res.status(403).json({ error: "Account disabled" });
            return;
        }
        const ok = await verifyPassword(body.password, row.password_hash);
        if (!ok) {
            res.status(401).json({ error: "Invalid credentials" });
            return;
        }
        const forcedRole = resolveConfiguredRole(row.email.toLowerCase());
        const nextRole = row.role === forcedRole ? row.role : forcedRole;
        await pool.query(`UPDATE users SET role = $1, last_login = NOW(), updated_at = NOW() WHERE id = $2`, [nextRole, row.id]);
        const accessToken = signAccessToken({ sub: row.id, email: row.email, role: nextRole });
        const refresh = randomRefreshToken();
        const rtHash = hashToken(refresh);
        await pool.query(`DELETE FROM refresh_tokens WHERE user_id = $1`, [row.id]);
        await pool.query(`INSERT INTO refresh_tokens (user_id, token_hash, expires_at)
       VALUES ($1, $2, NOW() + INTERVAL '7 days')`, [row.id, rtHash]);
        const u = await pool.query(`SELECT id, email, phone_number, first_name, last_name, role, created_at FROM users WHERE id = $1`, [row.id]);
        res.json({
            user: u.rows[0],
            accessToken,
            refreshToken: refresh,
        });
    }
    catch (e) {
        next(e);
    }
});
const refreshSchema = z.object({ refreshToken: z.string().min(10) });
router.post("/refresh-token", async (req, res, next) => {
    try {
        const body = refreshSchema.parse(req.body);
        const h = hashToken(body.refreshToken);
        const r = await pool.query(`SELECT rt.user_id, u.email, u.role, rt.expires_at
       FROM refresh_tokens rt
       JOIN users u ON u.id = rt.user_id
       WHERE rt.token_hash = $1 AND rt.expires_at > NOW()`, [h]);
        if (r.rowCount === 0) {
            res.status(401).json({ error: "Invalid refresh token" });
            return;
        }
        const { user_id, email, role } = r.rows[0];
        const accessToken = signAccessToken({ sub: user_id, email, role });
        const newRefresh = randomRefreshToken();
        const newHash = hashToken(newRefresh);
        await pool.query(`DELETE FROM refresh_tokens WHERE user_id = $1`, [user_id]);
        await pool.query(`INSERT INTO refresh_tokens (user_id, token_hash, expires_at)
       VALUES ($1, $2, NOW() + INTERVAL '7 days')`, [user_id, newHash]);
        res.json({ accessToken, refreshToken: newRefresh });
    }
    catch (e) {
        next(e);
    }
});
router.post("/logout", requireAuth, async (req, res, next) => {
    try {
        await pool.query(`DELETE FROM refresh_tokens WHERE user_id = $1`, [req.userId]);
        res.json({ ok: true });
    }
    catch (e) {
        next(e);
    }
});
router.post("/forgot-password", async (_req, res) => {
    res.json({ message: "If the email exists, reset instructions will be sent." });
});
router.post("/reset-password", async (_req, res) => {
    res.status(501).json({ error: "Not implemented — configure email provider" });
});
export default router;
