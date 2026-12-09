import { Router, Response, NextFunction } from "express";
import { z } from "zod";
import { pool, query } from "../db/pool";
import { requireAuth, AuthenticatedRequest } from "../middleware/auth";
import { AppError } from "../middleware/errorHandler";
import {
  fetchNearbyGoogleGarages,
  fetchNearbyOsmGarages,
} from "../services/googlePlaces";

export const garagesRouter = Router();

const createGarageSchema = z.object({
  name: z.string().trim().min(1, "Shop name is required").max(150),
  phone: z.string().trim().max(20).optional().nullable(),
  address: z.string().trim().max(255).optional().nullable(),
  latitude: z.number().min(-90).max(90),
  longitude: z.number().min(-180).max(180),
  radius_meters: z.number().int().positive().optional().default(50),
  dwell_threshold_seconds: z.number().int().min(60).optional().default(900),
});

const listGaragesQuerySchema = z.object({
  lat: z.coerce.number().min(-90).max(90).optional(),
  lng: z.coerce.number().min(-180).max(180).optional(),
  radius_m: z.coerce.number().positive().optional(),
});

// EP-08: POST /api/v1/garages
garagesRouter.post(
  "/",
  requireAuth,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    const client = await pool.connect();
    try {
      const parsed = createGarageSchema.parse(req.body);
      const userId = req.user!.userId;

      await client.query("BEGIN");
      const garageRes = await client.query<{
        id: string;
        name: string;
        phone: string | null;
        address: string | null;
        latitude: string;
        longitude: string;
        is_verified: boolean;
        created_at: Date;
      }>(
        `INSERT INTO garages (user_id, name, phone, address, latitude, longitude, is_verified)
         VALUES ($1, $2, $3, $4, $5, $6, false)
         RETURNING id, name, phone, address, latitude, longitude, is_verified, created_at`,
        [
          userId,
          parsed.name,
          parsed.phone ?? null,
          parsed.address ?? null,
          parsed.latitude,
          parsed.longitude,
        ]
      );

      const g = garageRes.rows[0];
      const fenceRes = await client.query<{
        id: string;
        radius_meters: number;
        dwell_threshold_seconds: number;
        is_active: boolean;
      }>(
        `INSERT INTO geofences (user_id, garage_id, latitude, longitude, radius_meters, dwell_threshold_seconds, is_active)
         VALUES ($1, $2, $3, $4, $5, $6, true)
         RETURNING id, radius_meters, dwell_threshold_seconds, is_active`,
        [
          userId,
          g.id,
          parsed.latitude,
          parsed.longitude,
          parsed.radius_meters,
          parsed.dwell_threshold_seconds,
        ]
      );
      await client.query("COMMIT");

      res.status(201).json({
        data: {
          id: g.id,
          name: g.name,
          phone: g.phone,
          address: g.address,
          latitude: Number(g.latitude),
          longitude: Number(g.longitude),
          is_verified: g.is_verified,
          geofence: fenceRes.rows[0],
          created_at: g.created_at,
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

// EP-09: GET /api/v1/garages
garagesRouter.get(
  "/",
  requireAuth,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const q = listGaragesQuerySchema.parse(req.query);
      const userId = req.user!.userId;

      if ((q.lat !== undefined) !== (q.lng !== undefined)) {
        throw new AppError(
          400,
          "VALIDATION_ERROR",
          "Both lat and lng must be provided together"
        );
      }

      const result = await query<{
        id: string;
        user_id: string | null;
        name: string;
        phone: string | null;
        address: string | null;
        latitude: string;
        longitude: string;
        is_verified: boolean;
        fence_id: string | null;
        radius_meters: number | null;
        dwell_threshold_seconds: number | null;
        fence_active: boolean | null;
      }>(
        `SELECT g.id, g.user_id, g.name, g.phone, g.address, g.latitude, g.longitude, g.is_verified,
                gf.id AS fence_id, gf.radius_meters, gf.dwell_threshold_seconds, gf.is_active AS fence_active
         FROM garages g
         LEFT JOIN LATERAL (
           SELECT id, radius_meters, dwell_threshold_seconds, is_active
           FROM geofences
           WHERE garage_id = g.id AND (user_id = $1 OR user_id IS NULL)
           ORDER BY user_id NULLS LAST
           LIMIT 1
         ) gf ON true
         WHERE g.user_id IS NULL OR g.user_id = $1
         ORDER BY g.is_verified ASC, g.created_at DESC`,
        [userId]
      );

      let items: Array<{
        id: string;
        name: string;
        phone: string | null;
        address: string | null;
        latitude: number;
        longitude: number;
        is_verified: boolean;
        is_user_pin: boolean;
        source?: string;
        geofence: {
          id: string | null;
          radius_meters: number | null;
          dwell_threshold_seconds: number | null;
          is_active: boolean | null;
        } | null;
      }> = result.rows.map((r) => ({
        id: r.id,
        name: r.name,
        phone: r.phone,
        address: r.address,
        latitude: Number(r.latitude),
        longitude: Number(r.longitude),
        is_verified: r.is_verified,
        is_user_pin: r.user_id === userId,
        geofence: r.fence_id
          ? {
              id: r.fence_id,
              radius_meters: r.radius_meters,
              dwell_threshold_seconds: r.dwell_threshold_seconds,
              is_active: r.fence_active,
            }
          : null,
      }));

      if (q.lat !== undefined && q.lng !== undefined) {
        if (q.radius_m !== undefined) {
          const toRad = (deg: number) => (deg * Math.PI) / 180;
          items = items.filter((item) => {
            const R = 6371000;
            const dLat = toRad(item.latitude - q.lat!);
            const dLon = toRad(item.longitude - q.lng!);
            const a =
              Math.sin(dLat / 2) ** 2 +
              Math.cos(toRad(q.lat!)) *
                Math.cos(toRad(item.latitude)) *
                Math.sin(dLon / 2) ** 2;
            const dist = R * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
            return dist <= q.radius_m!;
          });
        }

        let externalPlaces = await fetchNearbyGoogleGarages(
          q.lat,
          q.lng,
          q.radius_m ?? 3000
        );
        if (externalPlaces.length === 0) {
          externalPlaces = await fetchNearbyOsmGarages(
            q.lat,
            q.lng,
            q.radius_m ?? 3000
          );
        }
        const existingNames = new Set(
          items.map((i) => i.name.trim().toLowerCase())
        );
        for (const place of externalPlaces) {
          if (!existingNames.has(place.name.trim().toLowerCase())) {
            items.push(place);
          }
        }
      }

      res.status(200).json({ data: items });
    } catch (err) {
      next(err);
    }
  }
);
