import { readFile } from "fs/promises";
import { dirname, join } from "path";
import { fileURLToPath } from "url";
import pg from "pg";
import { env } from "../config/env.js";

const __dirname = dirname(fileURLToPath(import.meta.url));
const root = join(__dirname, "..", "..", "..", "..");

async function main() {
  const pool = new pg.Pool({ connectionString: env.databaseUrl });
  const categories = JSON.parse(await readFile(join(root, "database", "seeds", "categories.json"), "utf8")) as {
    name: string;
    slug: string;
    description?: string;
  }[];
  const products = JSON.parse(await readFile(join(root, "database", "seeds", "sample_products.json"), "utf8")) as {
    name: string;
    description: string;
    price: number;
    category_slug: string;
    stock_quantity: number;
    image_urls: string[];
  }[];
  const flowers = JSON.parse(await readFile(join(root, "database", "seeds", "flowers.json"), "utf8")) as {
    name: string;
    category: string;
    price_per_stem: number;
    available_stock: number;
    description?: string;
    colors?: string[];
  }[];

  const client = await pool.connect();
  try {
    const slugToId = new Map<string, string>();
    for (const c of categories) {
      const r = await client.query(
        `INSERT INTO categories (name, slug, description) VALUES ($1, $2, $3)
         ON CONFLICT (slug) DO UPDATE SET name = EXCLUDED.name
         RETURNING id, slug`,
        [c.name, c.slug, c.description ?? null],
      );
      slugToId.set(r.rows[0].slug as string, r.rows[0].id as string);
    }
    for (const p of products) {
      const cid = slugToId.get(p.category_slug);
      if (!cid) continue;
      await client.query(
        `INSERT INTO products (name, description, price, category_id, stock_quantity, image_urls)
         VALUES ($1, $2, $3, $4, $5, $6)`,
        [p.name, p.description, p.price, cid, p.stock_quantity, p.image_urls],
      );
    }
    for (const f of flowers) {
      await client.query(
        `INSERT INTO flowers (name, description, category, price_per_stem, available_stock, colors)
         VALUES ($1, $2, $3, $4, $5, $6::jsonb)
         ON CONFLICT (name, category) DO UPDATE
         SET description = EXCLUDED.description,
             price_per_stem = EXCLUDED.price_per_stem,
             available_stock = EXCLUDED.available_stock,
             colors = EXCLUDED.colors,
             updated_at = NOW()`,
        [
          f.name,
          f.description ?? null,
          f.category,
          f.price_per_stem,
          f.available_stock,
          JSON.stringify(f.colors ?? []),
        ],
      );
    }
    console.log("Seed complete.");
  } finally {
    client.release();
    await pool.end();
  }
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
