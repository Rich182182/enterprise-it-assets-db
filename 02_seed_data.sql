SET search_path TO it_assets, public;

INSERT INTO it_assets.departments (dept_code, dept_name, cost_center) VALUES
    ('IT-01', 'Information Technology', 'CC-100'),
    ('ACC-02', 'Accounting and Finance', 'CC-200'),
    ('ENG-03', 'Engineering and Design', 'CC-300'),
    ('LOG-04', 'Logistics and Supply Chain', 'CC-400'),
    ('HR-05', 'Human Resources', 'CC-500');

INSERT INTO it_assets.locations (building, floor_num, room_number) VALUES
    ('Building A', 1, '101'),
    ('Building A', 1, '102'),
    ('Building A', 2, '205'),
    ('Building B', 3, '310'),
    ('Building B', 1, '112'),
    ('Building A', 3, '301');

INSERT INTO it_assets.employees (employee_code, full_name, position_title, email, department_id, is_it_staff, is_active) VALUES
    ('EMP-001', 'Andrew Miller', 'Lead Systems Administrator', 'a.miller@enterprise.com', 1, true, true),
    ('EMP-002', 'Helen Brooks', 'IT Support Engineer', 'h.brooks@enterprise.com', 1, true, true),
    ('EMP-003', 'Tatiana Clark', 'Chief Accountant', 't.clark@enterprise.com', 2, false, true),
    ('EMP-004', 'Dmytro Reed', 'Design Engineer', 'd.reed@enterprise.com', 3, false, true),
    ('EMP-005', 'Irene Foster', 'Logistics Coordinator', 'i.foster@enterprise.com', 4, false, true),
    ('EMP-006', 'Maxim Hayes', 'Junior Design Engineer', 'm.hayes@enterprise.com', 3, false, true),
    ('EMP-007', 'Natalie Price', 'HR Manager', 'n.price@enterprise.com', 5, false, true),
    ('EMP-008', 'Oleg Ward', 'Former Supply Specialist', 'o.ward@enterprise.com', 4, false, false);

INSERT INTO it_assets.equipment_models (category, manufacturer, model_name, warranty_months) VALUES
    ('laptop', 'Lenovo', 'ThinkPad T14 Gen 4', 36),
    ('desktop', 'Dell', 'OptiPlex 7010 Tower', 36),
    ('desktop', 'HP', 'EliteDesk 800 G9', 24),
    ('server', 'Dell', 'PowerEdge R550', 60),
    ('monitor', 'Dell', 'UltraSharp U2422H', 36),
    ('monitor', 'LG', '27UP850N-W', 24),
    ('printer', 'HP', 'LaserJet Pro M404dn', 12),
    ('ups', 'APC', 'Back-UPS Pro 1500VA', 24),
    ('scanner', 'Canon', 'imageFORMULA DR-C225 II', 0);

INSERT INTO it_assets.computers (inventory_no, serial_no, hostname, model_id, location_id, purchase_date, purchase_price, status) VALUES
    ('INV-PC-001', 'SN-LEN-9001', 'ws-it-01.corp.local', 1, 1, DATE '2024-02-15', 48500.00, 'in_use'),
    ('INV-PC-002', 'SN-DEL-9002', 'ws-acc-01.corp.local', 2, 3, DATE '2023-06-10', 34200.00, 'in_use'),
    ('INV-PC-003', 'SN-HP-9003', 'ws-eng-01.corp.local', 3, 4, DATE '2023-09-20', 52000.00, 'in_use'),
    ('INV-PC-004', 'SN-LEN-9004', 'ws-log-01.corp.local', 1, 5, DATE '2024-05-12', 49000.00, 'in_use'),
    ('INV-PC-005', 'SN-HP-9005', 'ws-eng-02.corp.local', 3, 1, DATE '2022-11-05', 46800.00, 'in_repair'),
    ('INV-PC-006', 'SN-DEL-9006', 'ws-stk-01.corp.local', 2, 2, DATE '2025-01-20', 36500.00, 'in_stock'),
    ('INV-PC-007', 'SN-SRV-9007', 'srv-main-01.corp.local', 4, 1, DATE '2022-03-14', 145000.00, 'in_use'),
    ('INV-PC-008', 'SN-DEL-9008', 'ws-old-08.corp.local', 2, 2, DATE '2019-04-10', 21000.00, 'written_off');

