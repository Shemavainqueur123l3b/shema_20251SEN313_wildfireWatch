-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : phase5_test_procedures.sql (normal, edge and invalid tests for the 5 procedures)
-- Run as  : shema_admin, connected to my PDB
-- ============================================================================
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 220
SPOOL results/phase5_procedures.txt
DECLARE
  v_pass PLS_INTEGER := 0;
  v_fail PLS_INTEGER := 0;
  v_sat    satellite.satellite_id%TYPE;
  v_alert  fire_alert.alert_id%TYPE;
  v_alert2 fire_alert.alert_id%TYPE;
  v_post   ranger_post.post_id%TYPE;
  v_resp   alert_response.response_id%TYPE;
  v_resp2  alert_response.response_id%TYPE;
  v_closed fire_alert.alert_id%TYPE;
  v_ins    PLS_INTEGER;
  v_rej    PLS_INTEGER;
  v_when1  DATE := TO_DATE('2019-12-31 12:00', 'YYYY-MM-DD HH24:MI');
  v_when2  DATE := TO_DATE('2019-12-30 12:00', 'YYYY-MM-DD HH24:MI');
  v_when3  DATE := TO_DATE('2019-12-29 12:00', 'YYYY-MM-DD HH24:MI');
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

  --------------------------------------------------------------- sp_open_alert
  add_det(v_when1, 30.5000, 90, 120);   -- strongest detection of the pass
  add_det(v_when1, 30.5100, 60, 10);    -- weaker detection of the same pass
  sp_open_alert(v_when1, v_sat, v_alert);
  check_eq('open_alert: risk level from the strongest detection', 'CRITICAL', qv('SELECT risk_level FROM fire_alert WHERE alert_id = ' || v_alert));
  check_eq('open_alert: status starts OPEN',                      'OPEN',     qv('SELECT status FROM fire_alert WHERE alert_id = ' || v_alert));
  check_eq('open_alert: both detections linked',                  '2',        qv('SELECT COUNT(*) FROM hotspot_detection WHERE alert_id = ' || v_alert));
  check_eq('open_alert: opened 30 minutes after the pass',        '30',
           qv(q'[SELECT ROUND((opened_at - TO_DATE('2019-12-31 12:00','YYYY-MM-DD HH24:MI')) * 1440) FROM fire_alert WHERE alert_id = ]' || v_alert));

  add_det(v_when2, 30.5000, 80, 20);    -- confidence exactly at the threshold
  sp_open_alert(v_when2, v_sat, v_alert2);
  check_eq('open_alert: confidence 80 exactly opens (edge)',      'MEDIUM',   qv('SELECT risk_level FROM fire_alert WHERE alert_id = ' || v_alert2));

  add_det(v_when3, 30.5000, 79, 20);    -- one below the threshold
  expect_error('open_alert: confidence 79 is refused (edge)', -20104,
     q'[DECLARE a NUMBER; BEGIN sp_open_alert(TO_DATE('2019-12-29 12:00','YYYY-MM-DD HH24:MI'), ]' || v_sat || ', a); END;');
  expect_error('open_alert: pass with no detections', -20101,
     q'[DECLARE a NUMBER; BEGIN sp_open_alert(TO_DATE('1999-01-01 00:00','YYYY-MM-DD HH24:MI'), ]' || v_sat || ', a); END;');
  expect_error('open_alert: same pass twice (already assigned)', -20101,
     q'[DECLARE a NUMBER; BEGIN sp_open_alert(TO_DATE('2019-12-31 12:00','YYYY-MM-DD HH24:MI'), ]' || v_sat || ', a); END;');

  --------------------------------------------------------------- sp_assign_post
  v_post := NULL;
  sp_assign_post(v_alert, v_post, v_resp);
  check_eq('assign_post: NULL post picks the nearest', 'Gatsibo Forest Post', qv('SELECT post_name FROM ranger_post WHERE post_id = ' || v_post));
  check_eq('assign_post: response row created',        '1',          qv('SELECT COUNT(*) FROM alert_response WHERE response_id = ' || v_resp || ' AND post_id = ' || v_post));
  check_eq('assign_post: team of 2 rangers',           '2',          qv('SELECT COUNT(*) FROM response_ranger WHERE response_id = ' || v_resp));
  check_eq('assign_post: one team leader',             '1',          qv('SELECT COUNT(*) FROM response_ranger WHERE role_on_team = ''LEADER'' AND response_id = ' || v_resp));
  check_eq('assign_post: alert becomes DISPATCHED',    'DISPATCHED', qv('SELECT status FROM fire_alert WHERE alert_id = ' || v_alert));

  SELECT post_id INTO v_post FROM ranger_post WHERE post_name = 'Volcanoes Post A';
  sp_assign_post(v_alert2, v_post, v_resp2);
  check_eq('assign_post: a given post is respected',   'Volcanoes Post A', qv('SELECT post_name FROM ranger_post WHERE post_id = ' || v_post));

  expect_error('assign_post: unknown post', -20105,
     'DECLARE p NUMBER := 999999; r NUMBER; BEGIN sp_assign_post(' || v_alert || ', p, r); END;');
  expect_error('assign_post: unknown alert', -20102,
     'DECLARE p NUMBER := NULL; r NUMBER; BEGIN sp_assign_post(999999999, p, r); END;');
  SELECT MIN(alert_id) INTO v_closed FROM fire_alert WHERE status = 'CLOSED' AND alert_id < 900000;
  expect_error('assign_post: closed alert', -20103,
     'DECLARE p NUMBER := NULL; r NUMBER; BEGIN sp_assign_post(' || v_closed || ', p, r); END;');

  --------------------------------------------------------------- sp_record_arrival
  expect_error('record_arrival: arrival before dispatch', -20107,
     'BEGIN sp_record_arrival(' || v_resp || q'[, SYSDATE - 1, 'CONTROLLED'); END;]');
  expect_error('record_arrival: invalid outcome', -20107,
     'BEGIN sp_record_arrival(' || v_resp || q'[, SYSDATE + 1/24, 'XYZ'); END;]');
  expect_error('record_arrival: unknown response', -20106,
     q'[BEGIN sp_record_arrival(999999999, SYSDATE, 'CONTROLLED'); END;]');
  expect_error('record_arrival: missing outcome', -20109,
     'BEGIN sp_record_arrival(' || v_resp || ', SYSDATE, NULL); END;');
  sp_record_arrival(v_resp, SYSDATE + 40/1440, 'CONTROLLED');
  check_eq('record_arrival: alert becomes RESPONDED', 'RESPONDED',  qv('SELECT status FROM fire_alert WHERE alert_id = ' || v_alert));
  check_eq('record_arrival: outcome stored',          'CONTROLLED', qv('SELECT outcome FROM alert_response WHERE response_id = ' || v_resp));

  --------------------------------------------------------------- sp_close_alert
  expect_error('close_alert: no team arrived yet', -20108, 'BEGIN sp_close_alert(' || v_alert2 || '); END;');
  sp_close_alert(v_alert, 'Closed by test');
  check_eq('close_alert: status CLOSED',       'CLOSED', qv('SELECT status FROM fire_alert WHERE alert_id = ' || v_alert));
  check_eq('close_alert: closing time filled', '1',      qv('SELECT COUNT(*) FROM fire_alert WHERE closed_at IS NOT NULL AND alert_id = ' || v_alert));
  expect_error('close_alert: closing twice',  -20103, 'BEGIN sp_close_alert(' || v_alert || '); END;');
  expect_error('close_alert: unknown alert',  -20102, 'BEGIN sp_close_alert(999999999); END;');

  --------------------------------------------------------------- sp_load_hotspots (explicit cursor + BULK COLLECT + FORALL)
  -- Three staging rows for a fake year 2019: two valid, one outside Rwanda
  INSERT INTO stg_modis_raw (latitude, longitude, brightness, scan, track, acq_date, acq_time, satellite, instrument, confidence, version, bright_t31, frp, daynight, type)
  VALUES ('-1.5000', '30.6000', '330.1', '1', '1', '2019-06-01', '0715', 'Terra', 'MODIS', '85', '61.03', '300.1', '30.5', 'D', '0');
  INSERT INTO stg_modis_raw (latitude, longitude, brightness, scan, track, acq_date, acq_time, satellite, instrument, confidence, version, bright_t31, frp, daynight, type)
  VALUES ('-1.5100', '30.6100', '331.2', '1', '1', '2019-06-01', '0715', 'Terra', 'MODIS', '70', '61.03', '301.2', '12.1', 'D', '0');
  INSERT INTO stg_modis_raw (latitude, longitude, brightness, scan, track, acq_date, acq_time, satellite, instrument, confidence, version, bright_t31, frp, daynight, type)
  VALUES ('9.0000', '30.6200', '331.2', '1', '1', '2019-06-01', '0715', 'Terra', 'MODIS', '70', '61.03', '301.2', '12.1', 'D', '0');
  sp_load_hotspots('modis_2019_Rwanda.csv', v_ins, v_rej);
  check_eq('load: valid rows inserted',        '2', TO_CHAR(v_ins));
  check_eq('load: invalid row rejected',       '1', TO_CHAR(v_rej));
  check_eq('load: batch record_count updated', '2', qv(q'[SELECT record_count FROM import_batch WHERE source_file = 'modis_2019_Rwanda.csv']'));
  sp_load_hotspots('modis_2019_Rwanda.csv', v_ins, v_rej);
  check_eq('load again: nothing new inserted (duplicates)', '0', TO_CHAR(v_ins));
  check_eq('load again: duplicates plus invalid rejected',  '3', TO_CHAR(v_rej));
  expect_error('load: file with no staging rows', -20111,
     q'[DECLARE i PLS_INTEGER; r PLS_INTEGER; BEGIN sp_load_hotspots('modis_1999_Rwanda.csv', i, r); END;]');
  DBMS_OUTPUT.PUT_LINE('------ ' || v_pass || ' passed, ' || v_fail || ' failed ------');
  ROLLBACK;
  sp_set_test_date(NULL);
END;
/
SPOOL OFF
