import pg from "pg";
import { env } from "../config/env.js";
async function main() {
    const pool = new pg.Pool({ connectionString: env.databaseUrl });
    const client = await pool.connect();
    try {
        await client.query("BEGIN");
        if (env.adminEmails.length > 0) {
            const res = await client.query(`UPDATE users
         SET role = 'admin', updated_at = NOW()
         WHERE LOWER(email) = ANY($1::text[])
         RETURNING id, email, role`, [env.adminEmails]);
            console.log(`Promoted ${res.rowCount ?? 0} user(s) to admin.`);
        }
        else {
            console.log("ADMIN_EMAILS is empty; skipping admin sync.");
        }
        if (env.sellerEmail) {
            await client.query(`UPDATE users
         SET role = 'customer', updated_at = NOW()
         WHERE role = 'seller' AND LOWER(email) <> $1`, [env.sellerEmail]);
            const res = await client.query(`UPDATE users
         SET role = 'seller', updated_at = NOW()
         WHERE LOWER(email) = $1
         RETURNING id, email, role`, [env.sellerEmail]);
            console.log(`Seller sync applied to ${res.rowCount ?? 0} user(s).`);
        }
        else {
            console.log("SELLER_EMAIL is empty; skipping seller sync.");
        }
        await client.query("COMMIT");
        console.log("Role sync complete.");
    }
    catch (e) {
        await client.query("ROLLBACK");
        throw e;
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
