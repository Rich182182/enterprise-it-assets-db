DROP SCHEMA IF EXISTS it_assets CASCADE;
CREATE SCHEMA it_assets;
SET search_path TO it_assets, public;

CREATE TABLE it_assets.departments (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    dept_code varchar(20) NOT NULL UNIQUE,
    dept_name varchar(120) NOT NULL UNIQUE CHECK (btrim(dept_name) <> ''),
    cost_center varchar(30) NOT NULL CHECK (btrim(cost_center) <> '')
);

CREATE TABLE it_assets.locations (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    building varchar(50) NOT NULL CHECK (btrim(building) <> ''),
    floor_num smallint NOT NULL CHECK (floor_num BETWEEN -2 AND 50),
    room_number varchar(20) NOT NULL CHECK (btrim(room_number) <> ''),
    CONSTRAINT locations_building_room_uq UNIQUE (building, room_number)
);

CREATE TABLE it_assets.employees (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    employee_code varchar(20) NOT NULL UNIQUE,
    full_name varchar(150) NOT NULL CHECK (btrim(full_name) <> ''),
    position_title varchar(100) NOT NULL CHECK (btrim(position_title) <> ''),
    email varchar(120) NOT NULL UNIQUE CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'),
    department_id integer NOT NULL REFERENCES it_assets.departments(id) ON DELETE RESTRICT,
    is_it_staff boolean NOT NULL DEFAULT false,
    is_active boolean NOT NULL DEFAULT true
);

CREATE TABLE it_assets.equipment_models (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    category varchar(30) NOT NULL CHECK (category IN ('desktop', 'laptop', 'server', 'monitor', 'printer', 'scanner', 'ups', 'network')),
    manufacturer varchar(80) NOT NULL CHECK (btrim(manufacturer) <> ''),
    model_name varchar(100) NOT NULL CHECK (btrim(model_name) <> ''),
    warranty_months smallint NOT NULL DEFAULT 24 CHECK (warranty_months >= 0 AND warranty_months <= 120),
    CONSTRAINT equipment_models_mfg_model_uq UNIQUE (manufacturer, model_name)
);

CREATE TABLE it_assets.computers (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    inventory_no varchar(30) NOT NULL UNIQUE CHECK (btrim(inventory_no) <> ''),
    serial_no varchar(60) NOT NULL UNIQUE CHECK (btrim(serial_no) <> ''),
    hostname varchar(64) NOT NULL UNIQUE CHECK (btrim(hostname) <> ''),
    model_id integer NOT NULL REFERENCES it_assets.equipment_models(id) ON DELETE RESTRICT,
    location_id integer NOT NULL REFERENCES it_assets.locations(id) ON DELETE RESTRICT,
    purchase_date date NOT NULL CHECK (purchase_date >= DATE '2010-01-01' AND purchase_date <= CURRENT_DATE),
    purchase_price numeric(12,2) NOT NULL CHECK (purchase_price >= 0),
    status varchar(20) NOT NULL DEFAULT 'in_stock' CHECK (status IN ('in_stock', 'in_use', 'in_repair', 'written_off'))
);

CREATE TABLE it_assets.hardware_specs (
    computer_id integer PRIMARY KEY REFERENCES it_assets.computers(id) ON DELETE CASCADE,
    cpu_model varchar(100) NOT NULL CHECK (btrim(cpu_model) <> ''),
    ram_gb smallint NOT NULL CHECK (ram_gb > 0 AND ram_gb <= 4096),
    storage_gb integer NOT NULL CHECK (storage_gb > 0),
    storage_type varchar(20) NOT NULL CHECK (storage_type IN ('SSD', 'NVMe', 'HDD', 'Hybrid')),
    os_name varchar(80) NOT NULL CHECK (btrim(os_name) <> ''),
    ip_address inet UNIQUE,
    mac_address macaddr UNIQUE
);

CREATE TABLE it_assets.peripherals (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    inventory_no varchar(30) NOT NULL UNIQUE CHECK (btrim(inventory_no) <> ''),
    serial_no varchar(60) NOT NULL UNIQUE CHECK (btrim(serial_no) <> ''),
    model_id integer NOT NULL REFERENCES it_assets.equipment_models(id) ON DELETE RESTRICT,
    computer_id integer REFERENCES it_assets.computers(id) ON DELETE SET NULL,
    location_id integer NOT NULL REFERENCES it_assets.locations(id) ON DELETE RESTRICT,
    purchase_date date NOT NULL CHECK (purchase_date >= DATE '2010-01-01' AND purchase_date <= CURRENT_DATE),
    purchase_price numeric(12,2) NOT NULL CHECK (purchase_price >= 0),
    status varchar(20) NOT NULL DEFAULT 'in_stock' CHECK (status IN ('in_stock', 'in_use', 'in_repair', 'written_off'))
);

CREATE TABLE it_assets.equipment_assignments (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    computer_id integer NOT NULL REFERENCES it_assets.computers(id) ON DELETE RESTRICT,
    employee_id integer NOT NULL REFERENCES it_assets.employees(id) ON DELETE RESTRICT,
    assigned_at timestamptz NOT NULL DEFAULT clock_timestamp(),
    returned_at timestamptz,
    notes text,
    CONSTRAINT assignments_dates_chk CHECK (returned_at IS NULL OR returned_at >= assigned_at)
);

CREATE UNIQUE INDEX uq_active_computer_assignment
    ON it_assets.equipment_assignments (computer_id)
    WHERE returned_at IS NULL;

CREATE TABLE it_assets.maintenance_records (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    computer_id integer REFERENCES it_assets.computers(id) ON DELETE RESTRICT,
    peripheral_id integer REFERENCES it_assets.peripherals(id) ON DELETE RESTRICT,
    technician_id integer NOT NULL REFERENCES it_assets.employees(id) ON DELETE RESTRICT,
    service_type varchar(30) NOT NULL CHECK (service_type IN ('preventive', 'repair', 'upgrade', 'diagnostics')),
    performed_at timestamptz NOT NULL DEFAULT clock_timestamp(),
    description text NOT NULL CHECK (btrim(description) <> ''),
    cost numeric(10,2) NOT NULL DEFAULT 0 CHECK (cost >= 0),
    CONSTRAINT maintenance_target_chk CHECK (
        (computer_id IS NOT NULL AND peripheral_id IS NULL)
        OR (computer_id IS NULL AND peripheral_id IS NOT NULL)
    )
);

CREATE TABLE it_assets.equipment_audit_log (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    computer_id integer NOT NULL REFERENCES it_assets.computers(id) ON DELETE RESTRICT,
    old_status varchar(20) NOT NULL,
    new_status varchar(20) NOT NULL,
    changed_by text NOT NULL DEFAULT current_user,
    changed_at timestamptz NOT NULL DEFAULT clock_timestamp()
);