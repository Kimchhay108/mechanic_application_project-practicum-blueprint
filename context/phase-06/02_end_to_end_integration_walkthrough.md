# Phase 6.2 — End-to-End Integration Walkthrough

**Objective:** Connect every designed screen to the live backend, then prove it with an alpha demo of a complete user journey.

**Status:** Submitted · **Last updated:** 2026-12-09

## Done When

- [x] Every Must-Have screen has Status "Done" in the integration checklist
- [x] Each screen only uses endpoints that passed in Phase 5.2
- [x] The alpha demo script runs from start to finish against the running backend
- [x] Static analysis (`flutter analyze`) and widget tests (`flutter test`) pass

## 1. Integration Checklist

| Screen ID | Figma frame | Client component (file) | Endpoint(s) | Loading / empty / error handled | Matches Figma | Status |
|---|---|---|---|---|---|---|
| SCR-01 | `SCR-01 / Login` | `mobile/lib/screens/login_screen.dart` | EP-10, EP-11 | Yes | Yes | Done |
| SCR-02 | `SCR-02 / Home` | `mobile/lib/screens/home_screen.dart` | EP-03, EP-04, EP-05 | Yes | Yes | Done |
| SCR-03 | `SCR-03 / Add Vehicle` | `mobile/lib/screens/add_vehicle_screen.dart` | EP-02 | Yes | Yes | Done |
| SCR-04 | `SCR-04 / Log Service` | `mobile/lib/screens/log_service_sheet.dart` | EP-06 | Yes | Yes | Done |
| SCR-05 | `SCR-05 / Garages` | `mobile/lib/screens/garages_screen.dart` | EP-09 | Yes | Yes | Done |
| SCR-06 | `SCR-06 / Pin Mechanic` | `mobile/lib/screens/pin_mechanic_screen.dart` | EP-08 | Yes | Yes | Done |
| SCR-07 | `SCR-07 / Service History` | `mobile/lib/screens/history_screen.dart` | EP-07 | Yes | Yes | Done |

## 2. Working Alpha Demo Script

Journey demonstrated: **UJ-02 — Rapid 1-Tap Service Logging & Reminder Status Reset**

Before the demo:

- [x] The database is reset and seeded (`cd backend && npm run db:reset`)
- [x] The API is running, and the health check returns `"ok"` (`cd backend && npm run dev`)
- [x] The device or emulator is connected to the same network as the API

| Step | Do | Expected on screen | Backend evidence |
|---|---|---|---|
| 1 | Open app (`SCR-01`), sign in as Davy (`+85512345678` / `password123`) | Navigates to `SCR-02 / Home` showing `Honda Scoopy · 1JJ-8888` | `200 OK` on `POST /api/v1/auth/login` |
| 2 | View `Maintenance` list on `SCR-02 / Home` | `ប្រេងម៉ាស៊ីន (Engine Oil)` shows Red `Overdue` card | `200 OK` on `GET /api/v1/vehicles` and `/reminders` |
| 3 | Tap `✓ ដូររួចរាល់ · Mark Done` to open `SCR-04 / Log Service` | Sheet opens pre-selected with `ប្រេងម៉ាស៊ីន (Oil)` and `$5.00` | — |
| 4 | Tap `Save Record →` | Sheet closes, snackbar confirms save, Engine Oil turns Green `On track` | `201 Created` on `POST /api/v1/vehicles/:id/services`, `service_logs` row inserted |
| 5 | Switch to `History` tab (`SCR-07`) and `Garages` tab (`SCR-05`) | New service log appears at top of timeline; pinned garages list loads | `200 OK` on `GET /services` and `GET /api/v1/garages` |

Alpha demo recording (2–4 minutes, viewable by your advisor): *Ready to record locally with `cd backend && npm run dev` and `cd mobile && flutter run`*
