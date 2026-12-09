import bcrypt from "bcryptjs";
import { pool } from "./pool";

export async function runSeed(): Promise<void> {
  const client = await pool.connect();
  try {
    await client.query("BEGIN");

    // 1. Users (Davy, Sokha, Admin)
    const riderPass = await bcrypt.hash("password123", 10);
    const adminPass = await bcrypt.hash("admin123", 10);

    const davyId = "a1b2c3d4-e5f6-4a8b-9c0d-1e2f3a4b5c6d";
    const sokhaId = "b2c3d4e5-f6a7-4b8c-9d0e-2f3a4b5c6d7e";
    const adminId = "c3d4e5f6-a7b8-4c9d-8e0f-3a4b5c6d7e8f";

    await client.query(
      `INSERT INTO users (id, phone, password_hash, role, full_name, language_preference)
       VALUES
         ($1, '+85512345678', $4, 'rider', 'Davy', 'km'),
         ($2, '+85512999888', $4, 'rider', 'Sokha', 'km'),
         ($3, '+85512000001', $5, 'admin', 'MotoCare Admin', 'en')
       ON CONFLICT (phone) DO NOTHING`,
      [davyId, sokhaId, adminId, riderPass, adminPass]
    );

    // 2. Vehicle Models (Specific + Generic Fallbacks per vehicle_type)
    const scoopyId = "9b1deb4d-3b7d-4bad-9bdd-2b0d7b3dcb6d";
    const dreamId = "109156be-c4fb-41ea-b1b4-efe1671c5836";
    const priusId = "2c5ea4c0-4067-4e9b-9b8e-3c3d5e6f7a8b";
    const genScooterId = "3d6fb5d1-5178-4f0c-8c9f-4d4e6f7a8b9c";
    const genMotoId = "4e70c6e2-6289-401d-9d0a-5e5f7a8b9c0d";
    const genCarId = "5f81d7f3-7390-412e-ae1b-6f6a8b9c0d1e";

    await client.query(
      `INSERT INTO vehicle_models (id, vehicle_type, make, model)
       VALUES
         ($1, 'scooter', 'Honda', 'Scoopy'),
         ($2, 'motorcycle', 'Honda', 'Dream 125'),
         ($3, 'car', 'Toyota', 'Prius'),
         ($4, 'scooter', 'Generic', 'Standard Scooter'),
         ($5, 'motorcycle', 'Generic', 'Standard Motorcycle'),
         ($6, 'car', 'Generic', 'Standard Car')
       ON CONFLICT (vehicle_type, make, model) DO NOTHING`,
      [scoopyId, dreamId, priusId, genScooterId, genMotoId, genCarId]
    );

    // 3. Components with Authentic Khmer Mechanic Slang
    const oilId = "11111111-1111-4111-8111-111111111111";
    const beltId = "22222222-2222-4222-8222-222222222222";
    const plugId = "33333333-3333-4333-8333-333333333333";
    const brakeId = "44444444-4444-4444-8444-444444444444";
    const chainId = "55555555-5555-4555-8555-555555555555";
    const coolantId = "66666666-6666-4666-8666-666666666666";

    await client.query(
      `INSERT INTO components (id, code, name_en, name_km, category)
       VALUES
         ($1, 'ENGINE_OIL', 'Engine Oil', 'ប្រេងម៉ាស៊ីន', 'lubricant'),
         ($2, 'DRIVE_BELT', 'Drive Belt', 'ខ្សែពាន', 'transmission'),
         ($3, 'SPARK_PLUG', 'Spark Plug', 'ប៊ូស៊ី', 'ignition'),
         ($4, 'BRAKE_PADS', 'Brake Pads', 'ស្បែកហ្វ្រាំង', 'braking'),
         ($5, 'DRIVE_CHAIN', 'Drive Chain', 'ច្រវាក់', 'transmission'),
         ($6, 'COOLANT', 'Radiator Coolant', 'ទឹកស្អំ', 'cooling')
       ON CONFLICT (code) DO NOTHING`,
      [oilId, beltId, plugId, brakeId, chainId, coolantId]
    );

    // 4. Model Component Configs (Dynamic, Zero Hardcoding)
    const configs: Array<[string, string, number, number]> = [
      // Honda Scoopy & Generic Scooter
      [scoopyId, oilId, 1500, 90],
      [scoopyId, beltId, 12000, 365],
      [scoopyId, plugId, 8000, 365],
      [scoopyId, brakeId, 10000, 365],
      [genScooterId, oilId, 1500, 90],
      [genScooterId, beltId, 12000, 365],
      [genScooterId, plugId, 8000, 365],
      // Honda Dream 125 & Generic Motorcycle
      [dreamId, oilId, 1500, 90],
      [dreamId, chainId, 2000, 90],
      [dreamId, plugId, 8000, 365],
      [dreamId, brakeId, 10000, 365],
      [genMotoId, oilId, 1500, 90],
      [genMotoId, chainId, 2000, 90],
      [genMotoId, plugId, 8000, 365],
      // Toyota Prius & Generic Car
      [priusId, oilId, 5000, 180],
      [priusId, coolantId, 50000, 730],
      [priusId, brakeId, 30000, 730],
      [genCarId, oilId, 5000, 180],
      [genCarId, coolantId, 40000, 730],
      [genCarId, brakeId, 30000, 730],
    ];

    for (const [mId, cId, km, days] of configs) {
      await client.query(
        `INSERT INTO model_component_configs (vehicle_model_id, component_id, default_interval_km, default_interval_days)
         VALUES ($1, $2, $3, $4)
         ON CONFLICT (vehicle_model_id, component_id) DO NOTHING`,
        [mId, cId, km, days]
      );
    }

    // 5. Seed Garages & Geofences
    const rithGarageId = "c3d4e5f6-7a8b-4c0d-8e2f-3a4b5c6d7e8f";
    const sokhaGarageId = "d4e5f6a7-8b9c-4d1e-8f3a-4b5c6d7e8f9a";
    const daraGarageId = "e5f6a7b8-9c0d-4e2f-8a4b-5c6d7e8f9a0b";

    await client.query(
      `INSERT INTO garages (id, user_id, name, phone, address, latitude, longitude, is_verified)
       VALUES
         ($1, $4, 'ជាង រិទ្ធ ជួសជុលម៉ូតូ (Mechanic Rith)', '+85512888999', 'Russian Federation Blvd, near RUPP Gate 1, Phnom Penh', 11.5682710, 104.8907320, false),
         ($2, NULL, 'Sokha Auto Service', '+85512777666', 'Street 271, Tuol Kork, Phnom Penh', 11.5621000, 104.8985000, true),
         ($3, NULL, 'Dara Moto Fix', '+85512555444', 'Monivong Blvd, Chamkar Mon, Phnom Penh', 11.5449000, 104.9212000, true)
       ON CONFLICT (id) DO NOTHING`,
      [rithGarageId, sokhaGarageId, daraGarageId, davyId]
    );

    await client.query(
      `INSERT INTO geofences (id, user_id, garage_id, latitude, longitude, radius_meters, dwell_threshold_seconds, is_active)
       VALUES
         ('f1111111-1111-4111-8111-111111111111', $4, $1, 11.5682710, 104.8907320, 50, 900, true),
         ('f2222222-2222-4222-8222-222222222222', NULL, $2, 11.5621000, 104.8985000, 50, 900, true),
         ('f3333333-3333-4333-8333-333333333333', NULL, $3, 11.5449000, 104.9212000, 50, 900, true)
       ON CONFLICT (id) DO NOTHING`,
      [rithGarageId, sokhaGarageId, daraGarageId, davyId]
    );

    // 6. Seed Davy's Honda Scoopy (1JJ-8888, 12,450 km)
    const davyScoopyId = "e4a77b80-1a22-4cf4-90a6-5c58c148f980";
    await client.query(
      `INSERT INTO vehicles (id, user_id, vehicle_model_id, vehicle_type, license_plate, current_odometer, odometer_unit)
       VALUES ($1, $2, $3, 'scooter', '1JJ-8888', 12450, 'km')
       ON CONFLICT (id) DO NOTHING`,
      [davyScoopyId, davyId, scoopyId]
    );

    // 7. Seed Reminder Rules for Davy's Scoopy (matching SCR-02 Home: Engine Oil Overdue, Spark Plug Due Soon, Drive Belt On track)
    await client.query(
      `INSERT INTO reminder_rules (vehicle_id, component_id, interval_km, interval_days, last_serviced_odometer, last_serviced_date, next_due_odometer, next_due_date, status)
       VALUES
         ($1, $2, 1500, 90, 10800, CURRENT_DATE - INTERVAL '95 days', 12300, CURRENT_DATE - INTERVAL '5 days', 'overdue'),
         ($1, $3, 8000, 365, 5000, CURRENT_DATE - INTERVAL '360 days', 13000, CURRENT_DATE + INTERVAL '5 days', 'due_soon'),
         ($1, $4, 12000, 365, 8650, CURRENT_DATE - INTERVAL '120 days', 20650, CURRENT_DATE + INTERVAL '245 days', 'upcoming')
       ON CONFLICT (vehicle_id, component_id) DO NOTHING`,
      [davyScoopyId, oilId, plugId, beltId]
    );

    // 8. Seed Initial Service Log
    const log1Id = "b7c8d9e0-1f2a-4b4c-8d6e-7f8a9b0c1d2e";
    await client.query(
      `INSERT INTO service_logs (id, vehicle_id, garage_id, service_date, odometer_km, total_cost_cents, currency, notes)
       VALUES ($1, $2, $3, CURRENT_DATE - INTERVAL '95 days', 10800, 500, 'USD', 'Motul 10W-40 4T Scooter Oil')
       ON CONFLICT (id) DO NOTHING`,
      [log1Id, davyScoopyId, rithGarageId]
    );

    await client.query(
      `INSERT INTO service_log_items (id, service_log_id, component_id, cost_cents, notes)
       VALUES ('c8d9e0f1-2a3b-4c5d-8e7f-9a0b1c2d3e4f', $1, $2, 500, '10W-40 4T')
       ON CONFLICT (id) DO NOTHING`,
      [log1Id, oilId]
    );

    await client.query("COMMIT");
  } catch (err) {
    await client.query("ROLLBACK");
    throw err;
  } finally {
    client.release();
  }
}

if (require.main === module) {
  runSeed()
    .then(() => {
      console.log("Database seed completed successfully.");
      return pool.end();
    })
    .catch((err) => {
      console.error("Seed failed:", err);
      process.exit(1);
    });
}
