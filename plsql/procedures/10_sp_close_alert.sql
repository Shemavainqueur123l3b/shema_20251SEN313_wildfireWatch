-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : 10_sp_close_alert.sql (procedure: business rule before update)
-- Run as  : shema_admin, connected to my PDB
-- ============================================================================
SET ECHO ON

-- Closes an alert. Rule: at least one team must have arrived (the Phase VI trigger enforces the same rule).
CREATE OR REPLACE PROCEDURE sp_close_alert (
  p_alert_id IN fire_alert.alert_id%TYPE,
  p_note     IN fire_alert.closure_note%TYPE DEFAULT NULL
) AS
  v_status  fire_alert.status%TYPE;
  v_opened  fire_alert.opened_at%TYPE;
  v_arrived PLS_INTEGER;
BEGIN
  SELECT status, opened_at INTO v_status, v_opened
    FROM fire_alert WHERE alert_id = p_alert_id FOR UPDATE;

  IF v_status = 'CLOSED' THEN
    RAISE pkg_fire_mgmt.e_alert_closed;
  END IF;

  SELECT COUNT(*) INTO v_arrived
    FROM alert_response WHERE alert_id = p_alert_id AND arrived_at IS NOT NULL;
  IF v_arrived = 0 THEN
    RAISE pkg_fire_mgmt.e_no_arrival;
  END IF;

  UPDATE fire_alert
     SET status = 'CLOSED',
         closed_at = GREATEST(SYSDATE, v_opened),
         closure_note = p_note
   WHERE alert_id = p_alert_id;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20102, 'Alert ' || p_alert_id || ' does not exist');
  WHEN pkg_fire_mgmt.e_alert_closed THEN
    RAISE_APPLICATION_ERROR(-20103, 'Alert ' || p_alert_id || ' is already closed');
  WHEN pkg_fire_mgmt.e_no_arrival THEN
    RAISE_APPLICATION_ERROR(-20108, 'Alert ' || p_alert_id || ' cannot be closed: no team has arrived yet');
END sp_close_alert;
/
SHOW ERRORS
