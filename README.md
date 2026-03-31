# 🚀 Dynamic SQL Execution Engine

A **production-ready**, fully Dockerized system where SQL operations are stored as data rows
in a control table and executed dynamically by a stored procedure — no hand-written SQL needed.

---

## 📁 Project Structure

```
project/
├── docker-compose.yml          ← Docker service definition
├── db/
│   ├── init.sql                ← Master init (auto-loaded by Docker)
│   ├── schema.sql              ← Table definitions (reference copy)
│   ├── procedures.sql          ← Stored procedures (reference copy)
│   └── sample_data.sql         ← Seed data (reference copy)
└── README.md                   ← You are here
```

---

## ⚡ Quick Start (3 commands)

```bash
# 1 — Clone the repository
git clone <your-repo-url>
cd project

# 2 — Start the database (first run ~60 s to initialise)
docker-compose up -d

# 3 — Wait for healthy status, then connect
docker-compose ps          # should show "healthy"
```

> **First-run note**: Docker auto-loads `db/init.sql` which creates all tables,
> stored procedures, and seeds the data. You don't need to run anything manually.

---

## 🔌 Connection Details

| Setting  | Value        |
|----------|-------------|
| Host     | `localhost` |
| Port     | `3306`      |
| Database | `ecommerce_db` |
| Root user| `root`      |
| Root pw  | `root`      |
| App user | `app_user`  |
| App pw   | `app_pass`  |

### Connect via CLI

```bash
# Option A — docker exec (no local MySQL client needed)
docker exec -it dynamic_sql_engine mysql -uroot -proot ecommerce_db

# Option B — local mysql client
mysql -h 127.0.0.1 -P 3306 -uroot -proot ecommerce_db
```

### Connect via GUI
Use **DBeaver**, **TablePlus**, or **MySQL Workbench** with the settings above.

---

## 🧠 How the System Works

Instead of writing SQL by hand, you insert a row into the `operations` table describing
*what* you want to do. Then you call one procedure:

```sql
CALL process_operations();
```

The engine reads every `PENDING` row, builds the SQL dynamically, executes it,
stores the result, and marks the row `DONE` (or `ERROR` with a message).

### Operation types supported

| `operation_type` | `operation_name` options          | Description                         |
|-----------------|----------------------------------|-------------------------------------|
| `AGGREGATE`     | AVG, SUM, COUNT, MIN, MAX        | Read-only aggregate query           |
| `ARITHMETIC`    | ADD, SUBTRACT, MULTIPLY, DIVIDE  | Bulk `UPDATE col = col OP value`    |
| `UPDATE`        | UPDATE                           | Generic `UPDATE … SET … WHERE …`    |
| `DELETE`        | DELETE                           | `DELETE … WHERE …` (WHERE required) |
| `INSERT`        | INSERT                           | `INSERT INTO … VALUES (…)`          |
| `ALTER`         | ADD_COLUMN                       | `ALTER TABLE … ADD COLUMN …`        |

---

## 🏃 Running the System

### Step 1 — Run all pending operations

```sql
CALL process_operations();
```

Expected output:

```
+------------------+------------+--------+---------------------+
| total_processed  | successful | failed | completed_at        |
+------------------+------------+--------+---------------------+
|               15 |         15 |      0 | 2024-07-10 12:34:56 |
+------------------+------------+--------+---------------------+
```

### Step 2 — View results

```sql
CALL show_results();
-- or directly:
SELECT operation_id, operation_type, operation_name, target_table,
       status, result_value, error_message, execution_ms
FROM   operations;
```

### Step 3 — View the audit log

```sql
SELECT * FROM execution_log ORDER BY executed_at DESC LIMIT 20;
```

---

## ➕ Adding Your Own Operations

### Example A — AVG salary by department

```sql
INSERT INTO operations
  (operation_type, target_table, target_column, operation_name, condition_clause)
VALUES
  ('AGGREGATE', 'employees', 'salary', 'AVG', 'department = ''Finance''');

CALL process_operations();
```

### Example B — Give Engineering a 15 % raise

```sql
INSERT INTO operations
  (operation_type, target_table, target_column, source_column,
   operation_name, op_value, condition_clause)
VALUES
  ('ARITHMETIC', 'employees', 'salary', 'salary',
   'MULTIPLY', '1.15', 'department = ''Engineering''');

CALL process_operations();
```

### Example C — Update order status

```sql
INSERT INTO operations
  (operation_type, target_table, target_column,
   operation_name, op_value, condition_clause)
VALUES
  ('UPDATE', 'orders', 'status',
   'UPDATE', 'status = ''DELIVERED''', 'order_id = 9');

CALL process_operations();
```

