import { Router, Response, NextFunction } from "express";
import { z } from "zod";
import { pool, query } from "../db/pool";
import { requireAuth, AuthenticatedRequest } from "../middleware/auth";
import { AppError } from "../middleware/errorHandler";
import { evaluateReminderStatus } from "../services/rulesEngine";

export const vehiclesRouter = Router();
export const vehicleModelsRouter = Router();

const uuidSchema = z.string().uuid("Invalid UUID format");

const createVehicleSchema = z.object({
  vehicle_type: z.enum(["scooter", "motorcycle", "car"]),
  vehicle_model_id: z.string().uuid().optional().nullable(),
  license_plate: z.string().trim().max(20).optional().nullable(),
  current_odometer: z.number().int().min(0).optional().nullable(),
  odometer_unit: z.enum(["km", "mi"]).optional().default("km"),
});

const updateOdometerSchema = z.object({
  odometer_km: z.number().int().min(0),
  source: z.enum(["manual", "service_log", "garage_dwell"]).optional().default("manual"),
});

const createServiceSchema = z.object({
  garage_id: z.string().uuid().optional().nullable(),
  service_date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
  odometer_km: z.number().int().min(0).optional().nullable(),
  total_cost_cents: z.number().int().min(0),
  currency: z.enum(["USD", "KHR"]).optional().default("USD"),
  notes: z.string().max(1000).optional().nullable(),
  invoice_photo_url: z.string().max(500).optional().nullable(),
  items: z
    .array(
      z.object({
        component_code: z.string().min(1),
        cost_cents: z.number().int().min(0).optional().default(0),
        notes: z.string().max(500).optional().nullable(),
      })
    )
    .min(1, "At least one service item is required"),
});

async function assertVehicleOwnership(vehicleId: string, userId: string) {
  uuidSchema.parse(vehicleId);
  const res = await query<{
    id: string;
    user_id: string;
    vehicle_model_id: string | null;
    vehicle_type: string;
    license_plate: string | null;
    current_odometer: number | null;
    odometer_unit: string;
  }>(
    `SELECT id, user_id, vehicle_model_id, vehicle_type, license_plate, current_odometer, odometer_unit
     FROM vehicles WHERE id = $1`,
    [vehicleId]
  );
  if (res.rows.length === 0) {
    throw new AppError(404, "NOT_FOUND", "Vehicle not found");
  }
  if (res.rows[0].user_id !== userId) {
    throw new AppError(403, "FORBIDDEN", "You do not own this vehicle");
  }
  return res.rows[0];
}

// Helper: GET /api/v1/vehicle-models
vehicleModelsRouter.get("/", async (_req, res, next) => {
  try {
    const models = await query(
      `SELECT id, vehicle_type, make, model FROM vehicle_models ORDER BY vehicle_type, make, model`
    );
    res.status(200).json({ data: models.rows });
  } catch (err) {
    next(err);
  }
});

