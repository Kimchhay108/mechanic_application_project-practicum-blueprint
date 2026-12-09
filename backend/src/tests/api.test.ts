import assert from "node:assert/strict";
import http from "node:http";
import { createApp } from "../app";
import { pool } from "../db/pool";
import { runMigrations } from "../db/migrate";
import { runSeed } from "../db/seed";

interface TestResult {
  id: string;
  name: string;
  status: "PASS" | "FAIL";
  detail: string;
}

async function request(
  baseUrl: string,
  method: string,
  path: string,
  body?: unknown,
  token?: string
): Promise<{ status: number; json: any }> {
  const headers: Record<string, string> = {};
  if (body !== undefined) headers["Content-Type"] = "application/json";
  if (token) headers["Authorization"] = `Bearer ${token}`;

  const res = await fetch(`${baseUrl}${path}`, {
    method,
    headers,
    body: body !== undefined ? JSON.stringify(body) : undefined,
  });
  const json = await res.json();
  return { status: res.status, json };
}

async function runTests() {
  await runMigrations();
  await runSeed();

  const app = createApp();
  const server = http.createServer(app);
  await new Promise<void>((resolve) => server.listen(0, "127.0.0.1", resolve));
  const addr = server.address() as { port: number };
  const baseUrl = `http://127.0.0.1:${addr.port}`;

  const results: TestResult[] = [];
  const record = async (id: string, name: string, fn: () => Promise<string>) => {
    try {
      const detail = await fn();
      results.push({ id, name, status: "PASS", detail });
      console.log(`PASS [${id}] ${name}: ${detail}`);
    } catch (err: any) {
      results.push({ id, name, status: "FAIL", detail: err.message });
      console.error(`FAIL [${id}] ${name}: ${err.message}`);
    }
  };

  let token = "";
  let createdVehicleId = "";
  let createdGarageId = "";

  await record("EP-01", "GET /api/v1/health", async () => {
    const r = await request(baseUrl, "GET", "/api/v1/health");
    assert.equal(r.status, 200);
    assert.equal(r.json.status, "ok");
    assert.ok(typeof r.json.timestamp === "string");
    return `200 ok`;
  });

  await record("EP-10", "POST /api/v1/auth/register", async () => {
    const phone = `+85599${Math.floor(100000 + Math.random() * 900000)}`;
    const r = await request(baseUrl, "POST", "/api/v1/auth/register", {
      phone,
      password: "password123",
      full_name: "Test Rider",
      language_preference: "km",
    });
    assert.equal(r.status, 201);
    assert.ok(typeof r.json.data.token === "string");
    assert.equal(r.json.data.user.role, "rider");
    return `201 registered ${phone}`;
  });

  await record("EP-11", "POST /api/v1/auth/login", async () => {
    const r = await request(baseUrl, "POST", "/api/v1/auth/login", {
      phone: "+85512345678",
      password: "password123",
    });
    assert.equal(r.status, 200);
    assert.ok(typeof r.json.data.token === "string");
    token = r.json.data.token;
    return `200 logged in as Davy`;
  });

  await record("EP-02", "POST /api/v1/vehicles (vehicle_type fallback, no year)", async () => {
    const r = await request(
      baseUrl,
      "POST",
      "/api/v1/vehicles",
      {
        vehicle_type: "scooter",
        vehicle_model_id: null,
        license_plate: "1AA-9999",
        current_odometer: 1000,
        odometer_unit: "km",
      },
      token
    );
    assert.equal(r.status, 201);
    assert.ok(r.json.data.bound_reminders_count >= 1);
    createdVehicleId = r.json.data.id;
    return `201 created vehicle ${createdVehicleId} with ${r.json.data.bound_reminders_count} rules`;
  });

  await record("EP-03", "GET /api/v1/vehicles", async () => {
    const r = await request(baseUrl, "GET", "/api/v1/vehicles", undefined, token);
    assert.equal(r.status, 200);
    assert.ok(Array.isArray(r.json.data));
    assert.ok(r.json.data.length >= 2);
    assert.ok(r.json.data[0].health_summary.status);
    return `200 returned ${r.json.data.length} vehicles`;
  });

  await record("EP-04", "PATCH /api/v1/vehicles/:id/odometer", async () => {
    const r = await request(
      baseUrl,
      "PATCH",
      `/api/v1/vehicles/${createdVehicleId}/odometer`,
      { odometer_km: 2300, source: "manual" },
      token
    );
    assert.equal(r.status, 200);
    assert.equal(r.json.data.current_odometer, 2300);
    return `200 updated odometer to 2300 km`;
  });

  await record("EP-05", "GET /api/v1/vehicles/:id/reminders", async () => {
    const r = await request(
      baseUrl,
      "GET",
      `/api/v1/vehicles/${createdVehicleId}/reminders`,
      undefined,
      token
    );
    assert.equal(r.status, 200);
    assert.ok(Array.isArray(r.json.data));
    assert.ok(r.json.data[0].component.name_km);
    return `200 returned ${r.json.data.length} reminders`;
  });

  await record("EP-08", "POST /api/v1/garages", async () => {
    const r = await request(
      baseUrl,
      "POST",
      "/api/v1/garages",
      {
        name: "ជាង សុខា (Test Shop)",
        phone: "+85512333444",
        address: "Street 2004, Phnom Penh",
        latitude: 11.555,
        longitude: 104.88,
      },
      token
    );
    assert.equal(r.status, 201);
    assert.equal(r.json.data.geofence.radius_meters, 50);
    createdGarageId = r.json.data.id;
    return `201 pinned garage + geofence`;
  });

  await record("EP-09", "GET /api/v1/garages", async () => {
    const r = await request(
      baseUrl,
      "GET",
      "/api/v1/garages?lat=11.568&lng=104.890&radius_m=10000",
      undefined,
      token
    );
    assert.equal(r.status, 200);
    assert.ok(Array.isArray(r.json.data));
    assert.ok(r.json.data.length >= 1);
    return `200 returned ${r.json.data.length} garages`;
  });

  await record("EP-06", "POST /api/v1/vehicles/:id/services", async () => {
    const r = await request(
      baseUrl,
      "POST",
      `/api/v1/vehicles/${createdVehicleId}/services`,
      {
        garage_id: createdGarageId,
        odometer_km: 2350,
        total_cost_cents: 500,
        currency: "USD",
        notes: "Motul 10W-40",
        items: [{ component_code: "ENGINE_OIL", cost_cents: 500, notes: "4T" }],
      },
      token
    );
    assert.equal(r.status, 201);
    assert.equal(r.json.data.reset_reminders[0].new_status, "upcoming");
    return `201 logged service & reset ENGINE_OIL to upcoming`;
  });

  await record("EP-07", "GET /api/v1/vehicles/:id/services", async () => {
    const r = await request(
      baseUrl,
      "GET",
      `/api/v1/vehicles/${createdVehicleId}/services`,
      undefined,
      token
    );
    assert.equal(r.status, 200);
    assert.ok(Array.isArray(r.json.data));
    assert.equal(r.json.data[0].total_cost_cents, 500);
    return `200 returned ${r.json.data.length} service logs`;
  });

  // Negative cases
  await record("NEG-01", "401 Unauthorized on protected route", async () => {
    const r = await request(baseUrl, "GET", "/api/v1/vehicles");
    assert.equal(r.status, 401);
    assert.equal(r.json.error.code, "UNAUTHORIZED");
    return `401 UNAUTHORIZED`;
  });

  await record("NEG-02", "400 Validation Error on decreasing odometer", async () => {
    const r = await request(
      baseUrl,
      "PATCH",
      `/api/v1/vehicles/${createdVehicleId}/odometer`,
      { odometer_km: 100 },
      token
    );
    assert.equal(r.status, 400);
    assert.equal(r.json.error.code, "VALIDATION_ERROR");
    return `400 VALIDATION_ERROR`;
  });

  await record("NEG-03", "403 Forbidden when accessing Sokha's vs Davy's vehicle", async () => {
    const sokhaLogin = await request(baseUrl, "POST", "/api/v1/auth/login", {
      phone: "+85512999888",
      password: "password123",
    });
    const r = await request(
      baseUrl,
      "GET",
      `/api/v1/vehicles/${createdVehicleId}/reminders`,
      undefined,
      sokhaLogin.json.data.token
    );
    assert.equal(r.status, 403);
    assert.equal(r.json.error.code, "FORBIDDEN");
    return `403 FORBIDDEN`;
  });

  await record("NEG-04", "409 Conflict on duplicate phone registration", async () => {
    const r = await request(baseUrl, "POST", "/api/v1/auth/register", {
      phone: "+85512345678",
      password: "password123",
      full_name: "Duplicate",
    });
    assert.equal(r.status, 409);
    assert.equal(r.json.error.code, "CONFLICT");
    return `409 CONFLICT`;
  });

  server.close();
  await pool.end();

  const failed = results.filter((r) => r.status === "FAIL");
  console.log(`\nSummary: ${results.length - failed.length}/${results.length} passed.`);
  if (failed.length > 0) process.exit(1);
}

runTests().catch((err) => {
  console.error(err);
  process.exit(1);
});
