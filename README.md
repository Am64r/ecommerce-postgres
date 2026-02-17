# E-Commerce Postgres — Olist Dataset

Full-stack project built on the Olist Brazilian E-Commerce dataset (9 CSVs, ~100k orders). The goal is to learn Postgres deeply — schema design, raw SQL, indexing, query optimization — by building a real API and dashboard on top of real data.

## Tech Stack

- **Database**: Postgres 16 (Alpine image via Docker)
- **API**: Express + TypeScript, raw `pg` driver (no ORM)
- **Config**: Zod for env validation — crashes at startup if `DATABASE_URL` is missing, not when the first query runs

## Project Structure

```
├── api/                  # Express API
│   ├── src/
│   │   ├── config.ts     # Zod-validated env (DATABASE_URL, PORT)
│   │   ├── db.ts         # pg Pool for the server
│   │   ├── index.ts      # Express app + /health endpoint
│   │   └── scripts/
│   │       └── run-schema.ts  # One-off schema runner (pg Client, not Pool)
│   └── package.json
├── data/                 # Olist CSVs (9 files)
├── sql/
│   ├── 000_create_database.sql  # uuid-ossp extension
│   ├── 001_create_tables.sql    # 9 tables, normalized 3NF
│   └── README.md                # Schema docs + ER diagram
├── docker-compose.yml    # Postgres 16 Alpine + named volume
└── .env                  # DATABASE_URL, POSTGRES_USER/PASSWORD/DB
```

## Milestones

- [x] Milestone 1: Project Setup
- [x] Milestone 2: Schema Design + SQL Creation
- [ ] Milestone 3
- [ ] Milestone 4
- [ ] Milestone 5
- [ ] Milestone 6
- [ ] Milestone 7
- [ ] Milestone 8
- [ ] Milestone 9
- [ ] Milestone 10

---

## Milestone 1: Project Setup

Docker, Express API scaffolding, and database connectivity.

**Key concepts:**
- **Pool vs Client** — Pool maintains ~10 reusable connections for a web server handling concurrent requests. Client opens one connection, fine for scripts.
- **Named Docker volumes** (`pgdata`) survive `docker compose down`. Use `down -v` to truly delete data. Named volumes avoid the permission issues of bind mounts.
- **Health endpoint** (`GET /health`) — runs `SELECT NOW()` to verify Postgres is reachable. Returns 503 if not, so load balancers know to route elsewhere.
- **Zod env validation** — `process.env` values are always `string | undefined`. Zod validates at startup and gives you a typed object.

**Files:** `docker-compose.yml`, `.env`, `api/src/config.ts`, `api/src/db.ts`, `api/src/index.ts`

---

## Milestone 2: Schema Design + SQL Creation

Normalized 3NF schema for the Olist dataset. 9 tables, idempotent via `DROP IF EXISTS CASCADE`.

**ER relationships:**
```
product_categories ←── products ──→ order_items ←── orders ──→ customers
                                        │              │
                                        ↓              ├──→ order_payments
                                     sellers           └──→ order_reviews
```

**Key concepts:**
- **Foreign key** — a column whose values must exist in another table. Enforces referential integrity. Postgres does NOT auto-create an index on FK columns — you add those manually for performance.
- **Indexes (B-tree)** — essentially binary search (O(log n)) over your data. Without one, WHERE does a full sequential scan. The query planner decides whether to use an index — sometimes a seq scan is faster (e.g., matching 80% of rows).
- **Composite PK** — `order_items(order_id, order_item_id)` and `order_payments(order_id, payment_sequential)`. Used when no single column uniquely identifies a row.
- **Natural key** — `product_categories` uses `category_name` as PK directly. Only ~73 categories, no need for a surrogate ID.
- **ON DELETE behaviors:**
  - `CASCADE` — delete parent → delete children (orders → customers)
  - `RESTRICT` — block delete if children exist (order_items → products/sellers)
  - `SET NULL` — null out the FK column (products → categories)
- **VARCHAR(32) for hex IDs** — the dataset's existing 32-char hex strings. No point generating new IDs when CSVs already reference these.
- **customer_id vs customer_unique_id** — `customer_id` is unique per order placement (PK). `customer_unique_id` groups repeat buyers (indexed for analytics).
- **NUMERIC(10,2) for money** — never use FLOAT for currency (rounding errors).
- **Idempotency** — `DROP IF EXISTS CASCADE` before each `CREATE TABLE` means you can re-run the schema script any time.

**Files:** `sql/000_create_database.sql`, `sql/001_create_tables.sql`, `sql/README.md`, `api/src/scripts/run-schema.ts`