// EP-02: POST /api/v1/vehicles
vehiclesRouter.post(
  "/",
  requireAuth,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    const client = await pool.connect();
    try {
      const parsed = createVehicleSchema.parse(req.body);
      const userId = req.user!.userId;

      await client.query("BEGIN");

      let configModelId = parsed.vehicle_model_id ?? null;
      if (configModelId) {
        const modelCheck = await client.query<{ id: string }>(
          "SELECT id FROM vehicle_models WHERE id = $1",
          [configModelId]
        );
        if (modelCheck.rows.length === 0) {
          throw new AppError(404, "NOT_FOUND", "Vehicle model not found");
        }
      } else {
        // Fallback to Generic model for the selected vehicle_type
        const fallback = await client.query<{ id: string }>(
          `SELECT id FROM vehicle_models WHERE vehicle_type = $1 AND make = 'Generic' LIMIT 1`,
          [parsed.vehicle_type]
        );
        if (fallback.rows.length > 0) {
          configModelId = fallback.rows[0].id;
        }
      }

      const vehicleRes = await client.query<{
        id: string;
        user_id: string;
        vehicle_type: string;
        vehicle_model_id: string | null;
        license_plate: string | null;
        current_odometer: number | null;
        odometer_unit: string;
        created_at: Date;
        updated_at: Date;
      }>(
        `INSERT INTO vehicles (user_id, vehicle_model_id, vehicle_type, license_plate, current_odometer, odometer_unit)
         VALUES ($1, $2, $3, $4, $5, $6)
         RETURNING id, user_id, vehicle_type, vehicle_model_id, license_plate, current_odometer, odometer_unit, created_at, updated_at`,
        [
          userId,
          parsed.vehicle_model_id ?? null,
          parsed.vehicle_type,
          parsed.license_plate ?? null,
          parsed.current_odometer ?? null,
          parsed.odometer_unit,
        ]
      );

      const vehicle = vehicleRes.rows[0];
      let boundCount = 0;

      if (configModelId) {
        const configs = await client.query<{
          component_id: string;
          default_interval_km: number;
          default_interval_days: number;
          wear_multiplier: string;
        }>(
          `SELECT component_id, default_interval_km, default_interval_days, wear_multiplier
           FROM model_component_configs
           WHERE vehicle_model_id = $1 AND is_active = true`,
          [configModelId]
        );

        for (const cfg of configs.rows) {
          const mult = Number(cfg.wear_multiplier) || 1;
          const effKm = Math.max(1, Math.round(cfg.default_interval_km / mult));
          const effDays = Math.max(1, Math.round(cfg.default_interval_days / mult));
          const baseOdo = vehicle.current_odometer;
          const nextDueOdo = baseOdo !== null ? baseOdo + effKm : null;

          await client.query(
            `INSERT INTO reminder_rules
               (vehicle_id, component_id, interval_km, interval_days, last_serviced_odometer, last_serviced_date, next_due_odometer, next_due_date, status)
             VALUES
               ($1, $2, $3, $4, $5, CURRENT_DATE, $6, CURRENT_DATE + make_interval(days => $4::int), 'upcoming')`,
            [vehicle.id, cfg.component_id, effKm, effDays, baseOdo, nextDueOdo]
          );
          boundCount++;
        }
      }

      if (vehicle.current_odometer !== null) {
        await client.query(
          `INSERT INTO odometer_histories (vehicle_id, odometer_km, source)
           VALUES ($1, $2, 'manual')`,
          [vehicle.id, vehicle.current_odometer]
        );
      }

      await client.query("COMMIT");

      res.status(201).json({
        data: {
          ...vehicle,
          bound_reminders_count: boundCount,
        },
      });
    } catch (err) {
      await client.query("ROLLBACK");
      next(err);
    } finally {
      client.release();
    }
  }
);

// EP-03: GET /api/v1/vehicles
vehiclesRouter.get(
  "/",
  requireAuth,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const userId = req.user!.userId;
      const vehiclesRes = await query<{
        id: string;
        vehicle_type: string;
        license_plate: string | null;
        current_odometer: number | null;
        odometer_unit: string;
        make: string | null;
        model: string | null;
      }>(
        `SELECT v.id, v.vehicle_type, v.license_plate, v.current_odometer, v.odometer_unit,
                vm.make, vm.model
         FROM vehicles v
         LEFT JOIN vehicle_models vm ON vm.id = v.vehicle_model_id
         WHERE v.user_id = $1
         ORDER BY v.created_at ASC`,
        [userId]
      );

      const data = [];
      for (const v of vehiclesRes.rows) {
        const rulesRes = await query<{ status: string }>(
          `SELECT status FROM reminder_rules WHERE vehicle_id = $1 AND is_active = true`,
          [v.id]
        );
        const overdueCount = rulesRes.rows.filter((r) => r.status === "overdue").length;
        const dueSoonCount = rulesRes.rows.filter((r) => r.status === "due_soon").length;
        const overallStatus =
          overdueCount > 0 ? "overdue" : dueSoonCount > 0 ? "due_soon" : "upcoming";

        data.push({
          id: v.id,
          model: {
            make: v.make ?? "Generic",
            model: v.model ?? v.vehicle_type,
            vehicle_type: v.vehicle_type,
          },
          license_plate: v.license_plate,
          current_odometer: v.current_odometer,
          odometer_unit: v.odometer_unit,
          health_summary: {
            status: overallStatus,
            overdue_count: overdueCount,
            due_soon_count: dueSoonCount,
          },
        });
      }

      res.status(200).json({ data });
    } catch (err) {
      next(err);
    }
  }
);

