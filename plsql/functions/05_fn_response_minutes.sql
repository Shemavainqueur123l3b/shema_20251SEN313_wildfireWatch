-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : 05_fn_response_minutes.sql (function: look up and calculate)
-- Run as  : shema_admin, connected to my PDB
-- ============================================================================
SET ECHO ON

-- Minutes between dispatch and arrival of one response; NULL while the team has not arrived.
-- Called from: reports and the response-time view/dashboards.
CREATE OR REPLACE FUNCTION fn_response_minutes (
  p_response_id IN alert_response.response_id%TYPE
) RETURN NUMBER AS
  v_minutes NUMBER;
BEGIN
  SELECT ROUND((arrived_at - dispatched_at) * 24 * 60)
    INTO v_minutes
    FROM alert_response
   WHERE response_id = p_response_id;

  RETURN v_minutes;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20106, 'Response ' || p_response_id || ' does not exist');
END fn_response_minutes;
/
SHOW ERRORS
