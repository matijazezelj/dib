#!/usr/bin/env bash
set -euo pipefail

# ============================================
# DIB Seed Script
# Seeds sample data into all databases
# ============================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# Load environment
if [[ -f "$PROJECT_DIR/.env" ]]; then
  set -a; source "$PROJECT_DIR/.env"; set +a
fi

GREEN='\033[32m'
YELLOW='\033[33m'
CYAN='\033[36m'
RESET='\033[0m'

seed_postgres() {
  echo -e "${CYAN}Seeding PostgreSQL...${RESET}"
  docker exec -i dib-postgres psql -U "${POSTGRES_USER:-postgres}" -d "${POSTGRES_DB:-app}" <<'SQL'
CREATE TABLE IF NOT EXISTS employees (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    department VARCHAR(50),
    salary NUMERIC(10,2),
    hired_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO employees (name, email, department, salary) VALUES
    ('Alice Johnson', 'alice@example.com', 'Engineering', 95000.00),
    ('Bob Smith', 'bob@example.com', 'Engineering', 88000.00),
    ('Carol Williams', 'carol@example.com', 'Marketing', 72000.00),
    ('David Brown', 'david@example.com', 'Sales', 68000.00),
    ('Eve Davis', 'eve@example.com', 'Engineering', 102000.00),
    ('Frank Miller', 'frank@example.com', 'HR', 65000.00),
    ('Grace Wilson', 'grace@example.com', 'Marketing', 78000.00),
    ('Henry Taylor', 'henry@example.com', 'Engineering', 91000.00),
    ('Ivy Anderson', 'ivy@example.com', 'Sales', 71000.00),
    ('Jack Thomas', 'jack@example.com', 'Engineering', 97000.00)
ON CONFLICT (email) DO NOTHING;

CREATE TABLE IF NOT EXISTS products (
    id SERIAL PRIMARY KEY,
    name VARCHAR(200) NOT NULL,
    category VARCHAR(50),
    price NUMERIC(10,2),
    stock INTEGER DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO products (name, category, price, stock) VALUES
    ('Laptop Pro 15', 'Electronics', 1299.99, 50),
    ('Wireless Mouse', 'Electronics', 29.99, 200),
    ('Standing Desk', 'Furniture', 499.99, 30),
    ('Monitor 27"', 'Electronics', 379.99, 75),
    ('Keyboard Mechanical', 'Electronics', 89.99, 150),
    ('Office Chair', 'Furniture', 349.99, 40),
    ('USB-C Hub', 'Electronics', 49.99, 300),
    ('Desk Lamp', 'Furniture', 39.99, 100),
    ('Webcam HD', 'Electronics', 69.99, 80),
    ('Notebook Pack', 'Stationery', 12.99, 500)
ON CONFLICT DO NOTHING;
SQL
  echo -e "${GREEN}✓${RESET} PostgreSQL seeded (employees, products)"
}

seed_mariadb() {
  echo -e "${CYAN}Seeding MariaDB...${RESET}"
  docker exec -i dib-mariadb mariadb -u root -p"${MYSQL_ROOT_PASSWORD:-root}" "${MYSQL_DATABASE:-app}" <<'SQL'
CREATE TABLE IF NOT EXISTS orders (
    id INT AUTO_INCREMENT PRIMARY KEY,
    customer_name VARCHAR(100) NOT NULL,
    product VARCHAR(200) NOT NULL,
    quantity INT DEFAULT 1,
    total_price DECIMAL(10,2),
    status ENUM('pending', 'processing', 'shipped', 'delivered') DEFAULT 'pending',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

INSERT IGNORE INTO orders (customer_name, product, quantity, total_price, status) VALUES
    ('Alice Johnson', 'Laptop Pro 15', 1, 1299.99, 'delivered'),
    ('Bob Smith', 'Wireless Mouse', 2, 59.98, 'shipped'),
    ('Carol Williams', 'Standing Desk', 1, 499.99, 'processing'),
    ('David Brown', 'Monitor 27"', 2, 759.98, 'delivered'),
    ('Eve Davis', 'Keyboard Mechanical', 1, 89.99, 'shipped'),
    ('Frank Miller', 'Office Chair', 1, 349.99, 'pending'),
    ('Grace Wilson', 'USB-C Hub', 3, 149.97, 'delivered'),
    ('Henry Taylor', 'Desk Lamp', 2, 79.98, 'shipped'),
    ('Ivy Anderson', 'Webcam HD', 1, 69.99, 'processing'),
    ('Jack Thomas', 'Notebook Pack', 10, 129.90, 'delivered');

CREATE TABLE IF NOT EXISTS inventory_log (
    id INT AUTO_INCREMENT PRIMARY KEY,
    product VARCHAR(200) NOT NULL,
    action ENUM('restock', 'sold', 'returned', 'damaged') NOT NULL,
    quantity INT NOT NULL,
    logged_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

INSERT IGNORE INTO inventory_log (product, action, quantity) VALUES
    ('Laptop Pro 15', 'sold', 5),
    ('Laptop Pro 15', 'restock', 20),
    ('Wireless Mouse', 'sold', 30),
    ('Standing Desk', 'sold', 3),
    ('Monitor 27"', 'returned', 1),
    ('Keyboard Mechanical', 'sold', 15),
    ('Office Chair', 'damaged', 2),
    ('USB-C Hub', 'sold', 50),
    ('Desk Lamp', 'restock', 100),
    ('Webcam HD', 'sold', 10);
SQL
  echo -e "${GREEN}✓${RESET} MariaDB seeded (orders, inventory_log)"
}

seed_redis() {
  echo -e "${CYAN}Seeding Redis...${RESET}"
  docker exec dib-redis redis-cli -a "${REDIS_PASSWORD:-redis}" --no-auth-warning <<'REDIS'
SET session:user1 '{"user":"alice","role":"admin","login":"2026-02-24T10:00:00Z"}'
SET session:user2 '{"user":"bob","role":"editor","login":"2026-02-24T10:05:00Z"}'
SET session:user3 '{"user":"carol","role":"viewer","login":"2026-02-24T10:10:00Z"}'
HSET user:1 name "Alice Johnson" email "alice@example.com" role "admin"
HSET user:2 name "Bob Smith" email "bob@example.com" role "editor"
HSET user:3 name "Carol Williams" email "carol@example.com" role "viewer"
LPUSH queue:notifications '{"type":"email","to":"alice@example.com","subject":"Welcome"}'
LPUSH queue:notifications '{"type":"sms","to":"+1234567890","message":"Order shipped"}'
LPUSH queue:notifications '{"type":"push","to":"user:3","title":"New feature"}'
ZADD leaderboard 9500 "alice" 8700 "bob" 7200 "carol" 6800 "david" 5500 "eve"
SET config:app:version "1.0.0"
SET config:app:maintenance "false"
SET config:app:max_upload_mb "50"
REDIS
  echo -e "${GREEN}✓${RESET} Redis seeded (sessions, users, queue, leaderboard, config)"
}

seed_clickhouse() {
  echo -e "${CYAN}Seeding ClickHouse...${RESET}"
  docker exec -i dib-clickhouse clickhouse-client \
    --user "${CLICKHOUSE_USER:-default}" \
    --password "${CLICKHOUSE_PASSWORD:-clickhouse}" \
    --database "${CLICKHOUSE_DB:-app}" <<'SQL'
CREATE TABLE IF NOT EXISTS events (
    timestamp DateTime DEFAULT now(),
    event_type String,
    user_id UInt32,
    page String,
    duration_ms UInt32,
    country String
) ENGINE = MergeTree()
ORDER BY (timestamp, event_type);

INSERT INTO events (event_type, user_id, page, duration_ms, country) VALUES
    ('page_view', 1, '/home', 1200, 'US'),
    ('page_view', 2, '/products', 3400, 'UK'),
    ('click', 1, '/home', 150, 'US'),
    ('page_view', 3, '/about', 2100, 'DE'),
    ('purchase', 2, '/checkout', 5600, 'UK'),
    ('page_view', 4, '/home', 980, 'FR'),
    ('click', 3, '/products', 200, 'DE'),
    ('page_view', 5, '/docs', 8900, 'US'),
    ('purchase', 1, '/checkout', 4300, 'US'),
    ('page_view', 6, '/pricing', 1500, 'JP'),
    ('click', 4, '/pricing', 100, 'FR'),
    ('page_view', 7, '/blog', 6200, 'US'),
    ('purchase', 5, '/checkout', 3800, 'US'),
    ('page_view', 8, '/home', 1100, 'BR'),
    ('click', 6, '/docs', 250, 'JP');

CREATE TABLE IF NOT EXISTS access_log (
    timestamp DateTime DEFAULT now(),
    method String,
    path String,
    status_code UInt16,
    response_time_ms UInt32,
    ip String,
    user_agent String
) ENGINE = MergeTree()
ORDER BY timestamp;

INSERT INTO access_log (method, path, status_code, response_time_ms, ip, user_agent) VALUES
    ('GET', '/', 200, 45, '192.168.1.10', 'Mozilla/5.0'),
    ('GET', '/api/users', 200, 120, '192.168.1.11', 'curl/8.0'),
    ('POST', '/api/orders', 201, 340, '192.168.1.12', 'Python/3.11'),
    ('GET', '/api/products', 200, 85, '192.168.1.10', 'Mozilla/5.0'),
    ('DELETE', '/api/users/5', 403, 12, '10.0.0.1', 'curl/8.0'),
    ('GET', '/health', 200, 5, '10.0.0.2', 'kube-probe/1.28'),
    ('POST', '/api/auth/login', 200, 230, '192.168.1.15', 'Mozilla/5.0'),
    ('GET', '/api/orders/123', 404, 15, '192.168.1.11', 'curl/8.0'),
    ('PUT', '/api/products/7', 200, 180, '192.168.1.12', 'Python/3.11'),
    ('GET', '/static/logo.png', 304, 3, '192.168.1.10', 'Mozilla/5.0');
SQL
  echo -e "${GREEN}✓${RESET} ClickHouse seeded (events, access_log)"
}

seed_ferretdb() {
  echo -e "${CYAN}Seeding FerretDB...${RESET}"
  # FerretDB speaks MongoDB wire protocol, use mongosh or direct insert via the wire protocol
  # Using a simple approach with docker exec and the FerretDB debug endpoint
  docker exec -i dib-postgres psql -U "${POSTGRES_USER:-postgres}" -d ferretdb <<'SQL'
-- FerretDB stores documents as JSONB in PostgreSQL
-- Seeding via the PostgreSQL backend directly
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'demo_notes_afd71589') THEN
    RAISE NOTICE 'FerretDB collections will be created when first accessed via MongoDB client';
  END IF;
END $$;
SQL
  echo -e "${GREEN}✓${RESET} FerretDB ready (connect via mongosh to create collections)"
  echo -e "  ${YELLOW}Tip:${RESET} mongosh mongodb://localhost:${FERRETDB_PORT:-27017}/ --eval 'db.demo.insertOne({hello: \"world\"})'"
}

echo ""
echo -e "${CYAN}${BOLD}🗄️  Seeding DIB databases with sample data...${RESET}"
echo ""

seed_postgres || echo -e "${YELLOW}! PostgreSQL seeding failed (is it running?)${RESET}"
seed_mariadb || echo -e "${YELLOW}! MariaDB seeding failed (is it running?)${RESET}"
seed_redis || echo -e "${YELLOW}! Redis seeding failed (is it running?)${RESET}"
seed_clickhouse || echo -e "${YELLOW}! ClickHouse seeding failed (is it running?)${RESET}"
seed_ferretdb || echo -e "${YELLOW}! FerretDB seeding failed (is it running?)${RESET}"

echo ""
echo -e "${GREEN}${BOLD}✓ Demo data seeded successfully!${RESET}"
echo ""
echo "  Explore the data:"
echo "    make open               → CloudBeaver (all databases)"
echo "    make open-pgadmin       → pgAdmin (PostgreSQL)"
echo "    make open-phpmyadmin    → phpMyAdmin (MariaDB)"
echo "    make open-redisinsight  → RedisInsight (Redis)"
echo "    make open-clickhouse-play → ClickHouse Play UI"
echo ""
