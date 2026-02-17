-- normalized 3NF schema for brazilian e-commerce dataset
-- idempotent using DROP IF EXISTS CASCADE
-- tables ordered by dependency (parents before children)
-- customer → orders: 1:N — one customer, many orders                                                                                                                      │
-- order → order_items: 1:N — one order, many line items (each for a different product/seller)                                                                             │
-- order → order_payments: 1:N — one order can be split across payment methods (credit_card + voucher). payment_sequential column proves this.                             │
-- order → order_reviews: 1:N — data shows multiple reviews per order in some cases                                                                                        │
-- order_items → products: N:1 — many line items reference same product                                                                                                    │
-- order_items → sellers: N:1 — a seller fulfills many items                                                                                                               │
-- products → product_categories: N:1 — each product has one category 
DROP TABLE IF EXISTS product_categories CASCADE;

CREATE TABLE product_categories (
  category_name VARCHAR(100) PRIMARY KEY,
  category_name_english VARCHAR(100),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now (),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now ()
);

-- no natural primary key since rows can share a zip code, so we use SERIAL which is
-- an auto-incrementing integer
DROP TABLE IF EXISTS geolocation CASCADE;

CREATE TABLE geolocation (
  id SERIAL PRIMARY KEY,
  zip_code_prefix VARCHAR(10) NOT NULL,
  latitude NUMERIC(10, 6) NOT NULL,
  longitude NUMERIC(10, 6) NOT NULL,
  city VARCHAR(100) NOT NULL,
  state VARCHAR(2) NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now (),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now ()
);

-- we can index on zip code prefix for lookups, but its non unique
CREATE INDEX idx_geolocation_zip ON geolocation (zip_code_prefix);

DROP TABLE IF EXISTS customers CASCADE;

CREATE TABLE customers (
  customer_id VARCHAR(32) PRIMARY KEY,
  customer_unique_id VARCHAR(32) NOT NULL,
  zip_code_prefix VARCHAR(10) NOT NULL,
  city VARCHAR(100) NOT NULL,
  state VARCHAR(2) NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now (),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now ()
);

-- a unique id is an id given to repeat customers to identify them
CREATE INDEX idx_customers_unique_id ON customers (customer_unique_id);

-- sellers is pretty straightforward, primary key on id
DROP TABLE IF EXISTS sellers CASCADE;

CREATE TABLE sellers (
  seller_id VARCHAR(32) PRIMARY KEY,
  zip_code_prefix VARCHAR(10) NOT NULL,
  city VARCHAR(100) NOT NULL,
  state VARCHAR(2) NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now (),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now ()
);

DROP TABLE IF EXISTS products CASCADE;

CREATE TABLE products (
  product_id VARCHAR(32) PRIMARY KEY,
  category_name VARCHAR(100),
  name_length INTEGER,
  description_length INTEGER,
  photos_qty INTEGER,
  weight_g INTEGER,
  length_cm INTEGER,
  height_cm INTEGER,
  width_cm INTEGER,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now (),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now (),
  --the foreign key points to product_categories with on delete set null. 
  --if a category gets deleted, then the product survives but categoru becomes null
  --basically says that each products.category_name must already exist in product_categories.category_name
  CONSTRAINT fk_products_category FOREIGN KEY (category_name) REFERENCES product_categories (category_name) ON DELETE SET NULL
);

CREATE INDEX idx_products_category ON products (category_name);

DROP TABLE IF EXISTS orders CASCADE;

CREATE TABLE orders (
  order_id VARCHAR(32) PRIMARY KEY,
  customer_id VARCHAR(32) NOT NULL,
  status VARCHAR(20) NOT NULL,
  purchase_timestamp TIMESTAMPTZ,
  approved_at TIMESTAMPTZ,
  delivered_carrier_date TIMESTAMPTZ,
  delivered_customer_date TIMESTAMPTZ,
  estimated_delivery_date TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now (),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now (),
  CONSTRAINT fk_orders_customer FOREIGN KEY (customer_id) REFERENCES customers (customer_id) ON DELETE CASCADE
);

CREATE INDEX idx_orders_customer_id ON orders (customer_id);

CREATE INDEX idx_orders_status ON orders (status);

DROP TABLE IF EXISTS order_items CASCADE;

--composite primary key of (order_id, order_item_id)
--order_item_id is a sequential int within each order
--three foreign keys
CREATE TABLE order_items (
  order_id VARCHAR(32) NOT NULL,
  order_item_id INTEGER NOT NULL,
  product_id VARCHAR(32) NOT NULL,
  seller_id VARCHAR(32) NOT NULL,
  shipping_limit_date TIMESTAMPTZ,
  price NUMERIC(10, 2) NOT NULL,
  freight_value NUMERIC(10, 2) NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now (),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now (),
  PRIMARY KEY (order_id, order_item_id),
  CONSTRAINT fk_order_items_order FOREIGN KEY (order_id) REFERENCES orders (order_id) ON DELETE CASCADE,
  -- restrict protects data integrity, you can't delete a product that has order history
  -- can't delete a seller that has order history
  -- you don't want to accidentally erase that a product was sold
  CONSTRAINT fk_order_items_product FOREIGN KEY (product_id) REFERENCES products (product_id) ON DELETE RESTRICT,
  CONSTRAINT fk_order_items_seller FOREIGN KEY (seller_id) REFERENCES sellers (seller_id) ON DELETE RESTRICT
);

CREATE INDEX idx_order_items_product_id ON order_items (product_id);

CREATE INDEX idx_order_items_seller_id ON order_items (seller_id);

DROP TABLE IF EXISTS order_payments CASCADE;

-- also uses a composite primary key, since a user can pay in segments for example if they have a gift card
CREATE TABLE order_payments (
  order_id VARCHAR(32) NOT NULL,
  payment_sequential INTEGER NOT NULL,
  payment_type VARCHAR(30) NOT NULL,
  payment_installments INTEGER NOT NULL,
  payment_value NUMERIC(10, 2) NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now (),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now (),
  PRIMARY KEY (order_id, payment_sequential),
  CONSTRAINT fk_order_payments_order FOREIGN KEY (order_id) REFERENCES orders (order_id) ON DELETE CASCADE
);

DROP TABLE IF EXISTS order_reviews CASCADE;

CREATE TABLE order_reviews (
  review_id VARCHAR(32) PRIMARY KEY,
  order_id VARCHAR(32) NOT NULL,
  review_score INTEGER NOT NULL,
  review_comment_title TEXT,
  review_comment_message TEXT,
  review_creation_date TIMESTAMPTZ,
  review_answer_timestamp TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now (),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now (),
  CONSTRAINT fk_order_reviews_order FOREIGN KEY (order_id) REFERENCES orders (order_id) ON DELETE CASCADE
);
