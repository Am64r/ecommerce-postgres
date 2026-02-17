# SQL Schema — Olist E-Commerce Dataset

## ER Diagram

```
product_categories ←── products ──→ order_items ←── orders ──→ customers
                                        │              │
                                        ↓              ├──→ order_payments
                                     sellers           └──→ order_reviews

geolocation (standalone reference table)
```

## Tables

| Table               | PK                              | FKs                          |
|---------------------|---------------------------------|------------------------------|
| product_categories  | category_name (natural key)     | —                            |
| geolocation         | id (SERIAL)                     | —                            |
| customers           | customer_id (VARCHAR 32)        | —                            |
| sellers             | seller_id (VARCHAR 32)          | —                            |
| products            | product_id (VARCHAR 32)         | → product_categories         |
| orders              | order_id (VARCHAR 32)           | → customers                  |
| order_items         | (order_id, order_item_id)       | → orders, products, sellers  |
| order_payments      | (order_id, payment_sequential)  | → orders                     |
| order_reviews       | review_id (VARCHAR 32)          | → orders                     |

## Key Design Decisions

### Original hex IDs as PKs (VARCHAR 32)
The dataset uses 32-char hex strings. We keep them as-is rather than generating
SERIAL or UUID PKs, since the CSV foreign keys already reference these values.

### customer_id vs customer_unique_id
- `customer_id` is unique per row (one per order placement) — used as PK.
- `customer_unique_id` groups the same person across orders — indexed for analytics.

### Composite PKs for order_items and order_payments
- `order_items`: `(order_id, order_item_id)` — item_id is sequential within each order.
- `order_payments`: `(order_id, payment_sequential)` — supports split payments.

### geolocation: SERIAL PK
Multiple lat/lng survey points per zip code. No natural unique key exists,
so we use an auto-incrementing surrogate.

### ON DELETE behaviors
- **CASCADE**: orders → customers, order_items/payments/reviews → orders.
  Deleting a parent removes its children.
- **RESTRICT**: order_items → products/sellers. Can't delete a product or
  seller that has order history.
- **SET NULL**: products → product_categories. Deleting a category nulls
  out the product's category rather than blocking the delete.

### product_categories: natural key
Only ~73 unique categories. Using the name as PK avoids an unnecessary
join when querying products by category.

## Running

```bash
# Start Postgres
docker compose up -d

# Apply schema (from api/)
cd api && npm run schema

# Verify
docker exec -it $(docker ps -q -f ancestor=postgres:16-alpine) psql -U postgres -d ecommerce -c '\dt'
```
