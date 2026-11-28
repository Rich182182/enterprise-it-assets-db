SET search_path TO it_assets, public;

SELECT c.inventory_no,
       c.hostname,
       em.manufacturer || ' ' || em.model_name AS model,
       hs.cpu_model,
       hs.ram_gb,
       hs.storage_gb,
       hs.os_name,
       e.full_name AS assigned_to,
       d.dept_name,
       l.building || ', Room ' || l.room_number AS location
FROM it_assets.computers AS c
INNER JOIN it_assets.equipment_models AS em ON em.id = c.model_id
INNER JOIN it_assets.hardware_specs AS hs ON hs.computer_id = c.id
INNER JOIN it_assets.locations AS l ON l.id = c.location_id
INNER JOIN it_assets.equipment_assignments AS ea
    ON ea.computer_id = c.id AND ea.returned_at IS NULL
INNER JOIN it_assets.employees AS e ON e.id = ea.employee_id
INNER JOIN it_assets.departments AS d ON d.id = e.department_id
ORDER BY c.inventory_no;

SELECT c.inventory_no,
       c.status,
       em.manufacturer || ' ' || em.model_name AS model,
       COALESCE(e.full_name, 'Unassigned / Infrastructure') AS current_holder,
       COUNT(p.id) AS attached_peripherals
FROM it_assets.computers AS c
INNER JOIN it_assets.equipment_models AS em ON em.id = c.model_id
LEFT JOIN it_assets.equipment_assignments AS ea
    ON ea.computer_id = c.id AND ea.returned_at IS NULL
LEFT JOIN it_assets.employees AS e ON e.id = ea.employee_id
LEFT JOIN it_assets.peripherals AS p ON p.computer_id = c.id
GROUP BY c.id, c.inventory_no, c.status, em.manufacturer, em.model_name, e.full_name
ORDER BY c.inventory_no;

SELECT em.id,
       em.category,
       em.manufacturer,
       em.model_name,
       em.warranty_months
FROM it_assets.equipment_models AS em
LEFT JOIN it_assets.computers AS c ON c.model_id = em.id
LEFT JOIN it_assets.peripherals AS p ON p.model_id = em.id
WHERE c.id IS NULL
  AND p.id IS NULL
ORDER BY em.category, em.manufacturer;

SELECT d.dept_code,
       d.dept_name,
       COUNT(c.id) AS total_assigned_computers,
       COUNT(c.id) FILTER (WHERE c.status = 'in_use') AS active_computers,
       COUNT(c.id) FILTER (WHERE c.status = 'in_repair') AS in_repair_computers,
       COALESCE(SUM(c.purchase_price), 0.00) AS total_hardware_value
FROM it_assets.departments AS d
LEFT JOIN it_assets.employees AS e ON e.department_id = d.id
LEFT JOIN it_assets.equipment_assignments AS ea
    ON ea.employee_id = e.id AND ea.returned_at IS NULL
LEFT JOIN it_assets.computers AS c ON c.id = ea.computer_id
GROUP BY d.id, d.dept_code, d.dept_name
ORDER BY total_hardware_value DESC;

SELECT c.inventory_no,
       c.hostname,
       c.status,
       COUNT(m.id) AS service_count,
       ROUND(AVG(m.cost), 2) AS avg_service_cost,
       SUM(m.cost) AS total_service_cost
FROM it_assets.computers AS c
INNER JOIN it_assets.maintenance_records AS m ON m.computer_id = c.id
GROUP BY c.id, c.inventory_no, c.hostname, c.status
HAVING COUNT(m.id) > 1 OR SUM(m.cost) > 2500.00
ORDER BY total_service_cost DESC;

SELECT e.employee_code,
       e.full_name,
       e.position_title,
       d.dept_name
FROM it_assets.employees AS e
INNER JOIN it_assets.departments AS d ON d.id = e.department_id
WHERE e.is_active = true
  AND EXISTS (
      SELECT 1
      FROM it_assets.equipment_assignments AS ea
      WHERE ea.employee_id = e.id
        AND ea.returned_at IS NULL
  )
ORDER BY e.employee_code;

SELECT e.employee_code,
       e.full_name,
       e.position_title,
       d.dept_name
FROM it_assets.employees AS e
INNER JOIN it_assets.departments AS d ON d.id = e.department_id
WHERE e.is_active = true
  AND NOT EXISTS (
      SELECT 1
      FROM it_assets.equipment_assignments AS ea
      WHERE ea.employee_id = e.id
        AND ea.returned_at IS NULL
  )
ORDER BY e.employee_code;

SELECT c.inventory_no,
       c.hostname,
       em.category,
       c.purchase_price,
       ROUND(
           c.purchase_price - (
               SELECT AVG(c2.purchase_price)
               FROM it_assets.computers AS c2
               INNER JOIN it_assets.equipment_models AS em2 ON em2.id = c2.model_id
               WHERE em2.category <> 'server'
           ),
           2
       ) AS diff_from_workstation_avg
