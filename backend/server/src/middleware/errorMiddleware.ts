import type { Request, Response, NextFunction } from "express";
import { ZodError } from "zod";

export function errorMiddleware(
  err: unknown,
  req: Request,
  res: Response,
  _next: NextFunction,
): void {
  console.error(err);
  const requestId = (req as { requestId?: string }).requestId;

  if (err instanceof ZodError) {
    res.status(400).json({
      error: "Validation failed",
      code: "VALIDATION_ERROR",
      details: err.issues.map((i) => ({
        path: i.path.join("."),
        message: i.message,
      })),
      request_id: requestId,
    });
    return;
  }

  const message = err instanceof Error ? err.message : "Internal error";
  const status = (err as { status?: number }).status ?? 500;
  res.status(status).json({
    error: message,
    code: status >= 500 ? "INTERNAL_ERROR" : "REQUEST_ERROR",
    request_id: requestId,
  });
}
