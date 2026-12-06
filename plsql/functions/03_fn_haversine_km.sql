-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : 03_fn_haversine_km.sql (function: calculate)
-- Run as  : shema_admin, connected to my PDB
-- ============================================================================
SET ECHO ON

-- Great-circle distance in kilometres between two points (haversine formula).
-- Called from: fn_nearest_post and the analytics queries.
CREATE OR REPLACE FUNCTION fn_haversine_km (
  p_lat1 IN NUMBER, p_lon1 IN NUMBER,
  p_lat2 IN NUMBER, p_lon2 IN NUMBER
) RETURN NUMBER DETERMINISTIC AS
  c_earth_km CONSTANT NUMBER := 6371;
  c_to_rad   CONSTANT NUMBER := ACOS(-1) / 180;
  v_a        NUMBER;
BEGIN
  IF p_lat1 IS NULL OR p_lon1 IS NULL OR p_lat2 IS NULL OR p_lon2 IS NULL THEN
    RAISE pkg_fire_mgmt.e_invalid_input;
  END IF;

  v_a := POWER(SIN((p_lat2 - p_lat1) * c_to_rad / 2), 2)
       + COS(p_lat1 * c_to_rad) * COS(p_lat2 * c_to_rad)
         * POWER(SIN((p_lon2 - p_lon1) * c_to_rad / 2), 2);

  RETURN ROUND(2 * c_earth_km * ASIN(LEAST(1, SQRT(v_a))), 3);
EXCEPTION
  WHEN pkg_fire_mgmt.e_invalid_input THEN
    RAISE_APPLICATION_ERROR(-20109, 'Distance needs four coordinates');
  WHEN VALUE_ERROR THEN
    RAISE_APPLICATION_ERROR(-20109, 'Coordinates must be numbers');
END fn_haversine_km;
/
SHOW ERRORS
