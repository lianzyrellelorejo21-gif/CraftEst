import { Request, Response, NextFunction } from "express";
import { z } from "zod";
import * as authService from "../services/authService.js";
import type { AuthedRequest } from "../middleware/authMiddleware.js";

const registerSchema = z.object({
  email: z.string().email(),
  password: z.string().min(8),
  phone_number: z.string().min(5),
  first_name: z.string().min(1),
  last_name: z.string().min(1),
});

export const register = async (req: Request, res: Response, next: NextFunction) => {
  try {
    const body = registerSchema.parse(req.body);
    const result = await authService.registerUser(body);
    res.status(201).json(result);
  } catch (e) {
    if ((e as { code?: string }).code === "23505") {
      res.status(409).json({ error: "Email already registered" });
      return;
    }
    next(e);
  }
};

const loginSchema = z.object({
  email: z.string().email(),
  password: z.string(),
});

export const login = async (req: Request, res: Response, next: NextFunction) => {
  try {
    const body = loginSchema.parse(req.body);
    const result = await authService.loginUser(body.email, body.password);
    res.json(result);
  } catch (e) {
    if (e instanceof Error && (e.message === "Invalid credentials" || e.message === "Account disabled")) {
      res.status(e.message === "Account disabled" ? 403 : 401).json({ error: e.message });
      return;
    }
    next(e);
  }
};

const refreshSchema = z.object({ refreshToken: z.string().min(10) });

export const refreshToken = async (req: Request, res: Response, next: NextFunction) => {
  try {
    const body = refreshSchema.parse(req.body);
    const result = await authService.refreshUserToken(body.refreshToken);
    res.json(result);
  } catch (e) {
    if (e instanceof Error && e.message === "Invalid refresh token") {
      res.status(401).json({ error: e.message });
      return;
    }
    next(e);
  }
};

export const logout = async (req: AuthedRequest, res: Response, next: NextFunction) => {
  try {
    await authService.logoutUser(req.userId!);
    res.json({ ok: true });
  } catch (e) {
    next(e);
  }
};

export const forgotPassword = async (_req: Request, res: Response) => {
  res.json({ message: "If the email exists, reset instructions will be sent." });
};

export const resetPassword = async (_req: Request, res: Response) => {
  res.status(501).json({ error: "Not implemented — configure email provider" });
};
