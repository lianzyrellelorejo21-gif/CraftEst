import pg from "pg";
import { env } from "../config/env.js";
async function checkTables() {
    const pool = new pg.Pool({ connectionString: env.databaseUrl });
    const client = await pool.connect();
    try {
        const result = await client.query("SELECT table_name FROM information_schema.tables WHERE table_schema = 'public'");
        console.log("Tables in flower_shop_db:");
        result.rows.forEach((row) => console.log("  -", row.table_name));
    }
    finally {
        client.release();
        await pool.end();
    }
}
checkTables().catch((e) => {
    console.error("Error:", e);
    process.exit(1);
});
