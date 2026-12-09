import dotenv from "dotenv";
import { createApp } from "./app";

dotenv.config();

const PORT = Number(process.env.PORT || 8000);
const app = createApp();

app.listen(PORT, () => {
  console.log(`MotoCare Cambodia API listening on http://localhost:${PORT}/api/v1`);
});
