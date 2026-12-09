import express from "express";
import cors from "cors";
import { healthRouter } from "./routes/health";
import { authRouter } from "./routes/auth";
import { vehiclesRouter, vehicleModelsRouter } from "./routes/vehicles";
import { garagesRouter } from "./routes/garages";
import { errorHandler } from "./middleware/errorHandler";

export function createApp() {
  const app = express();
  app.use(cors());
  app.use(express.json());

  app.use("/api/v1/health", healthRouter);
  app.use("/api/v1/auth", authRouter);
  app.use("/api/v1/vehicle-models", vehicleModelsRouter);
  app.use("/api/v1/vehicles", vehiclesRouter);
  app.use("/api/v1/garages", garagesRouter);

  app.use((_req, res) => {
    res.status(404).json({
      error: {
        code: "NOT_FOUND",
        message: "Route not found",
        details: [],
      },
    });
  });

  app.use(errorHandler);
  return app;
}
