import { Router } from "express";
import { requireAuth } from "../middleware/authMiddleware.js";
import * as authController from "../controllers/authController.js";
import type { AuthedRequest } from "../middleware/authMiddleware.js";

const router = Router();

router.post("/register", authController.register);
router.post("/login", authController.login);
router.post("/refresh-token", authController.refreshToken);
router.post("/logout", requireAuth, (req, res, next) => {
  authController.logout(req as AuthedRequest, res, next);
});
router.post("/forgot-password", authController.forgotPassword);
router.post("/reset-password", authController.resetPassword);

export default router;
