import test from "node:test";
import assert from "node:assert/strict";
import { hashToken, randomRefreshToken, signAccessToken, verifyAccessToken } from "../utils/jwt.js";
test("access token can be signed and verified", () => {
    const token = signAccessToken({
        sub: "user-1",
        email: "sample@example.com",
        role: "customer",
    });
    const payload = verifyAccessToken(token);
    assert.equal(payload.sub, "user-1");
    assert.equal(payload.email, "sample@example.com");
    assert.equal(payload.role, "customer");
});
test("refresh token hash is deterministic for same token", () => {
    const rt = randomRefreshToken();
    assert.equal(hashToken(rt), hashToken(rt));
});
