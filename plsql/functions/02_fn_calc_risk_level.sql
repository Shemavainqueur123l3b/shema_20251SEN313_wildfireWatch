-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : 02_fn_calc_risk_level.sql (function: calculate)
-- Run as  : shema_admin, connected to my PDB
-- ============================================================================
SET ECHO ON

-- Calculates the risk level of a fire from its fire power and confidence.
-- Called from: sp_open_alert (when an alert is created).
CREATE OR REPLACE FUNCTION fn_calc_risk_level (
  p_frp        IN hotspot_detection.frp_mw%TYPE,
  p_confidence IN hotspot_detection.confidence%TYPE
) RETURN fire_alert.risk_level%TYPE AS
BEGIN
  IF p_frp IS NULL OR p_confidence IS NULL OR p_frp < 0 OR p_confidence NOT BETWEEN 0 AND 100 THEN
    RAISE pkg_fire_mgmt.e_invalid_input;
  END IF;

  RETURN CASE
           WHEN p_frp >= pkg_fire_mgmt.c_frp_critical AND p_confidence >= pkg_fire_mgmt.c_conf_min_alert THEN 'CRITICAL'
           WHEN p_frp >= pkg_fire_mgmt.c_frp_high   THEN 'HIGH'
           WHEN p_frp >= pkg_fire_mgmt.c_frp_medium THEN 'MEDIUM'
           ELSE 'LOW'
         END;
EXCEPTION
  WHEN pkg_fire_mgmt.e_invalid_input THEN
    RAISE_APPLICATION_ERROR(-20109, 'Risk level needs fire power >= 0 and confidence between 0 and 100');
END fn_calc_risk_level;
/
SHOW ERRORS
