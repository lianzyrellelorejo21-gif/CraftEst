import pg from "pg";
import { hashPassword } from "../utils/password.js";
import { env } from "../config/env.js";
async function main() {
    const email = process.env.EMAIL?.trim().toLowerCase();
    const newPassword = process.env.NEW_PASSWORD;
    if (!email || !newPassword) {
        console.error("Usage: EMAIL=user@email.com NEW_PASSWORD=yourpassword npm run reset-password");
        process.exit(1);
    }
    if (newPassword.length < 8) {
        console.error("NEW_PASSWORD must be at least 8 characters.");
        process.exit(1);
    }
    const pool = new pg.Pool({ connectionString: env.databaseUrl });
    const client = await pool.connect();
    try {
        const existing = await client.query(`SELECT id, email FROM users WHERE email = $1`, [email]);
        if (existing.rowCount === 0) {
            console.error(`No user found for email: ${email}`);
            process.exit(1);
        }
        const passwordHash = await hashPassword(newPassword);
        await client.query(`UPDATE users SET password_hash = $1, updated_at = NOW() WHERE email = $2`, [passwordHash, email]);
        await client.query(`DELETE FROM refresh_tokens WHERE user_id = $1`, [existing.rows[0].id]);
        console.log(`Password reset successful for ${email}`);
    }
    finally {
        client.release();
        await pool.end();
    }
}
main().catch((e) => {
    console.error(e);
    process.exit(1);
});
