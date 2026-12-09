# Phase 6.1 — Client Architecture & State

**Objective:** Plan how your client app is organised, where its data lives, and how it talks to the backend, before you connect the screens.

**Status:** Submitted · **Last updated:** 2026-12-09

## Done When

- [x] The folder tree matches the code in your client folder, and the component hierarchy is documented
- [x] The state management choice has a reason
- [x] The token is kept in secure storage
- [x] All six service layer responsibilities are done and located in code

## 1. Client Folder Architecture

```text
mobile/lib/
├── main.dart
├── core/
│   ├── config.dart
│   └── theme.dart
├── models/
│   └── models.dart
├── providers/
│   └── app_providers.dart
├── screens/
│   ├── add_vehicle_screen.dart
│   ├── garages_screen.dart
│   ├── history_screen.dart
│   ├── home_screen.dart
│   ├── login_screen.dart
│   └── pin_mechanic_screen.dart
└── services/
    ├── api_client.dart
    └── motocare_service.dart
```

## 2. Component Hierarchy

| Screen (SCR-xx) | Main components | Shared components used |
|---|---|---|
| SCR-01 Login | `LoginScreen`, phone/password inputs, register toggle | `MotoCareColors`, `authProvider` |
| SCR-02 Home | `HomeScreen`, vehicle dropdown, navy Odometer Hero Card, `_ReminderCard` list | `MainShell` bottom nav, `LogServiceSheet` |
| SCR-03 Add Vehicle | `AddVehicleScreen`, `_TypeCard` selector, optional model dropdown, `km`/`mi` toggle | `_StepHeader`, `vehicleModelsProvider` |
| SCR-04 Log Service | `LogServiceSheet`, Khmer slang `FilterChip`s, `USD`/`KHR` toggle, garage dropdown | `motoCareServiceProvider` |
| SCR-05 Garages | `GaragesScreen`, At-Garage 15-min banner, search bar, garage cards | `MainShell`, `garagesProvider` |
| SCR-06 Pin Mechanic | `PinMechanicScreen`, mechanic form, 50m geofence preview | `motoCareServiceProvider` |
| SCR-07 Service History | `HistoryScreen`, Lifetime Care Hero Card, timeline log cards | `MainShell`, `serviceLogsProvider` |

## 3. State Management Strategy

| Decision | Your choice | Why |
|---|---|---|
| State management library | **Riverpod (`flutter_riverpod`)** | Compile-safe providers, automatic disposal, and easy invalidation of vehicle/reminder/log lists after mutations. |
| How server data is fetched and cached | `FutureProvider` & `FutureProvider.family` backed by `MotoCareService`, refreshed via `ref.invalidate(...)` on writes and pull-to-refresh | Keeps UI reactive with built-in loading, error, and data states without boilerplate. |
| Where the login token is stored | **`flutter_secure_storage`** (`ApiClient._tokenKey`) | Uses Android Keystore / iOS Keychain instead of plain unencrypted storage. |

## 4. API Service Layer

| # | Responsibility | File / function | Done (Yes/No) |
|---|---|---|---|
| 1 | Reads the base URL from environment config (never hard-coded in screens) | `mobile/lib/core/config.dart` (`AppConfig.apiBaseUrl`) | Yes |
| 2 | Attaches `Authorization: Bearer <token>` to protected requests | `mobile/lib/services/api_client.dart` (`ApiClient.request`) | Yes |
| 3 | Applies a request timeout | `mobile/lib/services/api_client.dart` (`.timeout(AppConfig.requestTimeout)`) | Yes |
| 4 | Converts the `{"error": {...}}` response into one error type that screens can use | `mobile/lib/models/models.dart` (`ApiException`) + `ApiClient.request` | Yes |
| 5 | On a 401 from any request except login, logs the user out and returns to the login screen | `ApiClient.onUnauthorized` wired in `AuthNotifier` (`app_providers.dart`) | Yes |
| 6 | Contains no secrets (anything shipped in the client can be extracted) | Verified: no API keys or secrets in `mobile/lib/` | Yes |

## 5. Error Handling UX

| Situation | What the user sees |
|---|---|
| No internet / timeout | Clear inline message (`Connection timed out` / `No internet connection`) with a Retry button |
| 400 validation error | Readable error message displayed inside the form or snackbar |
| 401 not logged in | Token cleared automatically and user returned to `SCR-01 / Login` |
| 403 / 404 | Readable error message from `ApiException.message` |
| 500 server error | Friendly generic error banner with Retry action |