// EP-04: PATCH /api/v1/vehicles/:vehicleId/odometer
vehiclesRouter.patch(
  "/:vehicleId/odometer",
  requireAuth,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    const client = await pool.connect();
    try {
      const vehicle = await assertVehicleOwnership(
        req.params.vehicleId,
        req.user!.userId
      );
      const parsed = updateOdometerSchema.parse(req.body);

      if (
        vehicle.current_odometer !== null &&
        parsed.odometer_km < vehicle.current_odometer
      ) {
        throw new AppError(
          400,
          "VALIDATION_ERROR",
          `Odometer cannot be less than previous record (${vehicle.current_odometer} ${vehicle.odometer_unit})`
        );
      }

      await client.query("BEGIN");
      await client.query(
        `UPDATE vehicles SET current_odometer = $1, updated_at = now() WHERE id = $2`,
        [parsed.odometer_km, vehicle.id]
      );
      await client.query(
        `INSERT INTO odometer_histories (vehicle_id, odometer_km, source) VALUES ($1, $2, $3)`,
        [vehicle.id, parsed.odometer_km, parsed.source]
      );

      const rules = await client.query<{
        id: string;
        code: string;
        interval_km: number;
        interval_days: number;
        last_serviced_odometer: number | null;
        last_serviced_date: string;
        next_due_odometer: number | null;
      }>(
        `SELECT rr.id, c.code, rr.interval_km, rr.interval_days, rr.last_serviced_odometer,
                rr.last_serviced_date::text, rr.next_due_odometer
         FROM reminder_rules rr
         JOIN components c ON c.id = rr.component_id
         WHERE rr.vehicle_id = $1 AND rr.is_active = true`,
        [vehicle.id]
      );

      const updatedReminders = [];
      for (const r of rules.rows) {
        const lastOdo = r.last_serviced_odometer ?? parsed.odometer_km;
        const nextDueOdo = r.next_due_odometer ?? lastOdo + r.interval_km;
        const evalRes = evaluateReminderStatus({
          currentOdometer: parsed.odometer_km,
          lastServicedOdometer: lastOdo,
          intervalKm: r.interval_km,
          lastServicedDate: r.last_serviced_date,
          intervalDays: r.interval_days,
        });

        await client.query(
          `UPDATE reminder_rules
           SET status = $1, last_serviced_odometer = $2, next_due_odometer = $3, updated_at = now()
           WHERE id = $4`,
          [evalRes.status, lastOdo, nextDueOdo, r.id]
        );

        updatedReminders.push({
          component_code: r.code,
          status: evalRes.status,
          remaining_km: evalRes.remainingKm,
          next_due_odometer: nextDueOdo,
        });
      }

      await client.query("COMMIT");

      res.status(200).json({
        data: {
          vehicle_id: vehicle.id,
          previous_odometer: vehicle.current_odometer,
          current_odometer: parsed.odometer_km,
          updated_reminders: updatedReminders,
        },
      });
    } catch (err) {
      await client.query("ROLLBACK");
      next(err);
    } finally {
      client.release();
    }
  }
);

