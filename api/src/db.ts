import { Pool } from "pg";
import { env } from "./config";

// Pool vs Client — why Pool?
//
// Client: Opens ONE connection to Postgres. If you run two queries at the same
//         time, the second waits for the first to finish. Fine for scripts, bad
//         for a web server handling concurrent requests.
//
// Pool:   Maintains a *pool* of connections (default 10). Each incoming request
//         borrows a connection, runs its query, and returns it. This gives you
//         concurrency without opening a new TCP connection per request (which is
//         expensive — ~50ms for the TCP + TLS handshake alone).
//
// Rule of thumb: Always use Pool in a web server. Use Client only in one-off
// scripts or migrations.

export const pool = new Pool({
  connectionString: env.DATABASE_URL,
});

// Log when a connection is first established — useful for debugging.
pool.on("connect", () => {
  console.log("[db] New client connected to pool");
});

pool.on("error", (err) => {
  console.error("[db] Unexpected pool error:", err.message);
});
