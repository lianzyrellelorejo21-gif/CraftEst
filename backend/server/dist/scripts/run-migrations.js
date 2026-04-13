import { readFile, readdir } from "fs/promises";
import { dirname, join } from "path";
import { fileURLToPath } from "url";
import pg from "pg";
import { env } from "../config/env.js";
const __dirname = dirname(fileURLToPath(import.meta.url));
const migrationsDir = join(__dirname, "..", "..", "..", "..", "database", "migrations");
async function main() {
    const pool = new pg.Pool({ connectionString: env.databaseUrl });
    const files = (await readdir(migrationsDir))
        .filter((f) => f.endsWith(".sql"))
        .sort();
    const client = await pool.connect();
    try {
        await client.query(`
      CREATE TABLE IF NOT EXISTS schema_migrations (
        filename TEXT PRIMARY KEY,
        applied_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
      )
    `);
        const appliedResult = await client.query(`SELECT filename FROM schema_migrations`);
        const applied = new Set(appliedResult.rows.map((r) => r.filename));
        for (const file of files) {
            if (applied.has(file)) {
                console.log(`Skipping ${file} (already applied).`);
                continue;
            }
            const sql = await readFile(join(migrationsDir, file), "utf8");
            console.log(`Running ${file}...`);
            await client.query("BEGIN");
            try {
                await client.query(sql);
                await client.query(`INSERT INTO schema_migrations (filename) VALUES ($1)`, [file]);
                await client.query("COMMIT");
            }
            catch (e) {
                await client.query("ROLLBACK");
                throw e;
            }
        }
        console.log("Migrations complete.");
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
