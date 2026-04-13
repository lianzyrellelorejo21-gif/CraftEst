import { randomUUID } from "crypto";
import type { Request, Response, NextFunction } from "express";
import { incrementCounter } from "../observability/metrics.js";

type ReqWithContext = Request & {
  requestId?: string;
  startMs?: number;
  userId?: string;
};

export function requestContextMiddleware(req: ReqWithContext, res: Response, next: NextFunction): void {
  req.requestId = req.header("x-request-id") || randomUUID();
  req.startMs = Date.now();
  res.setHeader("x-request-id", req.requestId);

  res.on("finish", () => {
    const durationMs = Date.now() - (req.startMs ?? Date.now());
    const line = {
      request_id: req.requestId,
      method: req.method,
      path: req.originalUrl,
      status: res.statusCode,
      duration_ms: durationMs,
      user_id: (req as { userId?: string }).userId ?? null,
    };
    console.log(JSON.stringify(line));

    if (req.method === "POST" && req.path === "/api/orders" && res.statusCode >= 200 && res.statusCode < 300) {
      incrementCounter("orders_created_total");
    }
    if (req.method === "POST" && req.path === "/api/checkout/confirm" && res.statusCode >= 400) {
      incrementCounter("checkout_failed_total");
    }
  });

  next();
}