INSERT INTO it_assets.hardware_specs (computer_id, cpu_model, ram_gb, storage_gb, storage_type, os_name, ip_address, mac_address) VALUES
    (1, 'Intel Core i7-1365U', 32, 1024, 'NVMe', 'Windows 11 Pro', '10.10.1.11', '00:1A:2B:3C:4D:01'),
    (2, 'Intel Core i5-13500', 16, 512, 'NVMe', 'Windows 11 Pro', '10.10.2.21', '00:1A:2B:3C:4D:02'),
    (3, 'Intel Core i7-13700', 64, 2048, 'NVMe', 'Windows 11 Pro', '10.10.3.31', '00:1A:2B:3C:4D:03'),
    (4, 'Intel Core i7-1365U', 16, 512, 'NVMe', 'Windows 11 Pro', '10.10.4.41', '00:1A:2B:3C:4D:04'),
    (5, 'Intel Core i7-12700', 32, 1024, 'SSD', 'Windows 10 Pro', '10.10.3.32', '00:1A:2B:3C:4D:05'),
    (6, 'Intel Core i5-13500', 16, 512, 'NVMe', 'Windows 11 Pro', '10.10.0.50', '00:1A:2B:3C:4D:06'),
    (7, 'Intel Xeon Silver 4314', 128, 4096, 'NVMe', 'Ubuntu Server 24.04 LTS', '10.10.1.2', '00:1A:2B:3C:4D:07'),
    (8, 'Intel Core i5-8500', 8, 256, 'HDD', 'Windows 10 Pro', NULL, '00:1A:2B:3C:4D:08');

INSERT INTO it_assets.peripherals (inventory_no, serial_no, model_id, computer_id, location_id, purchase_date, purchase_price, status) VALUES
    ('INV-PR-001', 'SN-MON-5001', 5, 1, 1, DATE '2024-02-15', 9800.00, 'in_use'),
    ('INV-PR-002', 'SN-MON-5002', 5, 2, 3, DATE '2023-06-10', 9500.00, 'in_use'),
    ('INV-PR-003', 'SN-MON-5003', 6, 3, 4, DATE '2023-09-20', 16400.00, 'in_use'),
    ('INV-PR-004', 'SN-MON-5004', 6, 3, 4, DATE '2023-09-20', 16400.00, 'in_use'),
    ('INV-PR-005', 'SN-PRN-5005', 7, NULL, 3, DATE '2023-07-01', 12300.00, 'in_use'),
    ('INV-PR-006', 'SN-UPS-5006', 8, 7, 1, DATE '2022-03-14', 11200.00, 'in_use'),
    ('INV-PR-007', 'SN-MON-5007', 5, NULL, 2, DATE '2025-01-20', 9900.00, 'in_stock'),
    ('INV-PR-008', 'SN-PRN-5008', 7, NULL, 1, DATE '2022-08-18', 11800.00, 'in_repair');

INSERT INTO it_assets.equipment_assignments (computer_id, employee_id, assigned_at, returned_at, notes) VALUES
    (1, 1, TIMESTAMPTZ '2024-02-16 10:00:00+02', NULL, 'Primary workstation for lead sysadmin'),
    (2, 3, TIMESTAMPTZ '2023-06-12 09:30:00+03', NULL, 'Accounting workstation'),
    (3, 4, TIMESTAMPTZ '2023-09-21 11:15:00+03', NULL, 'CAD engineering workstation'),
    (4, 8, TIMESTAMPTZ '2024-05-14 10:00:00+03', TIMESTAMPTZ '2025-02-28 17:45:00+02', 'Assigned to logistics; returned upon offboarding'),
    (4, 5, TIMESTAMPTZ '2025-03-03 09:15:00+02', NULL, 'Reassigned after OS wipe and diagnostics'),
    (5, 6, TIMESTAMPTZ '2023-01-15 14:00:00+02', NULL, 'Temporarily transferred to IT service bench');

INSERT INTO it_assets.maintenance_records (computer_id, peripheral_id, technician_id, service_type, performed_at, description, cost) VALUES
    (1, NULL, 2, 'upgrade', TIMESTAMPTZ '2024-11-10 15:20:00+02', 'Installed additional 16 GB DDR5 RAM module', 3200.00),
    (3, NULL, 1, 'upgrade', TIMESTAMPTZ '2025-01-18 12:00:00+02', 'Upgraded RAM to 64 GB and added 2 TB NVMe drive', 7850.00),
    (5, NULL, 2, 'diagnostics', TIMESTAMPTZ '2025-02-10 10:30:00+02', 'Cooling system check and SSD SMART health inspection', 0.00),
    (5, NULL, 1, 'repair', TIMESTAMPTZ '2025-02-25 16:40:00+02', 'Replaced power supply unit and CPU thermal paste', 2950.00),
    (7, NULL, 1, 'preventive', TIMESTAMPTZ '2025-03-01 08:30:00+02', 'Scheduled dust cleaning and RAID array verification', 450.00),
    (NULL, 8, 2, 'repair', TIMESTAMPTZ '2025-03-05 14:10:00+02', 'Replaced printer fuser film and pickup rollers', 1850.00),
    (8, NULL, 1, 'diagnostics', TIMESTAMPTZ '2024-12-20 11:00:00+02', 'Motherboard fault inspection prior to write-off', 0.00);

INSERT INTO it_assets.equipment_audit_log (computer_id, old_status, new_status, changed_by, changed_at) VALUES
    (4, 'in_use', 'in_stock', 'postgres', TIMESTAMPTZ '2025-02-28 17:46:00+02'),
    (4, 'in_stock', 'in_use', 'postgres', TIMESTAMPTZ '2025-03-03 09:16:00+02'),
    (8, 'in_repair', 'written_off', 'postgres', TIMESTAMPTZ '2024-12-22 16:00:00+02');