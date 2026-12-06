-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : 08_sp_assign_post.sql (procedure: IN, OUT and IN OUT parameters)
-- Run as  : shema_admin, connected to my PDB
-- ============================================================================
SET ECHO ON

-- Sends a ranger post (and a small team) to an alert.
-- IN    : the alert
-- IN OUT: the post. Pass NULL to let the system choose the nearest post; the post actually used comes back.
-- OUT   : the new response id
CREATE OR REPLACE PROCEDURE sp_assign_post (
  p_alert_id    IN     fire_alert.alert_id%TYPE,
  p_post_id     IN OUT ranger_post.post_id%TYPE,
  p_response_id OUT    alert_response.response_id%TYPE
) AS
  v_status fire_alert.status%TYPE;
  v_lat    hotspot_detection.latitude%TYPE;
  v_lon    hotspot_detection.longitude%TYPE;
  v_rank   PLS_INTEGER := 0;
  e_fk_violated EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_fk_violated, -2291);
BEGIN
  p_response_id := NULL;

  SELECT status INTO v_status FROM fire_alert WHERE alert_id = p_alert_id FOR UPDATE;
  IF v_status = 'CLOSED' THEN
    RAISE pkg_fire_mgmt.e_alert_closed;
  END IF;

  IF p_post_id IS NULL THEN
    SELECT AVG(latitude), AVG(longitude) INTO v_lat, v_lon
      FROM hotspot_detection WHERE alert_id = p_alert_id;
    IF v_lat IS NULL THEN
      RAISE pkg_fire_mgmt.e_no_detections;
    END IF;
    p_post_id := fn_nearest_post(v_lat, v_lon);
  END IF;

  INSERT INTO alert_response (alert_id, post_id)
  VALUES (p_alert_id, p_post_id)
  RETURNING response_id INTO p_response_id;

  FOR r IN (SELECT ranger_id
              FROM ranger
             WHERE post_id = p_post_id AND status = 'ACTIVE'
             ORDER BY ranger_id
             FETCH FIRST pkg_fire_mgmt.c_team_size ROWS ONLY) LOOP
    v_rank := v_rank + 1;
    INSERT INTO response_ranger (response_id, ranger_id, role_on_team)
    VALUES (p_response_id, r.ranger_id, CASE WHEN v_rank = 1 THEN 'LEADER' ELSE 'MEMBER' END);
  END LOOP;

  UPDATE fire_alert SET status = 'DISPATCHED' WHERE alert_id = p_alert_id AND status = 'OPEN';
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    p_response_id := NULL;
    RAISE_APPLICATION_ERROR(-20102, 'Alert ' || p_alert_id || ' does not exist');
  WHEN pkg_fire_mgmt.e_alert_closed THEN
    p_response_id := NULL;
    RAISE_APPLICATION_ERROR(-20103, 'Alert ' || p_alert_id || ' is already closed');
  WHEN pkg_fire_mgmt.e_no_detections THEN
    p_response_id := NULL;
    RAISE_APPLICATION_ERROR(-20101, 'Alert ' || p_alert_id || ' has no detections to locate the fire');
  WHEN e_fk_violated THEN
    p_response_id := NULL;
    RAISE_APPLICATION_ERROR(-20105, 'Ranger post ' || p_post_id || ' does not exist');
  WHEN OTHERS THEN
    p_response_id := NULL;
    RAISE;
END sp_assign_post;
/
SHOW ERRORS