FROM it_assets.computers AS c
INNER JOIN it_assets.equipment_models AS em ON em.id = c.model_id
WHERE em.category <> 'server'
  AND c.purchase_price > (
      SELECT AVG(c2.purchase_price)
      FROM it_assets.computers AS c2
      INNER JOIN it_assets.equipment_models AS em2 ON em2.id = c2.model_id
      WHERE em2.category <> 'server'
  )
ORDER BY c.purchase_price DESC;

SELECT DISTINCT ON (m.computer_id)
       c.inventory_no,
       c.hostname,
       m.service_type,
       m.performed_at,
       m.description,
       m.cost,
       t.full_name AS technician
FROM it_assets.maintenance_records AS m
INNER JOIN it_assets.computers AS c ON c.id = m.computer_id
INNER JOIN it_assets.employees AS t ON t.id = m.technician_id
WHERE m.computer_id IS NOT NULL
ORDER BY m.computer_id, m.performed_at DESC, m.id DESC;

SELECT DISTINCT ON (al.computer_id)
       c.inventory_no,
       c.hostname,
       al.old_status,
       al.new_status,
       al.changed_by,
       al.changed_at
FROM it_assets.equipment_audit_log AS al
INNER JOIN it_assets.computers AS c ON c.id = al.computer_id
ORDER BY al.computer_id, al.changed_at DESC, al.id DESC;

SELECT em.category,
       c.inventory_no,
       em.manufacturer || ' ' || em.model_name AS model,
       c.purchase_price,
       DENSE_RANK() OVER (
           PARTITION BY em.category
           ORDER BY c.purchase_price DESC
       ) AS price_rank_in_category
FROM it_assets.computers AS c
INNER JOIN it_assets.equipment_models AS em ON em.id = c.model_id
ORDER BY em.category, price_rank_in_category, c.inventory_no;

SELECT m.id AS record_id,
       m.performed_at::date AS service_date,
       m.service_type,
       m.cost,
       LAG(m.cost, 1, 0.00) OVER (ORDER BY m.performed_at, m.id) AS prev_service_cost,
       SUM(m.cost) OVER (
           ORDER BY m.performed_at, m.id
           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
       ) AS cumulative_cost
FROM it_assets.maintenance_records AS m
ORDER BY m.performed_at, m.id;

SELECT l.building,
       l.room_number,
       p.inventory_no,
       em.category,
       p.purchase_price,
       COUNT(p.id) OVER (PARTITION BY l.id) AS devices_in_room,
       ROUND(
           p.purchase_price * 100.0 / SUM(p.purchase_price) OVER (),
           2
       ) AS pct_of_total_peripheral_value
FROM it_assets.peripherals AS p
INNER JOIN it_assets.locations AS l ON l.id = p.location_id
INNER JOIN it_assets.equipment_models AS em ON em.id = p.model_id
ORDER BY l.building, l.room_number, p.inventory_no;

WITH maintenance_totals AS (
    SELECT computer_id,
           COALESCE(SUM(cost), 0.00) AS maint_cost
    FROM it_assets.maintenance_records
    WHERE computer_id IS NOT NULL
    GROUP BY computer_id
),
peripheral_totals AS (
    SELECT computer_id,
           COALESCE(SUM(purchase_price), 0.00) AS periph_cost
    FROM it_assets.peripherals
    WHERE computer_id IS NOT NULL
    GROUP BY computer_id
)
SELECT c.inventory_no,
       c.hostname,
       c.purchase_price AS base_cost,
       COALESCE(mt.maint_cost, 0.00) AS maintenance_cost,
       COALESCE(pt.periph_cost, 0.00) AS peripherals_cost,
       c.purchase_price + COALESCE(mt.maint_cost, 0.00) + COALESCE(pt.periph_cost, 0.00) AS total_cost_of_ownership
FROM it_assets.computers AS c
LEFT JOIN maintenance_totals AS mt ON mt.computer_id = c.id
LEFT JOIN peripheral_totals AS pt ON pt.computer_id = c.id
ORDER BY total_cost_of_ownership DESC;

WITH RECURSIVE forecast_months AS (
    SELECT DATE '2025-03-01' AS month_start,
           1 AS month_step
    UNION ALL
    SELECT (month_start + INTERVAL '1 month')::date,
           month_step + 1
    FROM forecast_months
    WHERE month_step < 12
),
computer_warranties AS (
    SELECT c.inventory_no,
           c.hostname,
           (c.purchase_date + make_interval(months => em.warranty_months))::date AS warranty_end_date
    FROM it_assets.computers AS c
    INNER JOIN it_assets.equipment_models AS em ON em.id = c.model_id
)
SELECT TO_CHAR(fm.month_start, 'YYYY-MM') AS forecast_month,
       cw.inventory_no,
       cw.hostname,
       cw.warranty_end_date
FROM forecast_months AS fm
LEFT JOIN computer_warranties AS cw
    ON DATE_TRUNC('month', cw.warranty_end_date) = fm.month_start
ORDER BY fm.month_start, cw.inventory_no;

