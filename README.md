# Enterprise IT Assets Management Database (`enterprise_it_assets`)

A relational database implemented in **PostgreSQL** (schema `it_assets`) for managing the full lifecycle of enterprise computer hardware. Developed as coursework for the **Databases** course (**Variant 170**).

* **Author:** Yevhen Verbytskyi (Group B-121-24-1-PI, Kyiv Aviation Institute)
* **DBMS:** PostgreSQL 15+
* **Target Schema:** `it_assets`

---

## Repository Structure

```text
Computer_DB/
├── 01_schema.sql                 # DDL: schema definition, 10 normalized tables (3NF), PK/FK/UNIQUE/CHECK constraints
├── 02_seed_data.sql              # DML: initial reference data, asset inventory, assignments, and maintenance logs
├── 03_queries_views.sql          # Analytical queries and database views (VIEW) for inventory reporting
├── 04_logic_security.sql         # PL/pgSQL functions, stored procedures, triggers, and RBAC security model
├── 05_tests.sql                  # Automated transactional test suite (14 test scenarios)
├── 06_performance_benchmark.sql  # Covering indexes (INCLUDE) and EXPLAIN (ANALYZE, BUFFERS) execution benchmarks
├── enterprise_it_assets.dump     # Binary database backup (pg_dump -Fc) for rapid deployment
└── README.md                     # Project documentation
```

---

## Database Architecture (10 Tables in 3NF)

The schema is normalized to the **Third Normal Form (3NF)** to eliminate data redundancy and prevent update anomalies. Entities are organized into four functional domains:

### 1. Reference & Organizational Data
* `departments` — Organizational units within the enterprise.
* `locations` — Physical offices, storage rooms, and service facilities.
* `employees` — Personnel directory, job roles, IT qualification flags, and employment status.
* `equipment_models` — Standardized catalog of hardware categories and manufacturer models.

### 2. Core Asset Inventory
* `computers` — Primary registry of computing units (inventory tags, serial numbers, lifecycle status, acquisition cost, commissioning dates).
* `hardware_specs` — Detailed technical specifications (`1:1` relationship with `computers`).
* `peripherals` — Peripheral devices (monitors, docking stations, input devices) linked to workstations or employees.

### 3. Operations & Maintenance
* `equipment_assignments` — Historical and active records of hardware allocation and return by employees.
* `maintenance_records` — Log of preventive maintenance, diagnostics, and hardware repairs.

### 4. Audit & Compliance
* `equipment_audit_log` — Immutable audit trail recording all data modifications (`OLD` / `NEW` states, executing database user, operation type, and timestamp).

---

## Business Logic, Security, and Optimization

### Procedural Encapsulation (`PL/pgSQL`)
* **Asset Assignment Function:** Validates that the target unit has an available status (`in_stock`) and the employee is active, inserts a new record into `equipment_assignments`, and atomically updates the asset status to `in_use`.
* **Asset Return Stored Procedure:** Closes the active assignment record with a return timestamp and transitions the asset status to either `in_stock` or `maintenance` based on its inspected technical condition.

### Trigger-Enforced Integrity
* **State Transition Validation (`BEFORE UPDATE`):** Prevents invalid lifecycle state transitions (e.g., assigning decommissioned hardware or bypassing assignment records).
* **Technician Qualification Verification (`BEFORE INSERT / UPDATE`):** Ensures that only employees with verified IT engineering credentials are assigned to maintenance and repair records.
* **Automated Audit Logging (`AFTER INSERT / UPDATE / DELETE`):** Captures row-level changes across core operational tables and writes immutable entries to `equipment_audit_log`.

### Role-Based Access Control (`RBAC`)
Implemented according to the **Principle of Least Privilege**:
* `it_specialist` — Granted `SELECT`, `INSERT`, and `UPDATE` on operational tables and `EXECUTE` privileges on assignment/return routines. Explicitly denied `DELETE` privileges and direct write access to `equipment_audit_log`.
* `dept_auditor` — Restricted to read-only (`SELECT`) access across all tables and views, including `equipment_audit_log`.

### Query Optimization
* **Covering Indexes (`CREATE INDEX ... INCLUDE (...)`):** Created on high-frequency lookup columns (asset status, inventory numbers, assigned employees) to enable `Index Only Scan` execution plans with zero heap fetches (`Heap Fetches: 0`), verified via `EXPLAIN (ANALYZE, BUFFERS)`.

---

## Deployment Instructions

### Option 1: Restore from Binary Dump (`pg_restore`)

1. Create an empty target database:
   ```bash
   psql -U postgres -c "CREATE DATABASE enterprise_it_assets;"
   ```
2. Restore the complete schema, data, routines, and roles:
   ```bash
   pg_restore -U postgres -d enterprise_it_assets --no-owner --role=postgres enterprise_it_assets.dump
   ```

### Option 2: Sequential Execution of SQL Scripts (`psql`)

Create the database and execute the scripts in strict numerical order:

```bash
psql -U postgres -c "CREATE DATABASE enterprise_it_assets;"
psql -U postgres -d enterprise_it_assets -f 01_schema.sql
psql -U postgres -d enterprise_it_assets -f 02_seed_data.sql
psql -U postgres -d enterprise_it_assets -f 03_queries_views.sql
psql -U postgres -d enterprise_it_assets -f 04_logic_security.sql
psql -U postgres -d enterprise_it_assets -f 05_tests.sql
psql -U postgres -d enterprise_it_assets -f 06_performance_benchmark.sql
```

---

## Verification & Testing

The file `05_tests.sql` executes **14 automated test scenarios** inside a transactional block (`BEGIN ... ROLLBACK`), ensuring database state remains unaltered after verification:

* **Scenarios 1–5 (Positive Workflows):** Hardware registration, assignment to active staff, maintenance logging by qualified IT engineers, and asset return.
* **Scenarios 6–10 (Negative Cases & Constraints):** Rejection of unavailable/decommissioned asset assignments, rejection of unauthorized maintenance personnel, and enforcement of `CHECK` constraints.
* **Scenarios 11–14 (Audit & RBAC Enforcement):** Verification of automatic `equipment_audit_log` entries, blocking write operations for `dept_auditor`, and blocking audit log tampering for `it_specialist`.

Expected execution output: `14 / 14 — ALL PASSED`.
