SET search_path TO it_assets, public;

CREATE OR REPLACE FUNCTION it_assets.fn_get_computer_total_cost(p_computer_id integer)
RETURNS numeric(12,2)
LANGUAGE sql
STABLE
AS $$
    SELECT c.purchase_price
           + COALESCE((SELECT SUM(m.cost) FROM it_assets.maintenance_records AS m WHERE m.computer_id = c.id), 0.00)
           + COALESCE((SELECT SUM(p.purchase_price) FROM it_assets.peripherals AS p WHERE p.computer_id = c.id), 0.00)
    FROM it_assets.computers AS c
    WHERE c.id = p_computer_id;
$$;

CREATE OR REPLACE FUNCTION it_assets.fn_assign_computer(
    p_computer_id integer,
    p_employee_id integer,
    p_notes text DEFAULT NULL
)
RETURNS integer
LANGUAGE plpgsql
VOLATILE
AS $$
DECLARE
    v_comp_status varchar(20);
    v_emp_active boolean;
    v_assignment_id integer;
BEGIN
    SELECT status INTO v_comp_status
    FROM it_assets.computers
    WHERE id = p_computer_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Computer with id % does not exist', p_computer_id;
    END IF;

    IF v_comp_status <> 'in_stock' THEN
        RAISE EXCEPTION 'Computer % cannot be assigned because its status is %', p_computer_id, v_comp_status;
    END IF;

    SELECT is_active INTO v_emp_active
    FROM it_assets.employees
    WHERE id = p_employee_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Employee with id % does not exist', p_employee_id;
    END IF;

    IF NOT v_emp_active THEN
        RAISE EXCEPTION 'Employee % is inactive and cannot receive equipment', p_employee_id;
    END IF;

    INSERT INTO it_assets.equipment_assignments (computer_id, employee_id, notes)
    VALUES (p_computer_id, p_employee_id, p_notes)
    RETURNING id INTO v_assignment_id;

    UPDATE it_assets.computers
    SET status = 'in_use'
    WHERE id = p_computer_id;

    RETURN v_assignment_id;
END;
$$;

CREATE OR REPLACE PROCEDURE it_assets.sp_return_computer(
    IN p_computer_id integer,
    IN p_target_status varchar(20),
    OUT p_closed_assignments integer
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_target_status NOT IN ('in_stock', 'in_repair') THEN
        RAISE EXCEPTION 'Invalid target status on return: %. Allowed: in_stock, in_repair', p_target_status;
    END IF;

    UPDATE it_assets.equipment_assignments
    SET returned_at = clock_timestamp()
    WHERE computer_id = p_computer_id
      AND returned_at IS NULL;

    GET DIAGNOSTICS p_closed_assignments = ROW_COUNT;

    IF p_closed_assignments = 0 THEN
        RAISE EXCEPTION 'Computer % has no active assignment to close', p_computer_id;
    END IF;

    UPDATE it_assets.computers
    SET status = p_target_status
    WHERE id = p_computer_id;
END;
$$;

CREATE OR REPLACE FUNCTION it_assets.trg_fn_guard_computer_status()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF OLD.status = 'written_off' AND NEW.status <> 'written_off' THEN
        RAISE EXCEPTION 'Cannot change status of written-off computer %', OLD.id;
    END IF;

    IF NEW.status = 'written_off' AND EXISTS (
        SELECT 1
        FROM it_assets.equipment_assignments AS ea
        WHERE ea.computer_id = OLD.id
          AND ea.returned_at IS NULL
    ) THEN
        RAISE EXCEPTION 'Cannot write off computer % while it is actively assigned to an employee', OLD.id;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_computers_status_guard ON it_assets.computers;
CREATE TRIGGER trg_computers_status_guard
BEFORE UPDATE OF status ON it_assets.computers
FOR EACH ROW
EXECUTE FUNCTION it_assets.trg_fn_guard_computer_status();

CREATE OR REPLACE FUNCTION it_assets.trg_fn_audit_computer_status()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = it_assets, public
AS $$
BEGIN
    INSERT INTO it_assets.equipment_audit_log (computer_id, old_status, new_status, changed_by, changed_at)
    VALUES (NEW.id, OLD.status, NEW.status, current_user, clock_timestamp());
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_computers_status_audit ON it_assets.computers;
CREATE TRIGGER trg_computers_status_audit
AFTER UPDATE OF status ON it_assets.computers
FOR EACH ROW
WHEN (OLD.status IS DISTINCT FROM NEW.status)
EXECUTE FUNCTION it_assets.trg_fn_audit_computer_status();

CREATE OR REPLACE FUNCTION it_assets.trg_fn_validate_maintenance_tech()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_is_it boolean;
    v_is_active boolean;
BEGIN
    SELECT is_it_staff, is_active
    INTO v_is_it, v_is_active
    FROM it_assets.employees
    WHERE id = NEW.technician_id;

    IF NOT FOUND OR NOT v_is_it OR NOT v_is_active THEN
        RAISE EXCEPTION 'Employee % is not an active IT staff member and cannot perform maintenance', NEW.technician_id;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_maintenance_technician_check ON it_assets.maintenance_records;
CREATE TRIGGER trg_maintenance_technician_check
BEFORE INSERT OR UPDATE OF technician_id ON it_assets.maintenance_records
FOR EACH ROW
EXECUTE FUNCTION it_assets.trg_fn_validate_maintenance_tech();

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'it_specialist') THEN
        CREATE ROLE it_specialist LOGIN PASSWORD 'it_spec_local';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'dept_auditor') THEN
        CREATE ROLE dept_auditor LOGIN PASSWORD 'auditor_local';
    END IF;
END;
$$;

REVOKE ALL ON SCHEMA it_assets FROM PUBLIC, it_specialist, dept_auditor;
REVOKE ALL ON ALL TABLES IN SCHEMA it_assets FROM PUBLIC, it_specialist, dept_auditor;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA it_assets FROM PUBLIC, it_specialist, dept_auditor;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA it_assets FROM PUBLIC, it_specialist, dept_auditor;

GRANT USAGE ON SCHEMA it_assets TO dept_auditor;
GRANT SELECT ON ALL TABLES IN SCHEMA it_assets TO dept_auditor;
GRANT EXECUTE ON FUNCTION it_assets.fn_get_computer_total_cost(integer) TO dept_auditor;

GRANT USAGE ON SCHEMA it_assets TO it_specialist;
GRANT SELECT ON ALL TABLES IN SCHEMA it_assets TO it_specialist;
GRANT INSERT, UPDATE ON
    it_assets.computers,
    it_assets.hardware_specs,
    it_assets.peripherals,
    it_assets.equipment_assignments,
    it_assets.maintenance_records
TO it_specialist;
GRANT DELETE ON it_assets.peripherals TO it_specialist;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA it_assets TO it_specialist;
GRANT EXECUTE ON FUNCTION
    it_assets.fn_get_computer_total_cost(integer),
    it_assets.fn_assign_computer(integer, integer, text)
TO it_specialist;
GRANT EXECUTE ON PROCEDURE
    it_assets.sp_return_computer(integer, varchar, integer)
TO it_specialist;