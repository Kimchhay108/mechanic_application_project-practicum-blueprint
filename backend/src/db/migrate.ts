import { pool } from "./pool";

export async function runMigrations(): Promise<void> {
  const sql = `
    CREATE EXTENSION IF NOT EXISTS "pgcrypto";

    CREATE TABLE IF NOT EXISTS users (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      phone VARCHAR(20) UNIQUE NOT NULL,
      password_hash VARCHAR(255) NOT NULL,
      role VARCHAR(20) NOT NULL DEFAULT 'rider' CHECK (role IN ('rider', 'admin')),
      full_name VARCHAR(100) NOT NULL,
      language_preference VARCHAR(10) NOT NULL DEFAULT 'km' CHECK (language_preference IN ('km', 'en')),
      created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
      updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
    );

    CREATE TABLE IF NOT EXISTS vehicle_models (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      vehicle_type VARCHAR(20) NOT NULL CHECK (vehicle_type IN ('scooter', 'motorcycle', 'car')),
      make VARCHAR(50) NOT NULL,
      model VARCHAR(50) NOT NULL,
      created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
      updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
      UNIQUE (vehicle_type, make, model)
    );

    CREATE TABLE IF NOT EXISTS components (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      code VARCHAR(50) UNIQUE NOT NULL,
      name_en VARCHAR(100) NOT NULL,
      name_km VARCHAR(100) NOT NULL,
      category VARCHAR(50) NOT NULL CHECK (category IN ('lubricant', 'transmission', 'ignition', 'braking', 'cooling')),
      created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
      updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
    );

    CREATE TABLE IF NOT EXISTS model_component_configs (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      vehicle_model_id UUID NOT NULL REFERENCES vehicle_models(id) ON DELETE CASCADE,
      component_id UUID NOT NULL REFERENCES components(id) ON DELETE CASCADE,
      default_interval_km INTEGER NOT NULL CHECK (default_interval_km > 0),
      default_interval_days INTEGER NOT NULL CHECK (default_interval_days > 0),
      wear_multiplier NUMERIC(3,2) NOT NULL DEFAULT 1.00 CHECK (wear_multiplier > 0),
      is_active BOOLEAN NOT NULL DEFAULT true,
      created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
      updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
      UNIQUE (vehicle_model_id, component_id)
    );

    CREATE TABLE IF NOT EXISTS vehicles (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      vehicle_model_id UUID REFERENCES vehicle_models(id) ON DELETE SET NULL,
      vehicle_type VARCHAR(20) NOT NULL CHECK (vehicle_type IN ('scooter', 'motorcycle', 'car')),
      license_plate VARCHAR(20),
      current_odometer INTEGER CHECK (current_odometer IS NULL OR current_odometer >= 0),
      odometer_unit VARCHAR(5) NOT NULL DEFAULT 'km' CHECK (odometer_unit IN ('km', 'mi')),
      created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
      updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
    );

    CREATE TABLE IF NOT EXISTS reminder_rules (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      vehicle_id UUID NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE,
      component_id UUID NOT NULL REFERENCES components(id) ON DELETE RESTRICT,
      interval_km INTEGER NOT NULL CHECK (interval_km > 0),
      interval_days INTEGER NOT NULL CHECK (interval_days > 0),
      last_serviced_odometer INTEGER CHECK (last_serviced_odometer IS NULL OR last_serviced_odometer >= 0),
      last_serviced_date DATE NOT NULL DEFAULT CURRENT_DATE,
      next_due_odometer INTEGER CHECK (next_due_odometer IS NULL OR last_serviced_odometer IS NULL OR next_due_odometer >= last_serviced_odometer),
      next_due_date DATE NOT NULL,
      status VARCHAR(20) NOT NULL DEFAULT 'upcoming' CHECK (status IN ('upcoming', 'due_soon', 'overdue', 'serviced')),
      is_active BOOLEAN NOT NULL DEFAULT true,
      created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
      updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
      UNIQUE (vehicle_id, component_id)
    );

    CREATE TABLE IF NOT EXISTS garages (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      user_id UUID REFERENCES users(id) ON DELETE SET NULL,
      name VARCHAR(150) NOT NULL,
      phone VARCHAR(20),
      address VARCHAR(255),
      latitude NUMERIC(10,7) NOT NULL CHECK (latitude BETWEEN -90 AND 90),
      longitude NUMERIC(10,7) NOT NULL CHECK (longitude BETWEEN -180 AND 180),
      is_verified BOOLEAN NOT NULL DEFAULT false,
      created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
      updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
    );

    CREATE TABLE IF NOT EXISTS geofences (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      garage_id UUID NOT NULL REFERENCES garages(id) ON DELETE CASCADE,
      latitude NUMERIC(10,7) NOT NULL CHECK (latitude BETWEEN -90 AND 90),
      longitude NUMERIC(10,7) NOT NULL CHECK (longitude BETWEEN -180 AND 180),
      radius_meters INTEGER NOT NULL DEFAULT 50 CHECK (radius_meters > 0),
      dwell_threshold_seconds INTEGER NOT NULL DEFAULT 900 CHECK (dwell_threshold_seconds >= 60),
      is_active BOOLEAN NOT NULL DEFAULT true,
      last_triggered_at TIMESTAMPTZ,
      created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
      updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
    );

    CREATE TABLE IF NOT EXISTS service_logs (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      vehicle_id UUID NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE,
      garage_id UUID REFERENCES garages(id) ON DELETE SET NULL,
      service_date DATE NOT NULL DEFAULT CURRENT_DATE,
      odometer_km INTEGER CHECK (odometer_km IS NULL OR odometer_km >= 0),
      total_cost_cents INTEGER NOT NULL DEFAULT 0 CHECK (total_cost_cents >= 0),
      currency VARCHAR(3) NOT NULL DEFAULT 'USD' CHECK (currency IN ('USD', 'KHR')),
      notes TEXT,
      invoice_photo_url VARCHAR(500),
      created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
      updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
    );

    CREATE TABLE IF NOT EXISTS service_log_items (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      service_log_id UUID NOT NULL REFERENCES service_logs(id) ON DELETE CASCADE,
      component_id UUID NOT NULL REFERENCES components(id) ON DELETE RESTRICT,
      cost_cents INTEGER NOT NULL DEFAULT 0 CHECK (cost_cents >= 0),
      notes TEXT,
      created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
      updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
    );

    CREATE TABLE IF NOT EXISTS odometer_histories (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      vehicle_id UUID NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE,
      odometer_km INTEGER NOT NULL CHECK (odometer_km >= 0),
      recorded_at TIMESTAMPTZ NOT NULL DEFAULT now(),
      source VARCHAR(20) NOT NULL CHECK (source IN ('manual', 'service_log', 'garage_dwell')),
      created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
      updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
    );

    CREATE INDEX IF NOT EXISTS idx_vehicles_user_id ON vehicles(user_id);
    CREATE INDEX IF NOT EXISTS idx_reminder_rules_vehicle_id ON reminder_rules(vehicle_id);
    CREATE INDEX IF NOT EXISTS idx_service_logs_vehicle_id ON service_logs(vehicle_id);
    CREATE INDEX IF NOT EXISTS idx_geofences_garage_id ON geofences(garage_id);
    CREATE INDEX IF NOT EXISTS idx_odometer_histories_vehicle_id ON odometer_histories(vehicle_id);
  `;

  await pool.query(sql);
}

if (require.main === module) {
  runMigrations()
    .then(() => {
      console.log("Migrations completed successfully (11 tables ready).");
      return pool.end();
    })
    .catch((err) => {
      console.error("Migration failed:", err);
      process.exit(1);
    });
}
