-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : 06_fn_is_valid_detection.sql (function: validate)
-- Run as  : shema_admin, connected to my PDB
-- ============================================================================
SET ECHO ON

-- Returns 'Y' if a detection is inside Rwanda and its confidence and fire power make sense, otherwise 'N'.
-- Called from: sp_load_hotspots, before each row is inserted.
CREATE OR REPLACE FUNCTION fn_is_valid_detection (
  p_lat        IN hotspot_detection.latitude%TYPE,
  p_lon        IN hotspot_detection.longitude%TYPE,
  p_confidence IN hotspot_detection.confidence%TYPE,
  p_frp        IN hotspot_detection.frp_mw%TYPE
) RETURN VARCHAR2 AS
BEGIN
  IF p_lat IS NULL OR p_lon IS NULL OR p_confidence IS NULL OR p_frp IS NULL THEN
    RETURN 'N';
  END IF;

  IF p_lat BETWEEN pkg_fire_mgmt.c_lat_min AND pkg_fire_mgmt.c_lat_max
     AND p_lon BETWEEN pkg_fire_mgmt.c_lon_min AND pkg_fire_mgmt.c_lon_max
     AND p_confidence BETWEEN 0 AND 100
     AND p_frp >= 0 THEN
    RETURN 'Y';
  END IF;
  RETURN 'N';
EXCEPTION
  WHEN VALUE_ERROR THEN
    RETURN 'N';
END fn_is_valid_detection;
/
SHOW ERRORS
