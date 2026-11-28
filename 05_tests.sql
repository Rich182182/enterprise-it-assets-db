\set QUIET on
SET search_path TO it_assets, public;
SET lc_messages = 'C';

CREATE TEMP TABLE verification_log (
    seq integer GENERATED ALWAYS AS IDENTITY,
    db_object varchar(34),
    test_case text,
    expected text,
    observed text,
    outcome varchar(8)
);

DO $$
BEGIN
    BEGIN
        PERFORM it_assets.fn_assign_computer(6, 8, 'Attempt to assign to inactive employee');
        INSERT INTO verification_log (db_object, test_case, expected, observed, outcome)
        VALUES ('fn_assign_computer()', 'Reject assignment to inactive employee', 'EXCEPTION [P0001]', '[00000] Assignment succeeded', 'FAILED');
    EXCEPTION WHEN raise_exception THEN
        INSERT INTO verification_log (db_object, test_case, expected, observed, outcome)
        VALUES ('fn_assign_computer()', 'Reject assignment to inactive employee', 'EXCEPTION [P0001]', '[' || SQLSTATE || '] ' || SQLERRM, 'PASSED');
    END;
END;
$$;

DO $$
DECLARE
    v_assignment_id integer;
    v_status varchar(20);
BEGIN
    v_assignment_id := it_assets.fn_assign_computer(6, 7, 'Assigned spare desktop to HR Manager');
    SELECT status INTO v_status FROM it_assets.computers WHERE id = 6;
    INSERT INTO verification_log (db_object, test_case, expected, observed, outcome)
    VALUES (
        'fn_assign_computer()',
        'Assign available computer to active employee',
        'status = in_use',
        'assignment_id = ' || v_assignment_id || '; status = ' || v_status,
        CASE WHEN v_assignment_id IS NOT NULL AND v_status = 'in_use' THEN 'PASSED' ELSE 'FAILED' END
    );
END;
$$;

DO $$
BEGIN
    BEGIN
        INSERT INTO it_assets.equipment_assignments (computer_id, employee_id, notes)
        VALUES (6, 2, 'Duplicate active assignment attempt');
        INSERT INTO verification_log (db_object, test_case, expected, observed, outcome)
        VALUES ('uq_active_computer_assignment', 'Block duplicate active computer assignment', 'EXCEPTION [23505]', '[00000] Duplicate row inserted', 'FAILED');
    EXCEPTION WHEN unique_violation THEN
        INSERT INTO verification_log (db_object, test_case, expected, observed, outcome)
        VALUES ('uq_active_computer_assignment', 'Block duplicate active computer assignment', 'EXCEPTION [23505]', '[' || SQLSTATE || '] ' || SQLERRM, 'PASSED');
    END;
END;
$$;

DO $$
BEGIN
    BEGIN
        UPDATE it_assets.computers
        SET status = 'written_off'
        WHERE id = 6;
        INSERT INTO verification_log (db_object, test_case, expected, observed, outcome)
        VALUES ('trg_computers_status_guard', 'Prevent write-off of actively assigned computer', 'EXCEPTION [P0001]', '[00000] Status changed to written_off', 'FAILED');
    EXCEPTION WHEN raise_exception THEN
        INSERT INTO verification_log (db_object, test_case, expected, observed, outcome)
        VALUES ('trg_computers_status_guard', 'Prevent write-off of actively assigned computer', 'EXCEPTION [P0001]', '[' || SQLSTATE || '] ' || SQLERRM, 'PASSED');
    END;
END;
$$;

DO $$
DECLARE
    v_closed integer;
    v_status varchar(20);
BEGIN
    CALL it_assets.sp_return_computer(6, 'in_stock', v_closed);
    SELECT status INTO v_status FROM it_assets.computers WHERE id = 6;
    INSERT INTO verification_log (db_object, test_case, expected, observed, outcome)
    VALUES (
        'sp_return_computer()',
        'Return assigned computer to stock',
        'closed_rows = 1; status = in_stock',
        'closed_rows = ' || v_closed || '; status = ' || v_status,
        CASE WHEN v_closed = 1 AND v_status = 'in_stock' THEN 'PASSED' ELSE 'FAILED' END
    );
END;
$$;

DO $$
DECLARE
    v_closed integer;
