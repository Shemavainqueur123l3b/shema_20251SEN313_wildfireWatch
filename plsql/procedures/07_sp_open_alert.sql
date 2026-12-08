-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : 07_sp_open_alert.sql (procedure: IN and OUT parameters)
-- Run as  : shema_admin, connected to my PDB
-- ============================================================================
SET ECHO ON

-- Opens one alert for all not-yet-assigned detections of one satellite pass.
-- IN : the pass (date/time and satellite)   OUT: the new alert id
-- No COMMIT here: the caller decides (Design question 5).
CREATE OR REPLACE PROCEDURE sp_open_alert (
  p_acq_datetime IN  hotspot_detection.acq_datetime%TYPE,
  p_satellite_id IN  hotspot_detection.satellite_id%TYPE,
  p_alert_id     OUT fire_alert.alert_id%TYPE
) AS
  v_count    PLS_INTEGER;
  v_max_frp  hotspot_detection.frp_mw%TYPE;
  v_max_conf hotspot_detection.confidence%TYPE;
BEGIN
  p_alert_id := NULL;

  SELECT COUNT(*), MAX(frp_mw), MAX(confidence)
    INTO v_count, v_max_frp, v_max_conf
    FROM hotspot_detection
   WHERE acq_datetime = p_acq_datetime
     AND satellite_id = p_satellite_id
     AND alert_id IS NULL;

  IF v_count = 0 THEN
    RAISE pkg_fire_mgmt.e_no_detections;
  END IF;
  IF v_max_conf < pkg_fire_mgmt.c_conf_min_alert THEN
    RAISE pkg_fire_mgmt.e_low_confidence;
  END IF;

  INSERT INTO fire_alert (risk_level, status, opened_at)
  VALUES (fn_calc_risk_level(v_max_frp, v_max_conf),
          'OPEN',
          p_acq_datetime + pkg_fire_mgmt.c_alert_delay_days)
  RETURNING alert_id INTO p_alert_id;

  UPDATE hotspot_detection
     SET alert_id = p_alert_id
   WHERE acq_datetime = p_acq_datetime
     AND satellite_id = p_satellite_id
     AND alert_id IS NULL;
EXCEPTION
  WHEN pkg_fire_mgmt.e_no_detections THEN
    p_alert_id := NULL;
    RAISE_APPLICATION_ERROR(-20101, 'No unassigned detections for that satellite pass');
  WHEN pkg_fire_mgmt.e_low_confidence THEN
    p_alert_id := NULL;
    RAISE_APPLICATION_ERROR(-20104, 'Highest confidence ' || v_max_conf || ' is below the alert threshold ' || pkg_fire_mgmt.c_conf_min_alert);
  WHEN OTHERS THEN
    p_alert_id := NULL;
    RAISE;
END sp_open_alert;
/
SHOW ERRORS
