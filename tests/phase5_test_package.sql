-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : phase5_test_package.sql (package: season_of, handle_new_fire, escalate_unanswered, report)
-- Run as  : shema_admin, connected to my PDB
-- ============================================================================
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 220
SPOOL results/phase5_package.txt
DECLARE
  v_pass PLS_INTEGER := 0;
  v_fail PLS_INTEGER := 0;
  v_sat    satellite.satellite_id%TYPE;
  v_alert  fire_alert.alert_id%TYPE;
  v_post   ranger_post.post_id%TYPE;
  v_n_pre  NUMBER;
  v_n_post NUMBER;
  v_esc    PLS_INTEGER;
  v_when   DATE := TO_DATE('2019-12-28 12:00', 'YYYY-MM-DD HH24:MI');
  v_when2  DATE := TO_DATE('2019-12-27 12:00', 'YYYY-MM-DD HH24:MI');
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

  -- season_of: boundaries between seasons
  check_eq('season: 1 Jan',        'SHORT DRY',  pkg_fire_mgmt.season_of(DATE '2025-01-01'));
  check_eq('season: 28 Feb',       'SHORT DRY',  pkg_fire_mgmt.season_of(DATE '2025-02-28'));
  check_eq('season: 1 Mar (edge)', 'LONG RAIN',  pkg_fire_mgmt.season_of(DATE '2025-03-01'));
  check_eq('season: 31 May',       'LONG RAIN',  pkg_fire_mgmt.season_of(DATE '2025-05-31'));
  check_eq('season: 1 Jun (edge)', 'LONG DRY',   pkg_fire_mgmt.season_of(DATE '2025-06-01'));
  check_eq('season: 31 Aug',       'LONG DRY',   pkg_fire_mgmt.season_of(DATE '2025-08-31'));
  check_eq('season: 1 Sep (edge)', 'SHORT RAIN', pkg_fire_mgmt.season_of(DATE '2025-09-01'));
  check_eq('season: 30 Nov',       'SHORT RAIN', pkg_fire_mgmt.season_of(DATE '2025-11-30'));
  check_eq('season: 1 Dec (edge)', 'SHORT DRY',  pkg_fire_mgmt.season_of(DATE '2025-12-01'));
  expect_error('season: NULL date', -20109, q'[DECLARE s VARCHAR2(20); BEGIN s := pkg_fire_mgmt.season_of(NULL); END;]');

  -- handle_new_fire: normal case, alert opened and nearest post sent as one unit
  add_det(v_when, 30.5000, 95, 60);
  v_post := NULL;
  pkg_fire_mgmt.handle_new_fire(v_when, v_sat, v_alert, v_post);
  check_eq('handle_new_fire: alert created',     '1',                   qv('SELECT COUNT(*) FROM fire_alert WHERE alert_id = ' || v_alert));
  check_eq('handle_new_fire: nearest post sent', 'Gatsibo Forest Post', qv('SELECT post_name FROM ranger_post WHERE post_id = ' || v_post));
  check_eq('handle_new_fire: alert DISPATCHED',  'DISPATCHED',          qv('SELECT status FROM fire_alert WHERE alert_id = ' || v_alert));

  -- handle_new_fire: failure part-way (unknown post) must leave NOTHING behind
  add_det(v_when2, 30.5000, 95, 60);
  SELECT COUNT(*) INTO v_n_pre FROM fire_alert;
  v_post := 999999;
  BEGIN
    pkg_fire_mgmt.handle_new_fire(v_when2, v_sat, v_alert, v_post);
    check_eq('handle_new_fire: unknown post should fail', 'error', 'no error');
  EXCEPTION WHEN OTHERS THEN
    check_eq('handle_new_fire: unknown post error code', '-20105', TO_CHAR(SQLCODE));
  END;
  SELECT COUNT(*) INTO v_n_post FROM fire_alert;
  check_eq('handle_new_fire: failed unit leaves the alert count unchanged', TO_CHAR(v_n_pre), TO_CHAR(v_n_post));
  check_eq('handle_new_fire: detection is unassigned again after the rollback', '1',
           qv(q'[SELECT COUNT(*) FROM hotspot_detection WHERE alert_id IS NULL AND acq_datetime = TO_DATE('2019-12-27 12:00','YYYY-MM-DD HH24:MI')]'));

  -- escalate_unanswered
  INSERT INTO fire_alert (alert_id, risk_level, status, opened_at) VALUES (900011, 'LOW',      'OPEN', SYSDATE - 10/24);
  INSERT INTO fire_alert (alert_id, risk_level, status, opened_at) VALUES (900012, 'CRITICAL', 'OPEN', SYSDATE - 10/24);
  pkg_fire_mgmt.escalate_unanswered(6, v_esc);
  check_eq('escalate: old unanswered LOW becomes MEDIUM', 'MEDIUM',   qv('SELECT risk_level FROM fire_alert WHERE alert_id = 900011'));
  check_eq('escalate: CRITICAL stays CRITICAL',           'CRITICAL', qv('SELECT risk_level FROM fire_alert WHERE alert_id = 900012'));
  check_eq('escalate: the test alert was counted',        'Y',        CASE WHEN v_esc >= 1 THEN 'Y' ELSE 'N' END);
  pkg_fire_mgmt.escalate_unanswered(24, v_esc);
  check_eq('escalate: 24 h threshold leaves a 10 h alert alone', 'MEDIUM', qv('SELECT risk_level FROM fire_alert WHERE alert_id = 900011'));
  expect_error('escalate: negative hours', -20109, q'[DECLARE n PLS_INTEGER; BEGIN pkg_fire_mgmt.escalate_unanswered(-1, n); END;]');

  -- report_top_districts prints a ranking; invalid input is refused
  DBMS_OUTPUT.PUT_LINE('--- Top 3 districts per season, 2025 ---');
  pkg_fire_mgmt.report_top_districts(2025, 3);
  expect_error('report: year out of range', -20109, q'[BEGIN pkg_fire_mgmt.report_top_districts(1800); END;]');
  DBMS_OUTPUT.PUT_LINE('------ ' || v_pass || ' passed, ' || v_fail || ' failed ------');
  ROLLBACK;
  sp_set_test_date(NULL);
END;
/
SPOOL OFF
