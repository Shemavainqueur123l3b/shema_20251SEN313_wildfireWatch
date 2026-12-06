-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : 09_cascade_tests.sql (Phase IV, Task 4: demonstrate CASCADE, SET NULL and NO ACTION)
-- Run as  : shema_admin, connected to my PDB (b_20251sen313_shema_fire_db)
-- ============================================================================
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED

-- Everything here is rolled back at the end, so the data is unchanged.
DECLARE
  v_alert   fire_alert.alert_id%TYPE;
  v_det     hotspot_detection.detection_id%TYPE;
  v_post    ranger_post.post_id%TYPE;
  v_area    protected_area.area_id%TYPE;
  v_n1 NUMBER; v_n2 NUMBER; v_n3 NUMBER; v_n4 NUMBER;
BEGIN
  SAVEPOINT before_tests;

  ------------------------------------------------------------------ ON DELETE CASCADE + ON DELETE SET NULL
  SELECT MIN(a.alert_id) INTO v_alert FROM fire_alert a
   WHERE EXISTS (SELECT 1 FROM hotspot_detection h WHERE h.alert_id = a.alert_id)
     AND EXISTS (SELECT 1 FROM alert_response r WHERE r.alert_id = a.alert_id);
  SELECT MIN(detection_id) INTO v_det FROM hotspot_detection WHERE alert_id = v_alert;

  SELECT COUNT(*) INTO v_n1 FROM alert_response WHERE alert_id = v_alert;
  SELECT COUNT(*) INTO v_n2 FROM response_ranger WHERE response_id IN (SELECT response_id FROM alert_response WHERE alert_id = v_alert);
  SELECT COUNT(*) INTO v_n3 FROM hotspot_detection WHERE alert_id = v_alert;
  DBMS_OUTPUT.PUT_LINE('BEFORE deleting alert ' || v_alert || ': responses=' || v_n1 || ', team rows=' || v_n2 || ', detections linked=' || v_n3);

  DELETE FROM fire_alert WHERE alert_id = v_alert;

  SELECT COUNT(*) INTO v_n1 FROM alert_response WHERE alert_id = v_alert;
  SELECT COUNT(*) INTO v_n2 FROM response_ranger WHERE response_id NOT IN (SELECT response_id FROM alert_response);
  SELECT COUNT(*) INTO v_n3 FROM hotspot_detection WHERE alert_id = v_alert;
  SELECT COUNT(*) INTO v_n4 FROM hotspot_detection WHERE detection_id = v_det AND alert_id IS NULL;
  DBMS_OUTPUT.PUT_LINE('AFTER : responses=' || v_n1 || ' (CASCADE deleted them), orphan team rows=' || v_n2
                       || ', detections still pointing to the alert=' || v_n3
                       || ', detection ' || v_det || ' kept with alert_id NULL=' || v_n4 || ' (SET NULL)');
  ROLLBACK TO before_tests;

  ------------------------------------------------------------------ ON DELETE SET NULL (protected area -> posts)
  SELECT area_id INTO v_area FROM protected_area WHERE area_name = 'Akagera National Park';
  SELECT COUNT(*) INTO v_n1 FROM ranger_post WHERE area_id = v_area;
  DELETE FROM protected_area WHERE area_id = v_area;
  SELECT COUNT(*) INTO v_n2 FROM ranger_post WHERE area_id IS NULL;
  SELECT COUNT(*) INTO v_n3 FROM protected_area_district WHERE area_id = v_area;
  DBMS_OUTPUT.PUT_LINE('Deleted Akagera: ' || v_n1 || ' posts kept, now with area NULL (SET NULL); posts with no area now=' || v_n2
                       || '; junction rows left for the area=' || v_n3 || ' (CASCADE)');
  ROLLBACK TO before_tests;

  ------------------------------------------------------------------ NO ACTION (delete is rejected)
  SELECT MIN(post_id) INTO v_post FROM ranger;
  BEGIN
    DELETE FROM ranger_post WHERE post_id = v_post;
    DBMS_OUTPUT.PUT_LINE('PROBLEM: post with rangers was deleted');
  EXCEPTION WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE('NO ACTION OK (post with rangers)  : ' || SQLERRM);
  END;
  BEGIN
    DELETE FROM satellite WHERE satellite_name = 'Terra';
    DBMS_OUTPUT.PUT_LINE('PROBLEM: satellite with detections was deleted');
  EXCEPTION WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE('NO ACTION OK (satellite in use)    : ' || SQLERRM);
  END;
  ROLLBACK TO before_tests;
  ROLLBACK;
END;
/
