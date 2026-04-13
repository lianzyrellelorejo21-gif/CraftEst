import jwt from "jsonwebtoken";
import { createHash, randomBytes } from "crypto";
import { env } from "../config/env.js";
export function signAccessToken(payload) {
    return jwt.sign(payload, env.jwtAccessSecret, {
        expiresIn: env.jwtAccessExpires,
    });
}
export function verifyAccessToken(token) {
    const decoded = jwt.verify(token, env.jwtAccessSecret);
    return decoded;
}
export function signRefreshToken(userId) {
    return jwt.sign({ sub: userId, typ: "refresh" }, env.jwtRefreshSecret, {
        expiresIn: env.jwtRefreshExpires,
    });
}
export function verifyRefreshToken(token) {
    return jwt.verify(token, env.jwtRefreshSecret);
}
export function hashToken(token) {
    return createHash("sha256").update(token).digest("hex");
}
export function randomRefreshToken() {
    return randomBytes(48).toString("base64url");
}
