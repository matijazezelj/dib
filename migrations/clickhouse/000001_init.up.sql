-- Migration: Create initial schema
-- ClickHouse

CREATE TABLE IF NOT EXISTS users (
    id UInt64,
    username String,
    email String,
    is_active UInt8 DEFAULT 1,
    created_at DateTime DEFAULT now()
) ENGINE = MergeTree()
ORDER BY id;