// EP-05: GET /api/v1/vehicles/:vehicleId/reminders
vehiclesRouter.get(
  "/:vehicleId/reminders",
  requireAuth,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const vehicle = await assertVehicleOwnership(
        req.params.vehicleId,
        req.user!.userId
      );

      const rules = await query<{
        id: string;
        code: string;
        name_en: string;
        name_km: string;
        interval_km: number;
        interval_days: number;
        last_serviced_odometer: number | null;
        last_serviced_date: string;
        next_due_odometer: number | null;
        next_due_date: string;
        status: string;
      }>(
        `SELECT rr.id, c.code, c.name_en, c.name_km, rr.interval_km, rr.interval_days,
                rr.last_serviced_odometer, rr.last_serviced_date::text,
                rr.next_due_odometer, rr.next_due_date::text, rr.status
         FROM reminder_rules rr
         JOIN components c ON c.id = rr.component_id
         WHERE rr.vehicle_id = $1 AND rr.is_active = true
         ORDER BY CASE rr.status WHEN 'overdue' THEN 1 WHEN 'due_soon' THEN 2 ELSE 3 END, rr.next_due_date ASC`,
        [vehicle.id]
      );

      const data = rules.rows.map((r) => {
        const evalRes = evaluateReminderStatus({
          currentOdometer: vehicle.current_odometer,
          lastServicedOdometer: r.last_serviced_odometer,
          intervalKm: r.interval_km,
          lastServicedDate: r.last_serviced_date,
          intervalDays: r.interval_days,
        });
        return {
          id: r.id,
          component: {
            code: r.code,
            name_en: r.name_en,
            name_km: r.name_km,
          },
          interval_km: r.interval_km,
          interval_days: r.interval_days,
          last_serviced_odometer: r.last_serviced_odometer,
          last_serviced_date: r.last_serviced_date,
          next_due_odometer: r.next_due_odometer,
          next_due_date: r.next_due_date,
          status: evalRes.status,
          remaining_km: evalRes.remainingKm,
          remaining_days: evalRes.remainingDays,
          wear_ratio: evalRes.wearRatio,
        };
      });

      res.status(200).json({ data });
    } catch (err) {
      next(err);
    }
  }
);

