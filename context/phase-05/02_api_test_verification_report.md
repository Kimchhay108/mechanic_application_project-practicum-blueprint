# Phase 5.2 — API Test Verification Report

**Objective:** Prove that every Must-Have endpoint works against a real database before any frontend work starts.

**Status:** Submitted · **Last updated:** 2026-12-09

## Done When

- [x] Every Phase 3.4 endpoint appears in the matrix
- [x] Every Must-Have endpoint shows PASS and has at least one passing error-case test
- [x] The test run report is saved and linked
- [x] The test collection in `api-specs/` is committed and up to date

## 1. Test Run

| Item | Value |
|---|---|
| API testing tool | Node.js automated runner (`backend/src/tests/api.test.ts`) + Postman Collection (`api-specs/motocare_api_collection.json`) |
| How you ran the whole collection | `cd backend && npm run db:reset && npm run test:api` |
| Commit tested | Phase 5 implementation (`backend/`) |
| Date | 2026-12-09 |
| Report or screenshot | [`context/assets/evidence/phase-05-api-tests.txt`](../assets/evidence/phase-05-api-tests.txt) |

## 2. API Verification Matrix

| ID | Method | Route | Priority | Status | Request in `api-specs/` | Sample response (shortened) |
|---|---|---|---|---|---|---|
| EP-01 | GET | /api/v1/health | Must | PASS | `EP-01 Health Check` | `{"status":"ok","timestamp":"..."}` |
| EP-02 | POST | /api/v1/vehicles | Must | PASS | `EP-02 Create Vehicle Profile` | `{"data":{"id":"...","bound_reminders_count":3}}` |
| EP-03 | GET | /api/v1/vehicles | Must | PASS | `EP-03 List User Vehicles` | `{"data":[{"id":"...","health_summary":{"status":"overdue"}}]}` |
| EP-04 | PATCH | /api/v1/vehicles/:vehicleId/odometer | Must | PASS | `EP-04 Update Odometer` | `{"data":{"current_odometer":2300,"updated_reminders":[...]}}` |
| EP-05 | GET | /api/v1/vehicles/:vehicleId/reminders | Must | PASS | `EP-05 Get Vehicle Reminders` | `{"data":[{"component":{"name_km":"ប្រេងម៉ាស៊ីន"},"status":"..."}]}` |
| EP-06 | POST | /api/v1/vehicles/:vehicleId/services | Must | PASS | `EP-06 Log Service Entry` | `{"data":{"service_log_id":"...","reset_reminders":[...]}}` |
| EP-07 | GET | /api/v1/vehicles/:vehicleId/services | Must | PASS | `EP-07 List Service Logs` | `{"data":[{"id":"...","total_cost_cents":500}]}` |
| EP-08 | POST | /api/v1/garages | Must | PASS | `EP-08 Pin Garage` | `{"data":{"id":"...","geofence":{"radius_meters":50}}}` |
| EP-09 | GET | /api/v1/garages | Must | PASS | `EP-09 List Garages` | `{"data":[{"id":"...","name":"...","geofence":{...}}]}` |
| EP-10 | POST | /api/v1/auth/register | Must | PASS | `EP-10 Register` | `{"data":{"token":"...","user":{"role":"rider"}}}` |
| EP-11 | POST | /api/v1/auth/login | Must | PASS | `EP-11 Login` | `{"data":{"token":"...","user":{"phone":"+85512345678"}}}` |

## 3. Negative Cases

| ID | Error case | Expected status | Status |
|---|---|---|---|
| NEG-01 | Missing Bearer token on `GET /api/v1/vehicles` | 401 | PASS |
| NEG-02 | Decreasing odometer (`100` < `2300`) on `PATCH /api/v1/vehicles/:id/odometer` | 400 | PASS |
| NEG-03 | Accessing another user's vehicle (`Sokha` reading `Davy`'s vehicle) | 403 | PASS |
| NEG-04 | Duplicate phone registration on `POST /api/v1/auth/register` | 409 | PASS |
