import type { Request, Response, NextFunction } from "express";

type Bucket = {
  count: number;
  resetAt: number;
};

const buckets = new Map<string, Bucket>();

function clientKey(req: Request): string {
  const xfwd = req.header("x-forwarded-for");
  if (xfwd) return xfwd.split(",")[0].trim();
  return req.ip || "unknown";
}

export function rateLimitMiddleware(maxRequests: number, windowMs: number) {
  return (req: Request, res: Response, next: NextFunction): void => {
    const now = Date.now();
    const key = clientKey(req);
    const bucket = buckets.get(key);

    if (!bucket || now > bucket.resetAt) {
      buckets.set(key, { count: 1, resetAt: now + windowMs });
      next();
      return;
    }

    if (bucket.count >= maxRequests) {
      const retryAfterSec = Math.ceil((bucket.resetAt - now) / 1000);
      res.setHeader("retry-after", String(retryAfterSec));
      res.status(429).json({ error: "Too many requests", code: "RATE_LIMITED" });
      return;
    }

    bucket.count += 1;
    buckets.set(key, bucket);
    next();
  };
}
