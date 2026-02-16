import express from "express";
import { env } from "./config";
import { pool } from "./db";

const app = express();
app.use(express.json());

// GET /health — verifies the API can reach Postgres.
// This is the first endpoint you should build in any project. Load balancers,
// Docker healthchecks, and monitoring tools all poll this to know if your
// service is alive.
app.get("/health", async (_req, res) => {
  try {
    const result = await pool.query("SELECT NOW()");
    res.json({
      status: "ok",
      timestamp: result.rows[0].now,
    });
  } catch (err) {
    const message =
      err instanceof Error
        ? err.message || "Connection refused — is Postgres running?"
        : "Unknown error";
    // 503 = Service Unavailable. Tells load balancers to route traffic elsewhere.
    res.status(503).json({
      status: "error",
      message,
    });
  }
});

app.listen(env.PORT, () => {
  console.log(`[api] Server running on http://localhost:${env.PORT}`);
});
