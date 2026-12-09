import { Router, Request, Response, NextFunction } from "express";
import bcrypt from "bcryptjs";
import { z } from "zod";
import { query } from "../db/pool";
import { AppError } from "../middleware/errorHandler";
import { signToken } from "../middleware/auth";

export const authRouter = Router();

const registerSchema = z.object({
  phone: z.string().trim().min(7, "Phone number is too short").max(20),
  password: z.string().min(6, "Password must be at least 6 characters"),
  full_name: z.string().trim().min(1, "Full name is required").max(100),
  language_preference: z.enum(["km", "en"]).optional().default("km"),
});

const loginSchema = z.object({
  phone: z.string().trim().min(7, "Phone number is required").max(20),
  password: z.string().min(1, "Password is required"),
});

// EP-10: POST /api/v1/auth/register
authRouter.post(
  "/register",
  async (req: Request, res: Response, next: NextFunction) => {
    try {
      const parsed = registerSchema.parse(req.body);
      const existing = await query<{ id: string }>(
        "SELECT id FROM users WHERE phone = $1",
        [parsed.phone]
      );
      if (existing.rows.length > 0) {
        throw new AppError(409, "CONFLICT", "Phone number is already registered");
      }

      const passwordHash = await bcrypt.hash(parsed.password, 10);
      const inserted = await query<{
        id: string;
        phone: string;
        full_name: string;
        role: "rider" | "admin";
        language_preference: string;
      }>(
        `INSERT INTO users (phone, password_hash, role, full_name, language_preference)
         VALUES ($1, $2, 'rider', $3, $4)
         RETURNING id, phone, full_name, role, language_preference`,
        [parsed.phone, passwordHash, parsed.full_name, parsed.language_preference]
      );

      const user = inserted.rows[0];
      const token = signToken({
        userId: user.id,
        phone: user.phone,
        role: user.role,
      });

      res.status(201).json({
        data: {
          token,
          user,
        },
      });
    } catch (err) {
      next(err);
    }
  }
);

// EP-11: POST /api/v1/auth/login
authRouter.post(
  "/login",
  async (req: Request, res: Response, next: NextFunction) => {
    try {
      const parsed = loginSchema.parse(req.body);
      const found = await query<{
        id: string;
        phone: string;
        password_hash: string;
        role: "rider" | "admin";
        full_name: string;
        language_preference: string;
      }>(
        "SELECT id, phone, password_hash, role, full_name, language_preference FROM users WHERE phone = $1",
        [parsed.phone]
      );

      if (found.rows.length === 0) {
        throw new AppError(401, "UNAUTHORIZED", "Invalid phone number or password");
      }

      const user = found.rows[0];
      const valid = await bcrypt.compare(parsed.password, user.password_hash);
      if (!valid) {
        throw new AppError(401, "UNAUTHORIZED", "Invalid phone number or password");
      }

      const token = signToken({
        userId: user.id,
        phone: user.phone,
        role: user.role,
      });

      res.status(200).json({
        data: {
          token,
          user: {
            id: user.id,
            phone: user.phone,
            full_name: user.full_name,
            role: user.role,
            language_preference: user.language_preference,
          },
        },
      });
    } catch (err) {
      next(err);
    }
  }
);
