-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : 08_constraint_tests.sql (Phase IV, Task 3: prove each constraint type rejects bad data)
-- Run as  : shema_admin, connected to my PDB (b_20251sen313_shema_fire_db)
-- ============================================================================
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED

-- Status of every constraint: all must be ENABLED and VALIDATED
SELECT constraint_name, constraint_type, table_name, status, validated
FROM   user_constraints
WHERE  constraint_type IN ('P','U','C','R')
ORDER  BY table_name, constraint_type, constraint_name;

DECLARE
  v_status fire_alert.status%TYPE;
  PROCEDURE t (p_label VARCHAR2, p_sql VARCHAR2) IS
  BEGIN
    EXECUTE IMMEDIATE p_sql;
    DBMS_OUTPUT.PUT_LINE('PROBLEM, NOT REJECTED : ' || p_label);
    ROLLBACK;
  EXCEPTION WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE('OK, rejected  [' || p_label || '] ' || SQLERRM);
    ROLLBACK;
  END;
BEGIN
  t('PRIMARY KEY duplicate', q'[INSERT INTO detection_type (type_code, type_description) VALUES (0, 'duplicate code')]');
  t('UNIQUE duplicate name', q'[INSERT INTO satellite (satellite_name, instrument) VALUES ('Aqua', 'MODIS')]');
  t('UNIQUE composite (same pixel twice)', q'[INSERT INTO hotspot_detection (batch_id, satellite_id, type_code, latitude, longitude, acq_datetime, brightness_k, bright_t31_k, scan_km, track_km, frp_mw, confidence, day_night)
        SELECT batch_id, satellite_id, type_code, latitude, longitude, acq_datetime, brightness_k, bright_t31_k, scan_km, track_km, frp_mw, confidence, day_night FROM hotspot_detection WHERE ROWNUM = 1]');
  t('NOT NULL missing instrument', q'[INSERT INTO satellite (satellite_name, instrument) VALUES ('Suomi', NULL)]');
  t('FOREIGN KEY parent missing', q'[INSERT INTO ranger (ranger_code, post_id, rank_title) VALUES ('RGR-999', 999999, 'Ranger')]');
  t('CHECK bad status', q'[INSERT INTO ranger (ranger_code, post_id, rank_title, status) VALUES ('RGR-998', (SELECT MIN(post_id) FROM ranger_post), 'Ranger', 'RETIRED')]');
  t('CHECK confidence above 100', q'[UPDATE hotspot_detection SET confidence = 150 WHERE ROWNUM = 1]');
  t('CHECK outside Rwanda', q'[UPDATE hotspot_detection SET latitude = 10 WHERE ROWNUM = 1]');
  t('CHECK closed before opened', q'[INSERT INTO fire_alert (risk_level, status, opened_at, closed_at) VALUES ('LOW', 'CLOSED', SYSDATE, SYSDATE - 1)]');
  t('CHECK closed status without closing time', q'[INSERT INTO fire_alert (risk_level, status) VALUES ('LOW', 'CLOSED')]');

  -- DEFAULT: status and opened_at are filled in when omitted
  INSERT INTO fire_alert (risk_level) VALUES ('LOW') RETURNING status INTO v_status;
  DBMS_OUTPUT.PUT_LINE('OK, DEFAULT status = ' || v_status || ' (not supplied in the INSERT)');
  ROLLBACK;
END;
/
