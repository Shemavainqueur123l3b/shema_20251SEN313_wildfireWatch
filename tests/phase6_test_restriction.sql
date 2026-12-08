-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda
-- Script  : phase6_test_restriction.sql
-- ============================================================================
SET SERVEROUTPUT ON

-- 1. Normal-weekday test uses the context override and is independent of the real system date.
BEGIN
  sp_set_test_date('2026-12-07');
END;
/
SELECT fn_is_mutation_restricted FROM dual;

-- Expected DENIED: 2026-12-07 is Monday.
BEGIN
  INSERT INTO fire_alert (risk_level, status, opened_at)
  VALUES ('LOW','OPEN',SYSDATE);
  DBMS_OUTPUT.PUT_LINE('FAIL: weekday INSERT was allowed');
EXCEPTION
  WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE(SQLERRM);
END;
/

-- 2. Weekend test.
BEGIN
  sp_set_test_date('2026-12-12');
END;
/
SELECT fn_is_mutation_restricted FROM dual;
SAVEPOINT weekend_test;
INSERT INTO fire_alert (risk_level, status, opened_at)
VALUES ('LOW','OPEN',SYSDATE);
ROLLBACK TO weekend_test;

-- 3. A temporary Saturday holiday proves the holiday rule independently of the weekday rule.
SAVEPOINT holiday_test;
INSERT INTO holidays (holiday_date, holiday_name)
VALUES (DATE '2026-12-12', 'Temporary Phase VI test holiday');
BEGIN
  sp_set_test_date('2026-12-12');
END;
/
SELECT fn_is_mutation_restricted FROM dual;

BEGIN
  INSERT INTO fire_alert (risk_level, status, opened_at)
  VALUES ('LOW','OPEN',SYSDATE);
  DBMS_OUTPUT.PUT_LINE('FAIL: holiday INSERT was allowed');
EXCEPTION
  WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE(SQLERRM);
END;
/
ROLLBACK TO holiday_test;

BEGIN
  sp_set_test_date(NULL);
END;
/
SELECT fn_upcoming_month_holidays FROM dual;
SELECT * FROM audit_log ORDER BY audit_id DESC FETCH FIRST 20 ROWS ONLY;