BEGIN
    BEGIN
        CALL it_assets.sp_return_computer(6, 'in_stock', v_closed);
        INSERT INTO verification_log (db_object, test_case, expected, observed, outcome)
        VALUES ('sp_return_computer()', 'Reject return when no active assignment exists', 'EXCEPTION [P0001]', '[00000] Return succeeded', 'FAILED');
    EXCEPTION WHEN raise_exception THEN
        INSERT INTO verification_log (db_object, test_case, expected, observed, outcome)
        VALUES ('sp_return_computer()', 'Reject return when no active assignment exists', 'EXCEPTION [P0001]', '[' || SQLSTATE || '] ' || SQLERRM, 'PASSED');
    END;
END;
$$;

DO $$
BEGIN
    BEGIN
        UPDATE it_assets.computers
        SET status = 'in_stock'
        WHERE id = 8;
        INSERT INTO verification_log (db_object, test_case, expected, observed, outcome)
        VALUES ('trg_computers_status_guard', 'Forbid status change of written-off computer', 'EXCEPTION [P0001]', '[00000] Status changed to in_stock', 'FAILED');
    EXCEPTION WHEN raise_exception THEN
        INSERT INTO verification_log (db_object, test_case, expected, observed, outcome)
        VALUES ('trg_computers_status_guard', 'Forbid status change of written-off computer', 'EXCEPTION [P0001]', '[' || SQLSTATE || '] ' || SQLERRM, 'PASSED');
    END;
END;
$$;

DO $$
BEGIN
    BEGIN
        INSERT INTO it_assets.maintenance_records (computer_id, technician_id, service_type, description, cost)
        VALUES (2, 3, 'repair', 'Unauthorized repair attempt by accountant', 500.00);
        INSERT INTO verification_log (db_object, test_case, expected, observed, outcome)
        VALUES ('trg_maintenance_technician_check', 'Reject maintenance logged by non-IT employee', 'EXCEPTION [P0001]', '[00000] Maintenance row inserted', 'FAILED');
    EXCEPTION WHEN raise_exception THEN
        INSERT INTO verification_log (db_object, test_case, expected, observed, outcome)
        VALUES ('trg_maintenance_technician_check', 'Reject maintenance logged by non-IT employee', 'EXCEPTION [P0001]', '[' || SQLSTATE || '] ' || SQLERRM, 'PASSED');
    END;
END;
$$;

DO $$
BEGIN
    BEGIN
        INSERT INTO it_assets.maintenance_records (computer_id, peripheral_id, technician_id, service_type, description, cost)
        VALUES (2, 1, 1, 'repair', 'Invalid dual target record', 300.00);
        INSERT INTO verification_log (db_object, test_case, expected, observed, outcome)
        VALUES ('maintenance_target_chk', 'Enforce single target XOR rule in maintenance', 'EXCEPTION [23514]', '[00000] Dual target inserted', 'FAILED');
    EXCEPTION WHEN check_violation THEN
        INSERT INTO verification_log (db_object, test_case, expected, observed, outcome)
        VALUES ('maintenance_target_chk', 'Enforce single target XOR rule in maintenance', 'EXCEPTION [23514]', '[' || SQLSTATE || '] ' || SQLERRM, 'PASSED');
    END;
END;
$$;

DO $$
BEGIN
    BEGIN
        DELETE FROM it_assets.computers
        WHERE id = 1;
        INSERT INTO verification_log (db_object, test_case, expected, observed, outcome)
        VALUES ('fk_assignments_computer (RESTRICT)', 'Prevent deletion of computer with history', 'EXCEPTION [23001]', '[00000] Row deleted', 'FAILED');
    EXCEPTION WHEN restrict_violation THEN
        INSERT INTO verification_log (db_object, test_case, expected, observed, outcome)
        VALUES ('fk_assignments_computer (RESTRICT)', 'Prevent deletion of computer with history', 'EXCEPTION [23001]', '[' || SQLSTATE || '] ' || SQLERRM, 'PASSED');
    END;
END;
$$;

BEGIN;
UPDATE it_assets.computers
SET status = 'in_repair'
WHERE id = 2;
ROLLBACK;

DO $$
DECLARE
    v_status varchar(20);
    v_audit_cnt integer;