### Example D — Delete old cancelled orders

```sql
INSERT INTO operations
  (operation_type, target_table, operation_name, condition_clause)
VALUES
  ('DELETE', 'orders', 'DELETE', 'status = ''CANCELLED'' AND order_date < ''2024-01-01''');

CALL process_operations();
```

### Example E — Insert a new employee

```sql
INSERT INTO operations
  (operation_type, target_table, operation_name, op_value)
VALUES (
  'INSERT', 'employees', 'INSERT',
  '(NULL, ''Jane Doe'', ''jane.doe@corp.com'', ''Product'', ''Designer'', 72000.00, ''2024-07-15'', 1, NOW(), NOW())'
);

CALL process_operations();
```

### Example F — Add a new column

```sql
INSERT INTO operations
  (operation_type, target_table, operation_name, op_value)
VALUES
  ('ALTER', 'employees', 'ADD_COLUMN', 'bonus DECIMAL(10,2) DEFAULT 0.00');

CALL process_operations();
```

---

## 🔍 Verification Queries

```sql
-- Count employees per department
SELECT department, COUNT(*) AS headcount, AVG(salary) AS avg_salary
FROM   employees
GROUP  BY department
ORDER  BY avg_salary DESC;

-- Total revenue from delivered orders
SELECT SUM(total_amount) AS total_revenue,
       COUNT(*)          AS total_orders
FROM   orders
WHERE  status = 'DELIVERED';

-- Top 5 spending users
SELECT full_name, country, total_spent, loyalty_tier
FROM   users
ORDER  BY total_spent DESC
LIMIT  5;

-- Products below reorder level
SELECT product_name, category, stock_qty, reorder_level
FROM   products
WHERE  stock_qty <= reorder_level;

-- Execution log summary
SELECT status, COUNT(*) AS cnt, AVG(execution_ms) AS avg_ms
FROM   execution_log
GROUP  BY status;
```

---

## 🔄 Utility Procedures

### Re-run all operations (reset to PENDING)

```sql
CALL reset_operations();
-- Then run again:
CALL process_operations();
```

### Show only failed operations

```sql
SELECT operation_id, operation_type, operation_name, target_table,
       error_message
FROM   operations
WHERE  status = 'ERROR';
```

---

## 🔐 Safety Features

| Feature | Detail |
|---------|--------|
| **Table validation** | All table names checked against `INFORMATION_SCHEMA.TABLES` before execution |
| **Column validation** | Target columns verified before use |
| **Numeric guard** | AVG/SUM/MIN/MAX reject non-numeric columns |
| **DELETE guard** | DELETE without a `WHERE` clause is hard-rejected |
| **DIVIDE-by-zero** | Division by zero is detected and rejected before execution |
| **Error handler** | Each sub-procedure has `DECLARE EXIT HANDLER FOR SQLEXCEPTION` |
| **Audit log** | Every execution (success or failure) written to `execution_log` |
| **Status tracking** | Operations move through `PENDING → RUNNING → DONE/ERROR` |

---

## 🐳 Docker Management

```bash
# Start (detached)
docker-compose up -d

# View logs
docker-compose logs -f

# Stop (keeps data volume)
docker-compose down

# Stop AND wipe all data (fresh start)
docker-compose down -v

# Restart single service
docker-compose restart mysql
```

---

## 🗄️ Database Schema Overview

```
ecommerce_db
├── departments       — 8 rows  (name, budget, location)
├── employees         — 40 rows (name, email, dept, salary, hire_date)
├── users             — 30 rows (name, email, country, total_spent, tier)
├── products          — 25 rows (name, category, price, stock)
├── orders            — 50 rows (user_id, amount, status, dates)
├── operations        — CONTROL TABLE (operation definitions)
└── execution_log     — AUDIT TABLE (all executions logged here)
```

---

## 🛠️ Troubleshooting

| Problem | Fix |
|---------|-----|
| Port 3306 already in use | `lsof -i:3306` then stop the conflicting service, or change port in `docker-compose.yml` |
| Container not healthy | `docker-compose logs mysql` — wait 30–60 s for init to finish |
| `Table not found` error | Run `SHOW TABLES;` to confirm DB initialised. If empty, re-run `docker-compose down -v && docker-compose up -d` |
| Procedure already exists | Safe — all procedures use `DROP … IF EXISTS` before creation |
| Can't connect externally | Ensure `ports: - "3306:3306"` is present in `docker-compose.yml` |

---

## 📜 License

MIT — free to use, modify, and distribute.