SELECT 'Computer' AS asset_group,
       c.inventory_no,
       c.serial_no,
       em.manufacturer || ' ' || em.model_name AS model,
       c.status,
       c.purchase_price
FROM it_assets.computers AS c
INNER JOIN it_assets.equipment_models AS em ON em.id = c.model_id
UNION ALL
SELECT 'Peripheral' AS asset_group,
       p.inventory_no,
       p.serial_no,
       em.manufacturer || ' ' || em.model_name AS model,
       p.status,
       p.purchase_price
FROM it_assets.peripherals AS p
INNER JOIN it_assets.equipment_models AS em ON em.id = p.model_id
ORDER BY asset_group, inventory_no;

INSERT INTO it_assets.peripherals (inventory_no, serial_no, model_id, computer_id, location_id, purchase_date, purchase_price, status)
VALUES ('INV-PR-009', 'SN-MON-5009', 5, NULL, 2, DATE '2025-03-10', 10100.00, 'in_stock')
RETURNING id, inventory_no, serial_no, status;

UPDATE it_assets.peripherals
SET location_id = 6
WHERE inventory_no = 'INV-PR-007'
RETURNING id, inventory_no, location_id, status;

INSERT INTO it_assets.hardware_specs (computer_id, cpu_model, ram_gb, storage_gb, storage_type, os_name, ip_address, mac_address)
VALUES (6, 'Intel Core i5-13500', 32, 1024, 'NVMe', 'Windows 11 Pro', '10.10.0.50', '00:1A:2B:3C:4D:06')
ON CONFLICT (computer_id) DO UPDATE
SET ram_gb = EXCLUDED.ram_gb,
    storage_gb = EXCLUDED.storage_gb
RETURNING computer_id, cpu_model, ram_gb, storage_gb;

DELETE FROM it_assets.peripherals
WHERE inventory_no = 'INV-PR-009'
RETURNING id, inventory_no, serial_no;

DROP VIEW IF EXISTS it_assets.v_active_workstations;
CREATE VIEW it_assets.v_active_workstations AS
SELECT c.id AS computer_id,
       c.inventory_no,
       c.hostname,
       em.category,
       em.manufacturer || ' ' || em.model_name AS model,
       hs.cpu_model,
       hs.ram_gb,
       hs.storage_gb,
       hs.os_name,
       hs.ip_address,
       e.employee_code,
       e.full_name AS employee_name,
       d.dept_name,
       l.building || ' / ' || l.room_number AS location,
       ea.assigned_at
FROM it_assets.computers AS c
INNER JOIN it_assets.equipment_models AS em ON em.id = c.model_id
INNER JOIN it_assets.hardware_specs AS hs ON hs.computer_id = c.id
INNER JOIN it_assets.locations AS l ON l.id = c.location_id
INNER JOIN it_assets.equipment_assignments AS ea
    ON ea.computer_id = c.id AND ea.returned_at IS NULL
INNER JOIN it_assets.employees AS e ON e.id = ea.employee_id
INNER JOIN it_assets.departments AS d ON d.id = e.department_id;

DROP VIEW IF EXISTS it_assets.v_department_asset_summary;
CREATE VIEW it_assets.v_department_asset_summary AS
SELECT d.id AS department_id,
       d.dept_code,
       d.dept_name,
       d.cost_center,
       COUNT(DISTINCT e.id) FILTER (WHERE e.is_active) AS active_employees,
       COUNT(DISTINCT c.id) AS assigned_computers,
       COALESCE(SUM(c.purchase_price), 0.00) AS total_equipment_value
FROM it_assets.departments AS d
LEFT JOIN it_assets.employees AS e ON e.department_id = d.id
LEFT JOIN it_assets.equipment_assignments AS ea
    ON ea.employee_id = e.id AND ea.returned_at IS NULL
LEFT JOIN it_assets.computers AS c ON c.id = ea.computer_id
GROUP BY d.id, d.dept_code, d.dept_name, d.cost_center;

DROP VIEW IF EXISTS it_assets.v_service_history;
CREATE VIEW it_assets.v_service_history AS
SELECT m.id AS service_id,
       m.performed_at,
       m.service_type,
       CASE
           WHEN m.computer_id IS NOT NULL THEN 'Computer'
           ELSE 'Peripheral'
       END AS target_type,
       COALESCE(c.inventory_no, p.inventory_no) AS asset_inventory_no,
       t.full_name AS technician_name,
       m.description,
       m.cost
FROM it_assets.maintenance_records AS m
LEFT JOIN it_assets.computers AS c ON c.id = m.computer_id
LEFT JOIN it_assets.peripherals AS p ON p.id = m.peripheral_id
INNER JOIN it_assets.employees AS t ON t.id = m.technician_id;

SELECT * FROM it_assets.v_active_workstations ORDER BY inventory_no;
SELECT * FROM it_assets.v_department_asset_summary ORDER BY dept_code;
SELECT * FROM it_assets.v_service_history ORDER BY performed_at DESC;