BEGIN
    SELECT status INTO v_status FROM it_assets.computers WHERE id = 2;
    SELECT COUNT(*) INTO v_audit_cnt FROM it_assets.equipment_audit_log WHERE computer_id = 2;
    INSERT INTO verification_log (db_object, test_case, expected, observed, outcome)
    VALUES (
        'Transaction / ROLLBACK',
        'Verify atomic rollback of status and audit row',
        'status = in_use; audit_rows = 0',
        'status = ' || v_status || '; audit_rows = ' || v_audit_cnt,
        CASE WHEN v_status = 'in_use' AND v_audit_cnt = 0 THEN 'PASSED' ELSE 'FAILED' END
    );
END;
$$;

SET ROLE dept_auditor;
DO $$
BEGIN
    BEGIN
        INSERT INTO it_assets.departments (dept_code, dept_name, cost_center)
        VALUES ('TST-99', 'Unauthorized Department', 'CC-999');
        PERFORM set_config('app.t12', '[00000] Insert succeeded', false);
    EXCEPTION WHEN insufficient_privilege THEN
        PERFORM set_config('app.t12', '[' || SQLSTATE || '] ' || SQLERRM, false);
    END;
END;
$$;
RESET ROLE;

INSERT INTO verification_log (db_object, test_case, expected, observed, outcome)
VALUES (
    'RBAC: role dept_auditor',
    'Deny INSERT privilege on departments table',
    'EXCEPTION [42501]',
    current_setting('app.t12'),
    CASE WHEN current_setting('app.t12') LIKE '[42501]%' THEN 'PASSED' ELSE 'FAILED' END
);

SET ROLE it_specialist;
DO $$
BEGIN
    BEGIN
        DELETE FROM it_assets.equipment_audit_log
        WHERE id = 1;
        PERFORM set_config('app.t13', '[00000] Delete succeeded', false);
    EXCEPTION WHEN insufficient_privilege THEN
        PERFORM set_config('app.t13', '[' || SQLSTATE || '] ' || SQLERRM, false);
    END;
END;
$$;
RESET ROLE;

INSERT INTO verification_log (db_object, test_case, expected, observed, outcome)
VALUES (
    'RBAC: role it_specialist',
    'Deny DELETE privilege on equipment_audit_log',
    'EXCEPTION [42501]',
    current_setting('app.t13'),
    CASE WHEN current_setting('app.t13') LIKE '[42501]%' THEN 'PASSED' ELSE 'FAILED' END
);

DO $$
DECLARE
    v_transitions text;
BEGIN
    SELECT STRING_AGG(old_status || ' -> ' || new_status, ', ' ORDER BY id)
    INTO v_transitions
    FROM (
        SELECT id, old_status, new_status
        FROM it_assets.equipment_audit_log
        WHERE computer_id = 6
        ORDER BY id DESC
        LIMIT 2
    ) AS last_two;

    INSERT INTO verification_log (db_object, test_case, expected, observed, outcome)
    VALUES (
        'trg_computers_status_audit',
        'Log status transitions automatically after update',
        'in_stock -> in_use, in_use -> in_stock',
        COALESCE(v_transitions, 'none'),
        CASE WHEN v_transitions = 'in_stock -> in_use, in_use -> in_stock' THEN 'PASSED' ELSE 'FAILED' END
    );
END;
$$;

\pset format unaligned
\pset tuples_only on
\set QUIET off

SELECT
    '===[ TEST ' || LPAD(seq::text, 2, '0') || ' ]================================================================' || E'\n' ||
    RPAD('Object', 10)   || ' | ' || db_object || E'\n' ||
    RPAD('Scenario', 10) || ' | ' || test_case || E'\n' ||
    RPAD('Expected', 10) || ' | ' || expected  || E'\n' ||
    RPAD('Observed', 10) || ' | ' || observed  || E'\n' ||
    RPAD('Status', 10)   || ' | ' || outcome
FROM verification_log
ORDER BY seq;

SELECT
    '==============================================================================' || E'\n' ||
    'SUMMARY    | Total: ' || COUNT(*) ||
    ' | Passed: ' || COUNT(*) FILTER (WHERE outcome = 'PASSED') ||
    ' | Failed: ' || COUNT(*) FILTER (WHERE outcome = 'FAILED') ||
    ' | Verdict: ' || CASE WHEN COUNT(*) FILTER (WHERE outcome = 'FAILED') = 0 THEN 'ALL PASSED' ELSE 'FAILED' END || E'\n' ||
    '=============================================================================='
FROM verification_log;

\pset format aligned
\pset tuples_only off