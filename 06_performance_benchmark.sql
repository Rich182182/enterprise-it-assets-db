SET search_path TO it_assets, public;

DROP INDEX IF EXISTS it_assets.idx_maintenance_computer_date;
DROP INDEX IF EXISTS it_assets.idx_maintenance_performed_type;

DELETE FROM it_assets.maintenance_records
WHERE description LIKE 'Synthetic benchmark service record #%';

INSERT INTO it_assets.maintenance_records (computer_id, peripheral_id, technician_id, service_type, performed_at, description, cost)
SELECT (gs % 8) + 1,
       NULL,
       (gs % 2) + 1,
       (ARRAY['preventive', 'repair', 'upgrade', 'diagnostics'])[1 + (gs % 4)],
       TIMESTAMPTZ '2024-01-01 08:00:00+02' + (gs * INTERVAL '7 minutes'),
       'Synthetic benchmark service record #' || gs,
       ROUND(((gs % 50) * 75.50)::numeric, 2)
FROM generate_series(1, 100000) AS gs;

ANALYZE it_assets.maintenance_records;

EXPLAIN (ANALYZE, BUFFERS)
SELECT id, service_type, performed_at, cost
FROM it_assets.maintenance_records
WHERE computer_id = 3
ORDER BY performed_at DESC
LIMIT 20;

EXPLAIN (ANALYZE, BUFFERS)
SELECT service_type,
       COUNT(*) AS ops_count,
       SUM(cost) AS total_cost
FROM it_assets.maintenance_records
WHERE performed_at >= TIMESTAMPTZ '2025-01-01 00:00:00+02'
  AND performed_at < TIMESTAMPTZ '2025-02-01 00:00:00+02'
GROUP BY service_type
ORDER BY total_cost DESC;

CREATE INDEX idx_maintenance_computer_date
    ON it_assets.maintenance_records (computer_id, performed_at DESC)
    INCLUDE (service_type, cost);

CREATE INDEX idx_maintenance_performed_type
    ON it_assets.maintenance_records (performed_at, service_type)
    INCLUDE (cost);

ANALYZE it_assets.maintenance_records;

EXPLAIN (ANALYZE, BUFFERS)
SELECT id, service_type, performed_at, cost
FROM it_assets.maintenance_records
WHERE computer_id = 3
ORDER BY performed_at DESC
LIMIT 20;

EXPLAIN (ANALYZE, BUFFERS)
SELECT service_type,
       COUNT(*) AS ops_count,
       SUM(cost) AS total_cost
FROM it_assets.maintenance_records
WHERE performed_at >= TIMESTAMPTZ '2025-01-01 00:00:00+02'
  AND performed_at < TIMESTAMPTZ '2025-02-01 00:00:00+02'
GROUP BY service_type
ORDER BY total_cost DESC;