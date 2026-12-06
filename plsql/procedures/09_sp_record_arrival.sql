-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : 09_sp_record_arrival.sql (procedure: update data)
-- Run as  : shema_admin, connected to my PDB
-- ============================================================================
SET ECHO ON

-- Records that a team arrived, with the result, and moves the alert to RESPONDED.
CREATE OR REPLACE PROCEDURE sp_record_arrival (
  p_response_id IN alert_response.response_id%TYPE,
  p_arrived_at  IN alert_response.arrived_at%TYPE,
  p_outcome     IN alert_response.outcome%TYPE
) AS
  v_alert_id fire_alert.alert_id%TYPE;
  e_check_violated EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_check_violated, -2290);
BEGIN
  IF p_arrived_at IS NULL OR p_outcome IS NULL THEN
    RAISE pkg_fire_mgmt.e_invalid_input;
  END IF;

  UPDATE alert_response
     SET arrived_at = p_arrived_at,
         outcome    = p_outcome
   WHERE response_id = p_response_id
  RETURNING alert_id INTO v_alert_id;

  IF SQL%ROWCOUNT = 0 THEN
    RAISE pkg_fire_mgmt.e_response_not_found;
  END IF;

  UPDATE fire_alert SET status = 'RESPONDED'
   WHERE alert_id = v_alert_id AND status IN ('OPEN', 'DISPATCHED');
EXCEPTION
  WHEN pkg_fire_mgmt.e_invalid_input THEN
    RAISE_APPLICATION_ERROR(-20109, 'Arrival time and outcome are both required');
  WHEN pkg_fire_mgmt.e_response_not_found THEN
    RAISE_APPLICATION_ERROR(-20106, 'Response ' || p_response_id || ' does not exist');
  WHEN e_check_violated THEN
    RAISE_APPLICATION_ERROR(-20107, 'Arrival cannot be before dispatch, and the outcome must be CONTROLLED, FALSE_ALARM, UNREACHABLE or ONGOING');
END sp_record_arrival;
/
SHOW ERRORS
