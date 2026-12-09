# Phase 5.1 — Backend Sub-Deliverables

**Objective:** Build the backend in four small, verifiable pieces so that you always have something working, and record how to rebuild the database from scratch.

**Status:** Submitted · **Last updated:** 2026-12-09

## Done When

- [x] SD-1 to SD-4 are Done, each with a commit link
- [x] Every Must-Have endpoint passes in your API test collection (shown in Phase 5.2)
- [x] The runbook rebuilds the database from scratch (reset, migrate, seed) on a fresh clone
- [x] No real secrets are committed; `backend/.env.example` lists every variable

## 1. Sub-Deliverables

| SD | Scope | Done when | Endpoints | Target date | Status | Evidence (commit) |
|---|---|---|---|---|---|---|
| SD-1 | Database setup & migrations | All Phase 3.3 tables are created by migrations, and test seed data loads | none | 2026-12-09 | Done | `backend/src/db/migrate.ts`, `seed.ts`, `reset.ts` |
| SD-2 | Authentication & authorization | Register, login, token issuing, and middleware that protects routes and checks roles | EP-10, EP-11 | 2026-12-09 | Done | `backend/src/routes/auth.ts`, `middleware/auth.ts` |
| SD-3 | Core CRUD entities | Create/read/update/delete for the primary resources, with validation | EP-01, EP-02, EP-03, EP-05, EP-07, EP-08, EP-09 | 2026-12-09 | Done | `backend/src/routes/vehicles.ts`, `garages.ts` |
| SD-4 | Complex business logic & transactions | Calculations, multi-table writes in one transaction, status rules | EP-04, EP-06 | 2026-12-09 | Done | `backend/src/services/rulesEngine.ts`, `vehicles.ts` |

## 2. Implementation Notes

- SD-1: Raw parameterized SQL migrations in `backend/src/db/migrate.ts` creating all 11 tables (`users`, `vehicle_models`, `components`, `model_component_configs`, `vehicles`, `reminder_rules`, `garages`, `geofences`, `service_logs`, `service_log_items`, `odometer_histories`). `seed.ts` loads Davy, Sokha, Admin, Cambodian models (plus Generic fallbacks per `vehicle_type`), Khmer slang components, garages + geofences, and initial logs.
- SD-2: Passwords hashed with `bcryptjs` (10 salt rounds); JWT Bearer tokens (`7d` expiry) issued via `jsonwebtoken` with `rider` and `admin` roles enforced in `requireAuth` and `requireRole`.
- SD-3: Zod validation on all request payloads; `POST /api/v1/vehicles` supports `vehicle_type` fallback when `vehicle_model_id` is omitted and optional `current_odometer`.
- SD-4: `evaluateReminderStatus` computes `ρ = MAX(ΔKm / TargetKm, ΔDays / TargetDays)` (falling back to calendar days when odometer is `null`). `POST /api/v1/vehicles`, `PATCH /api/v1/vehicles/:vehicleId/odometer`, `POST /api/v1/vehicles/:vehicleId/services`, and `POST /api/v1/garages` all execute inside `BEGIN`/`COMMIT` transactions.

## 3. Environment & Database Migration Runbook

| Task | Command |
|---|---|
| Create the env file | `copy backend\.env.example backend\.env` |
| Start the database | `docker compose up -d` |
| Run migrations | `cd backend && npm run db:migrate` |
| Seed test data | `cd backend && npm run db:seed` |
| Reset the database (drop, migrate, seed) | `cd backend && npm run db:reset` |
| Start the API on port 8000 | `cd backend && npm run dev` |
| Run the API test collection | `cd backend && npm run test:api` |
| Check that it works | `curl http://localhost:8000/api/v1/health` |

Seeded test accounts (fake data only):

| Role | Phone | Password |
|---|---|---|
| rider | `+85512345678` (Davy) | `password123` |
| rider | `+85512999888` (Sokha) | `password123` |
| admin | `+85512000001` | `admin123` |
