# Phase 4.1 — Figma Specifications

**Objective:** Design every screen before you build it: a small design system, your screens and a clickable prototype of your core journeys.

**Status:** Submitted · **Last updated:** 2026-12-09

| Item | Value |
|---|---|
| Figma view-only project URL | https://www.figma.com/design/xGT5ZNYAY8MUcpz3WXpHLs/Untitled?node-id=0-1&t=iEBP4PiOjhtb8j1Z-1 |
| Figma interactive prototype URL | https://www.figma.com/proto/xGT5ZNYAY8MUcpz3WXpHLs/Untitled?node-id=3-2&starting-point-node-id=3%3A2 |
| Target frame resolution | Mobile 390×844 |

Set both links to "Anyone with the link can view" and test them in a private browser window.

## Done When

- [x] Both Figma links open in a private browser window
- [x] The Figma file has a style guide, your screens and a clickable prototype
- [x] Every screen has an ID (SCR-01, SCR-02, …) and a Figma frame with the same name
- [x] Every journey step from Phase 2.2 has a screen
- [x] 6–10 key screens are exported as PNG into `context/assets/figma/` and display in this file on GitHub

## 1. Your Figma File

The Figma file (`390×844` mobile frames) organizes all 7 core screens (`SCR-01 / Login` through `SCR-07 / Service History`) and a dedicated `Style Guide` in a sleek automotive dark-mode aesthetic (inspired by Carvora: obsidian `#14151C` canvas, graphite `#1C1E28` cards, recessed `#0A0B0F` inputs, and electric cobalt `#2E44E6` primary actions), pairing bilingual Khmer mechanic slang with English labels and clickable prototype flows across onboarding, vehicle creation, 1-tap service logging, garage directory/pinning, and service history.

## 2. Design System Tokens

**Color palette (Automotive Dark Mode).** Text maintains a contrast ratio of at least 4.5:1 against its background.

| Token | Hex | Used for |
|---|---|---|
| Primary | `#2E44E6` | Primary CTA buttons, active accents, geofence pins, brand mark |
| Primary Soft | `#1C254D` / `#738AFF` | Tinted selected chips, secondary badges, accent highlights |
| Secondary | `#8E92A4` | Secondary labels, muted icons, inactive navigation items |
| Background | `#14151C` | Obsidian dark screen canvas |
| Surface | `#1C1E28` | Graphite card containers with `1px` `#2A2D3A` hairline border and `14px`–`16px` radius |
| Input / Well | `#0A0B0F` | Recessed dark form fields, stat icon wells, and map canvas |
| Success | `#102820` / `#34D399` | `On Track` (Green) reminder badge, bar `#10B981`, confirmation snackbar |
| Warning | `#2B2112` / `#FBBF24` | `Due Soon` (Amber) reminder badge, bar `#F59E0B`, odometer warning |
| Error | `#2C161B` / `#F87171` | `Overdue` (Red) reminder card accent, bar `#EF4444`, form validation errors |

**Fonts**

| Use | Font, size and weight |
|---|---|
| Headings | Inter / Kantumruy Pro `22–28 px` Bold (`#FFFFFF`) |
| Body text | Inter / Kantumruy Pro `14 px` Regular (`#FFFFFF`) |
| Small text | Inter / Kantumruy Pro `12 px` Medium (`#8E92A4`) |

**Component inventory**

| Component | Variants and states | Done (Yes/No) |
|---|---|---|
| Buttons | Primary (`#2E44E6`), Secondary (graphite outlined `#2A2D3A`), Quick-action (`Mark Done`), Disabled, Loading | Yes |
| Text inputs | Recessed `#0A0B0F` Phone input (`+855`), Odometer (`km`/`mi`), Cost (`USD`/`KHR`), Default, Focused, Error | Yes |
| Dropdowns | Optional Make/Model selector, Garage selector | Yes |
| Cards | 3-column Automotive Stat Hero card, R/Y/G Maintenance Status cards, Garage listing card, Lifetime Care & Service History cards | Yes |
| Bottom navigation | 3-tab dark bar (`Home`, `Garages`, `History`) with `#1C254D` active indicator and `#738AFF` icon | Yes |
| Loading, empty and error states | Empty vehicle state ("No vehicles yet"), At-Garage 15-min dwell banner, Odometer validation error | Yes |

## 3. Screen-by-Screen Catalog

| Screen ID | Screen name | Purpose | Figma frame | User journey | Endpoint |
|---|---|---|---|---|---|
| SCR-01 | Login | Phone number (`+855`) authentication & onboarding | `SCR-01 / Login` | UJ-01 | n/a |
| SCR-02 | Home (Vehicle Health) | Vehicle switcher, optional odometer card, R/Y/G status cards, 1-tap `Mark Done` | `SCR-02 / Home` | UJ-01, UJ-02, UJ-04 | EP-03, EP-04, EP-05 |
| SCR-03 | Add Vehicle | Select `vehicle_type` (`scooter`/`motorcycle`/`car`), optional model (no year), optional odometer (`km`/`mi`) | `SCR-03 / Add Vehicle` | UJ-01 | EP-02 |
| SCR-04 | Log Service | 1-tap quick log sheet with Khmer slang chips, USD/KHR cost, optional odometer, garage, photo | `SCR-04 / Log Service` | UJ-02, UJ-03 | EP-06 |
| SCR-05 | Garages | Nearby pre-seeded & pinned garages list + At-Garage 15-min dwell banner | `SCR-05 / Garages` | UJ-03, UJ-05 | EP-09 |
| SCR-06 | Pin Mechanic | Save roadside mechanic (`ឈ្មោះជាង`, phone, address, 50m geofence pin) | `SCR-06 / Pin Mechanic` | UJ-05 | EP-08 |
| SCR-07 | Service History | Chronological service log timeline, total expenditure, PDF passport export | `SCR-07 / Service History` | UJ-06 | EP-07 |

## 4. Offline Asset Archive

7 key screens exported as PNG from Figma into `context/assets/figma/`:

![SCR-01 Login](../assets/figma/SCR-01_login.png)
![SCR-02 Home](../assets/figma/SCR-02_home.png)
![SCR-03 Add Vehicle](../assets/figma/SCR-03_add_vehicle.png)
![SCR-04 Log Service](../assets/figma/SCR-04_log_service.png)
![SCR-05 Garages](../assets/figma/SCR-05_garages.png)
![SCR-06 Pin Mechanic](../assets/figma/SCR-06_pin_mechanic.png)
![SCR-07 Service History](../assets/figma/SCR-07_service_history.png)