// EP-06: POST /api/v1/vehicles/:vehicleId/services
vehiclesRouter.post(
  "/:vehicleId/services",
  requireAuth,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    const client = await pool.connect();
    try {
      const vehicle = await assertVehicleOwnership(
        req.params.vehicleId,
        req.user!.userId
      );
      const parsed = createServiceSchema.parse(req.body);

      if (
        parsed.odometer_km !== undefined &&
        parsed.odometer_km !== null &&
        vehicle.current_odometer !== null &&
        parsed.odometer_km < vehicle.current_odometer
      ) {
        throw new AppError(
          400,
          "VALIDATION_ERROR",
          `Odometer cannot be less than previous record (${vehicle.current_odometer} ${vehicle.odometer_unit})`
        );
      }

      await client.query("BEGIN");

      if (parsed.garage_id) {
        const gRes = await client.query("SELECT id FROM garages WHERE id = $1", [
          parsed.garage_id,
        ]);
        if (gRes.rows.length === 0) {
          throw new AppError(404, "NOT_FOUND", "Garage not found");
        }
      }

      const serviceDate =
        parsed.service_date ?? new Date().toISOString().slice(0, 10);
      const logRes = await client.query<{ id: string }>(
        `INSERT INTO service_logs
           (vehicle_id, garage_id, service_date, odometer_km, total_cost_cents, currency, notes, invoice_photo_url)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
         RETURNING id`,
        [
          vehicle.id,
          parsed.garage_id ?? null,
          serviceDate,
          parsed.odometer_km ?? null,
          parsed.total_cost_cents,
          parsed.currency,
          parsed.notes ?? null,
          parsed.invoice_photo_url ?? null,
        ]
      );
      const serviceLogId = logRes.rows[0].id;

      const effectiveOdo =
        parsed.odometer_km !== undefined && parsed.odometer_km !== null
          ? parsed.odometer_km
          : vehicle.current_odometer;

      if (parsed.odometer_km !== undefined && parsed.odometer_km !== null) {
        await client.query(
          `UPDATE vehicles SET current_odometer = $1, updated_at = now() WHERE id = $2`,
          [parsed.odometer_km, vehicle.id]
        );
        await client.query(
          `INSERT INTO odometer_histories (vehicle_id, odometer_km, source) VALUES ($1, $2, 'service_log')`,
          [vehicle.id, parsed.odometer_km]
        );
      }

      const resetReminders = [];
      for (const item of parsed.items) {
        const compRes = await client.query<{ id: string; code: string }>(
          "SELECT id, code FROM components WHERE code = $1",
          [item.component_code]
        );
        if (compRes.rows.length === 0) {
          throw new AppError(
            400,
            "VALIDATION_ERROR",
            `Unknown component_code: ${item.component_code}`
          );
        }
        const comp = compRes.rows[0];

        await client.query(
          `INSERT INTO service_log_items (service_log_id, component_id, cost_cents, notes)
           VALUES ($1, $2, $3, $4)`,
          [serviceLogId, comp.id, item.cost_cents, item.notes ?? null]
        );

        const ruleRes = await client.query<{
          id: string;
          interval_km: number;
          interval_days: number;
        }>(
          `SELECT id, interval_km, interval_days
           FROM reminder_rules
           WHERE vehicle_id = $1 AND component_id = $2`,
          [vehicle.id, comp.id]
        );

        if (ruleRes.rows.length > 0) {
          const rule = ruleRes.rows[0];
          const nextDueOdo =
            effectiveOdo !== null ? effectiveOdo + rule.interval_km : null;
          const upd = await client.query<{ next_due_date: string }>(
            `UPDATE reminder_rules
             SET last_serviced_odometer = $1,
                 last_serviced_date = $2::date,
                 next_due_odometer = $3,
                 next_due_date = ($2::date + make_interval(days => $4::int))::date,
                 status = 'upcoming',
                 updated_at = now()
             WHERE id = $5
             RETURNING next_due_date::text`,
            [effectiveOdo, serviceDate, nextDueOdo, rule.interval_days, rule.id]
          );
          resetReminders.push({
            component_code: comp.code,
            new_status: "upcoming",
            next_due_odometer: nextDueOdo,
            next_due_date: upd.rows[0].next_due_date,
          });
        }
      }

      await client.query("COMMIT");

      res.status(201).json({
        data: {
          service_log_id: serviceLogId,
          vehicle_id: vehicle.id,
          odometer_km: parsed.odometer_km ?? null,
          total_cost_cents: parsed.total_cost_cents,
          reset_reminders: resetReminders,
        },
      });
    } catch (err) {
      await client.query("ROLLBACK");
      next(err);
    } finally {
      client.release();
    }
  }
);

// EP-07: GET /api/v1/vehicles/:vehicleId/services
vehiclesRouter.get(
  "/:vehicleId/services",
  requireAuth,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const vehicle = await assertVehicleOwnership(
        req.params.vehicleId,
        req.user!.userId
      );

      const logsRes = await query<{
        id: string;
        service_date: string;
        odometer_km: number | null;
        total_cost_cents: number;
        currency: string;
        notes: string | null;
        garage_name: string | null;
      }>(
        `SELECT sl.id, sl.service_date::text, sl.odometer_km, sl.total_cost_cents,
                sl.currency, sl.notes, g.name AS garage_name
         FROM service_logs sl
         LEFT JOIN garages g ON g.id = sl.garage_id
         WHERE sl.vehicle_id = $1
         ORDER BY sl.service_date DESC, sl.created_at DESC`,
        [vehicle.id]
      );

      const data = [];
      for (const log of logsRes.rows) {
        const itemsRes = await query<{
          code: string;
          name_km: string;
          name_en: string;
          cost_cents: number;
        }>(
          `SELECT c.code, c.name_km, c.name_en, sli.cost_cents
           FROM service_log_items sli
           JOIN components c ON c.id = sli.component_id
           WHERE sli.service_log_id = $1`,
          [log.id]
        );
        data.push({
          ...log,
          items: itemsRes.rows,
        });
      }

      res.status(200).json({ data });
    } catch (err) {
      next(err);
    }
  }
);
