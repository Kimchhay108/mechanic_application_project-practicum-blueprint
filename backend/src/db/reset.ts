import { pool } from "./pool";
import { runMigrations } from "./migrate";
import { runSeed } from "./seed";

async function resetDatabase(): Promise<void> {
  await pool.query(`
    DROP TABLE IF EXISTS
      odometer_histories,
      service_log_items,
      service_logs,
      geofences,
      garages,
      reminder_rules,
      vehicles,
      model_component_configs,
      components,
      vehicle_models,
      users
    CASCADE;
  `);
  await runMigrations();
  await runSeed();
}

resetDatabase()
  .then(() => {
    console.log("Database reset (drop, migrate, seed) completed.");
    return pool.end();
  })
  .catch((err) => {
    console.error("Reset failed:", err);
    process.exit(1);
  });
