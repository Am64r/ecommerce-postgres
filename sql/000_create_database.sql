-- 000_create_database.sql
--
-- Run once after connecting to your target database.
-- Extensions must be created inside the database that will use them.
--
-- uuid-ossp: provides uuid_generate_v4() for generating UUIDs.
-- We don't need it for PKs (the dataset has its own hex IDs), but it's
-- available for future use (e.g., generating IDs for new rows).

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
