-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : phase5_test_functions.sql (normal, edge and invalid tests for the 5 functions)
-- Run as  : shema_admin, connected to my PDB
-- ============================================================================
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 220
SPOOL results/phase5_functions.txt
DECLARE
  v_pass PLS_INTEGER := 0;
  v_fail PLS_INTEGER := 0;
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
  -- fn_calc_risk_level: normal, edges on the thresholds, invalid
  check_eq('risk: low fire',                    'LOW',      fn_calc_risk_level(10, 90));
  check_eq('risk: frp 19.99 just below medium', 'LOW',      fn_calc_risk_level(19.99, 90));
  check_eq('risk: frp 20 exactly (edge)',       'MEDIUM',   fn_calc_risk_level(20, 90));
  check_eq('risk: frp 50 exactly (edge)',       'HIGH',     fn_calc_risk_level(50, 10));
  check_eq('risk: frp 100 conf 80 (edge)',      'CRITICAL', fn_calc_risk_level(100, 80));
  check_eq('risk: frp 100 conf 79 (edge)',      'HIGH',     fn_calc_risk_level(100, 79));
  expect_error('risk: negative frp',   -20109, q'[DECLARE v VARCHAR2(20); BEGIN v := fn_calc_risk_level(-1, 50); END;]');
  expect_error('risk: confidence 101', -20109, q'[DECLARE v VARCHAR2(20); BEGIN v := fn_calc_risk_level(10, 101); END;]');
  expect_error('risk: NULL input',     -20109, q'[DECLARE v VARCHAR2(20); BEGIN v := fn_calc_risk_level(NULL, 50); END;]');

  -- fn_haversine_km
  check_eq('distance: same point is 0',              '0.000', TO_CHAR(fn_haversine_km(-1.95, 30.06, -1.95, 30.06), 'FM9990.000'));
  check_eq('distance: Nyarugenge to Gasabo centres', '8.682', TO_CHAR(fn_haversine_km(-1.95, 30.06, -1.90, 30.12), 'FM9990.000'));
  check_eq('distance: symmetric',
           TO_CHAR(fn_haversine_km(-1.95, 30.06, -1.90, 30.12), 'FM9990.000'),
           TO_CHAR(fn_haversine_km(-1.90, 30.12, -1.95, 30.06), 'FM9990.000'));
  expect_error('distance: NULL coordinate', -20109, q'[DECLARE v NUMBER; BEGIN v := fn_haversine_km(NULL, 30, -1, 30); END;]');

  -- fn_nearest_post (posts come from 07_load_tables.sql)
  check_eq('nearest post to a point near Gatsibo', 'Gatsibo Forest Post', qv(q'[SELECT post_name FROM ranger_post WHERE post_id = fn_nearest_post(-1.5, 30.5)]'));
  check_eq('nearest post to a Nyungwe south point', 'Nyungwe South Post',  qv(q'[SELECT post_name FROM ranger_post WHERE post_id = fn_nearest_post(-2.6, 29.3)]'));
  check_eq('nearest post when standing on a post',  'Volcanoes Post A',    qv(q'[SELECT post_name FROM ranger_post WHERE post_id = fn_nearest_post(-1.46, 29.55)]'));
  expect_error('nearest post: NULL latitude', -20109, q'[DECLARE v NUMBER; BEGIN v := fn_nearest_post(NULL, 30); END;]');

  -- fn_response_minutes: test data is created here and rolled back at the end
  INSERT INTO fire_alert (alert_id, risk_level, status, opened_at) VALUES (900001, 'LOW', 'DISPATCHED', TO_DATE('2019-12-31 10:00', 'YYYY-MM-DD HH24:MI'));
  INSERT INTO alert_response (response_id, alert_id, post_id, dispatched_at, arrived_at)
    VALUES (900001, 900001, (SELECT MIN(post_id) FROM ranger_post), TO_DATE('2019-12-31 10:00', 'YYYY-MM-DD HH24:MI'), TO_DATE('2019-12-31 10:45', 'YYYY-MM-DD HH24:MI'));
  INSERT INTO alert_response (response_id, alert_id, post_id, dispatched_at)
    VALUES (900002, 900001, (SELECT MIN(post_id) FROM ranger_post), TO_DATE('2019-12-31 10:00', 'YYYY-MM-DD HH24:MI'));
  INSERT INTO alert_response (response_id, alert_id, post_id, dispatched_at, arrived_at)
    VALUES (900003, 900001, (SELECT MIN(post_id) FROM ranger_post), TO_DATE('2019-12-31 10:00', 'YYYY-MM-DD HH24:MI'), TO_DATE('2019-12-31 10:00', 'YYYY-MM-DD HH24:MI'));
  check_eq('minutes: 45 minutes',                  '45', TO_CHAR(fn_response_minutes(900001)));
  check_eq('minutes: not arrived yet is NULL',     NULL, TO_CHAR(fn_response_minutes(900002)));
  check_eq('minutes: arrived at same time (edge)', '0',  TO_CHAR(fn_response_minutes(900003)));
  expect_error('minutes: unknown response', -20106, q'[DECLARE v NUMBER; BEGIN v := fn_response_minutes(999999999); END;]');

  -- fn_is_valid_detection
  check_eq('valid: normal detection',               'Y', fn_is_valid_detection(-1.5, 30.5, 90, 20));
  check_eq('valid: latitude -3.0 exactly (edge)',   'Y', fn_is_valid_detection(-3.0, 30.5, 90, 20));
  check_eq('valid: latitude -3.01 (edge, outside)', 'N', fn_is_valid_detection(-3.01, 30.5, 90, 20));
  check_eq('valid: longitude outside Rwanda',       'N', fn_is_valid_detection(-1.5, 35, 90, 20));
  check_eq('valid: confidence 100 (edge)',          'Y', fn_is_valid_detection(-1.5, 30.5, 100, 20));
  check_eq('valid: confidence 101',                 'N', fn_is_valid_detection(-1.5, 30.5, 101, 20));
  check_eq('valid: negative fire power',            'N', fn_is_valid_detection(-1.5, 30.5, 90, -1));
  check_eq('valid: NULL coordinate',                'N', fn_is_valid_detection(NULL, 30.5, 90, 20));
  DBMS_OUTPUT.PUT_LINE('------ ' || v_pass || ' passed, ' || v_fail || ' failed ------');
  ROLLBACK;
  sp_set_test_date(NULL);
END;
/
SPOOL OFF
