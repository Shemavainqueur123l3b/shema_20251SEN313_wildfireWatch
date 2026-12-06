-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : 04_fn_nearest_post.sql (function: look up)
-- Run as  : shema_admin, connected to my PDB
-- ============================================================================
SET ECHO ON

-- Finds the ranger post closest to a coordinate.
-- Called from: sp_assign_post (when no post is given).
CREATE OR REPLACE FUNCTION fn_nearest_post (
  p_lat IN hotspot_detection.latitude%TYPE,
  p_lon IN hotspot_detection.longitude%TYPE
) RETURN ranger_post.post_id%TYPE AS
  v_post_id ranger_post.post_id%TYPE;
BEGIN
  IF p_lat IS NULL OR p_lon IS NULL THEN
    RAISE pkg_fire_mgmt.e_invalid_input;
  END IF;

  SELECT post_id
    INTO v_post_id
    FROM (SELECT post_id
            FROM ranger_post
           ORDER BY fn_haversine_km(latitude, longitude, p_lat, p_lon), post_id)
   WHERE ROWNUM = 1;

  RETURN v_post_id;
EXCEPTION
  WHEN pkg_fire_mgmt.e_invalid_input THEN
    RAISE_APPLICATION_ERROR(-20109, 'Nearest post needs a latitude and a longitude');
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20110, 'No ranger posts are defined');
END fn_nearest_post;
/
SHOW ERRORS
