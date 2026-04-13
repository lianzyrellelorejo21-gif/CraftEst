import { Router } from "express";
import { pool } from "../db/pool.js";
const router = Router();
router.get("/", async (_req, res, next) => {
    try {
        const r = await pool.query(`SELECT * FROM categories ORDER BY name`);
        res.json({ data: r.rows });
    }
    catch (e) {
        next(e);
    }
});
export default router;
