import { pool } from "../db/pool.js";
import { hashPassword, verifyPassword } from "../utils/password.js";
import { hashToken, randomRefreshToken, signAccessToken } from "../utils/jwt.js";
import { env } from "../config/env.js";

function resolveConfiguredRole(email: string): "customer" | "seller" | "admin" {
  if (env.adminEmails.includes(email)) return "admin";
  if (env.sellerEmail && email === env.sellerEmail) return "seller";
  return "customer";
}

export const registerUser = async (data: any) => {
  const normalizedEmail = data.email.toLowerCase();
  const role = resolveConfiguredRole(normalizedEmail);
  const pw = await hashPassword(data.password);
  const r = await pool.query(
    `INSERT INTO users (email, phone_number, first_name, last_name, password_hash, role)
     VALUES ($1,$2,$3,$4,$5,$6)
     RETURNING id, email, phone_number, first_name, last_name, role, created_at`,
    [normalizedEmail, data.phone_number, data.first_name, data.last_name, pw, role]
  );
  const user = r.rows[0];
  const accessToken = signAccessToken({ sub: user.id, email: user.email, role: user.role });
  const refresh = randomRefreshToken();
  const rtHash = hashToken(refresh);
  const days = 7;
  await pool.query(
    `INSERT INTO refresh_tokens (user_id, token_hash, expires_at)
     VALUES ($1, $2, NOW() + INTERVAL '${days} days')`,
    [user.id, rtHash]
  );
  return { user, accessToken, refreshToken: refresh };
};

export const loginUser = async (email: string, password: string) => {
  const normalizedEmail = email.toLowerCase();
  const r = await pool.query(
    `SELECT id, email, role, password_hash, is_active FROM users WHERE email = $1`,
    [normalizedEmail]
  );
  if (r.rowCount === 0) throw new Error("Invalid credentials");

  const row = r.rows[0];
  if (!row.is_active) throw new Error("Account disabled");

  const ok = await verifyPassword(password, row.password_hash);
  if (!ok) throw new Error("Invalid credentials");

  const forcedRole = resolveConfiguredRole(row.email.toLowerCase());
  const nextRole = row.role === forcedRole ? row.role : forcedRole;
  await pool.query(
    `UPDATE users SET role = $1, last_login = NOW(), updated_at = NOW() WHERE id = $2`,
    [nextRole, row.id]
  );
  const accessToken = signAccessToken({ sub: row.id, email: row.email, role: nextRole });
  const refresh = randomRefreshToken();
  const rtHash = hashToken(refresh);
  await pool.query(`DELETE FROM refresh_tokens WHERE user_id = $1`, [row.id]);
  await pool.query(
    `INSERT INTO refresh_tokens (user_id, token_hash, expires_at)
     VALUES ($1, $2, NOW() + INTERVAL '7 days')`,
    [row.id, rtHash]
  );
  const u = await pool.query(
    `SELECT id, email, phone_number, first_name, last_name, role, created_at FROM users WHERE id = $1`,
    [row.id]
  );
  return { user: u.rows[0], accessToken, refreshToken: refresh };
};

export const refreshUserToken = async (refreshToken: string) => {
  const h = hashToken(refreshToken);
  const r = await pool.query(
    `SELECT rt.user_id, u.email, u.role, rt.expires_at
     FROM refresh_tokens rt
     JOIN users u ON u.id = rt.user_id
     WHERE rt.token_hash = $1 AND rt.expires_at > NOW()`,
    [h]
  );
  if (r.rowCount === 0) throw new Error("Invalid refresh token");

  const { user_id, email, role } = r.rows[0];
  const accessToken = signAccessToken({ sub: user_id, email, role });
  const newRefresh = randomRefreshToken();
  const newHash = hashToken(newRefresh);
  await pool.query(`DELETE FROM refresh_tokens WHERE user_id = $1`, [user_id]);
  await pool.query(
    `INSERT INTO refresh_tokens (user_id, token_hash, expires_at)
     VALUES ($1, $2, NOW() + INTERVAL '7 days')`,
    [user_id, newHash]
  );
  return { accessToken, refreshToken: newRefresh };
};

export const logoutUser = async (userId: string) => {
  await pool.query(`DELETE FROM refresh_tokens WHERE user_id = $1`, [userId]);
};
