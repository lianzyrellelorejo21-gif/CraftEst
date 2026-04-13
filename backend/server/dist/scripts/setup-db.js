import pg from "pg";
import { env } from "../config/env.js";
async function setupDatabase() {
    const url = new URL(env.databaseUrl);
    const dbName = (url.pathname || "/flower_shop_db").replace(/^\//, "") || "flower_shop_db";
    // Connect to default 'postgres' database using the same credentials from DATABASE_URL.
    url.pathname = "/postgres";
    const defaultPool = new pg.Pool({
        connectionString: url.toString(),
    });
    const client = await defaultPool.connect();
    try {
        const result = await client.query("SELECT 1 FROM pg_database WHERE datname = $1", [dbName]);
        if (result.rows.length === 0) {
            await client.query(`CREATE DATABASE "${dbName.replace(/"/g, "\"\"")}"`);
            console.log(`Database '${dbName}' created successfully.`);
        }
        else {
            console.log(`Database '${dbName}' already exists.`);
        }
    }
    finally {
        client.release();
        await defaultPool.end();
    }
}
setupDatabase().catch((e) => {
    console.error("Error setting up database:", e);
    process.exit(1);
});
