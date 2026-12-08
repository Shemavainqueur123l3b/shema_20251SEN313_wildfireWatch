-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : phase5_test_transactions.sql (COMMIT, ROLLBACK and SAVEPOINT: a failed unit leaves the data unchanged)
-- Run as  : shema_admin, connected to my PDB
-- ============================================================================
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 220
SPOOL results/phase5_transactions.txt
DECLARE
  v_pass PLS_INTEGER := 0;
  v_fail PLS_INTEGER := 0;
  v_sat    satellite.satellite_id%TYPE;
  v_alert  fire_alert.alert_id%TYPE;
  v_post   ranger_post.post_id%TYPE := 99999;   -- a post that does not exist: the second step fails
  v_resp   alert_response.response_id%TYPE;
  v_when   DATE := TO_DATE('2019-12-26 12:00', 'YYYY-MM-DD HH24:MI');
  v_alerts_before NUMBER;
  v_resp_before   NUMBER;
  PROCEDURE check_eq (p_name VARCHAR2, p_expected VARCHAR2, p_actual VARCHAR2) IS
  BEGIN
    IF p_expected = p_actual OR (p_expected IS NULL AND p_actual IS NULL) THEN
      v_pass := v_pass + 1;
      DBMS_OUTPUT.PUT_LINE('PASS | ' || p_name || ' | expected=' || NVL(p_expected, 'NULL') || ' | actual=' || NVL(p_actual, 'NULL'));
    ELSE
      v_fail := v_fail + 1;
      DBMS_OUTPUT.PUT_LINE('FAIL | ' || p_name || ' | expected=' || NVL(p_expected, 'NULL') || ' | actual=' || NVL(p_actual, 'NULL'));
    END IF;
  END;
  -- Runs a PL/SQL block that must raise the given error number
  PROCEDURE expect_error (p_name VARCHAR2, p_code PLS_INTEGER, p_block VARCHAR2) IS
  BEGIN
    EXECUTE IMMEDIATE p_block;
    v_fail := v_fail + 1;
    DBMS_OUTPUT.PUT_LINE('FAIL | ' || p_name || ' | expected error ' || p_code || ' | actual=no error');
  EXCEPTION WHEN OTHERS THEN
    IF SQLCODE = p_code THEN
      v_pass := v_pass + 1;
      DBMS_OUTPUT.PUT_LINE('PASS | ' || p_name || ' | expected error ' || p_code || ' | actual=' || SUBSTR(SQLERRM, 1, 110));
    ELSE
      v_fail := v_fail + 1;
      DBMS_OUTPUT.PUT_LINE('FAIL | ' || p_name || ' | expected error ' || p_code || ' | actual=' || SUBSTR(SQLERRM, 1, 110));
    END IF;
  END;
  -- Runs a query that returns one value and gives it back as text (PL/SQL cannot take a subquery as an argument)
  FUNCTION qv (p_sql VARCHAR2) RETURN VARCHAR2 IS
    v VARCHAR2(4000);
  BEGIN
    EXECUTE IMMEDIATE p_sql INTO v;
    RETURN v;
  END;
  PROCEDURE add_det (p_when DATE, p_lon NUMBER, p_conf NUMBER, p_frp NUMBER, p_lat NUMBER DEFAULT -1.5) IS
  BEGIN
    INSERT INTO hotspot_detection (batch_id, satellite_id, type_code, latitude, longitude, acq_datetime,
                                   brightness_k, bright_t31_k, scan_km, track_km, frp_mw, confidence, day_night)
    VALUES ((SELECT MIN(batch_id) FROM import_batch), (SELECT MIN(satellite_id) FROM satellite), 0, p_lat, p_lon, p_when,
            330, 300, 1, 1, p_frp, p_conf, 'D');
  END;
BEGIN
  sp_set_test_date('2026-12-12');
  SELECT MIN(satellite_id) INTO v_sat FROM satellite;
  add_det(v_when, 30.5000, 95, 60);
  SELECT COUNT(*) INTO v_alerts_before FROM fire_alert;
  SELECT COUNT(*) INTO v_resp_before   FROM alert_response;

  -- A unit of work done by hand: step 1 works, step 2 fails, ROLLBACK TO SAVEPOINT undoes step 1 as well
  SAVEPOINT before_unit;
  sp_open_alert(v_when, v_sat, v_alert);
  check_eq('step 1 worked: the alert exists inside the unit', '1', qv('SELECT COUNT(*) FROM fire_alert WHERE alert_id = ' || v_alert));
  BEGIN
    sp_assign_post(v_alert, v_post, v_resp);
  EXCEPTION WHEN OTHERS THEN
    check_eq('step 2 failed with an unknown post', '-20105', TO_CHAR(SQLCODE));
    ROLLBACK TO SAVEPOINT before_unit;
  END;

  check_eq('after rollback: alert count unchanged',    TO_CHAR(v_alerts_before), qv('SELECT COUNT(*) FROM fire_alert'));
  check_eq('after rollback: response count unchanged', TO_CHAR(v_resp_before),   qv('SELECT COUNT(*) FROM alert_response'));
  check_eq('after rollback: detection has no alert again', '1',
           qv(q'[SELECT COUNT(*) FROM hotspot_detection WHERE alert_id IS NULL AND acq_datetime = TO_DATE('2019-12-26 12:00','YYYY-MM-DD HH24:MI')]'));

  -- Where COMMIT belongs: the procedures never commit. The program that calls them commits once the whole unit worked.
  -- This test ends with ROLLBACK so that your real data is not changed.
  DBMS_OUTPUT.PUT_LINE('------ ' || v_pass || ' passed, ' || v_fail || ' failed ------');
  ROLLBACK;
  sp_set_test_date(NULL);
END;
/
SPOOL OFF
