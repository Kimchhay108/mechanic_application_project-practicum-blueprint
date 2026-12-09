import { Router } from "express";

export const healthRouter = Router();

// EP-01: GET /api/v1/health
healthRouter.get("/", (_req, res) => {
  res.status(200).json({
    status: "ok",
    timestamp: new Date().toISOString(),
  });
});
