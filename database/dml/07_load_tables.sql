-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : 07_load_tables.sql (Phase IV, Task 9: staging -> tables, parents first)
-- Run as  : shema_admin, connected to my PDB (b_20251sen313_shema_fire_db)
-- ============================================================================
SET ECHO ON
SET SERVEROUTPUT ON

-- Parents are loaded before children so every foreign key finds its parent.

-- 1. DETECTION_TYPE (codes follow the FIRMS MODIS documentation; confirm them)
INSERT INTO detection_type (type_code, type_description) VALUES (0, 'Presumed vegetation fire');
INSERT INTO detection_type (type_code, type_description) VALUES (1, 'Active volcano');
INSERT INTO detection_type (type_code, type_description) VALUES (2, 'Other static land source');
INSERT INTO detection_type (type_code, type_description) VALUES (3, 'Offshore detection');

-- 2. SATELLITE from the cleaned staging data
INSERT INTO satellite (satellite_name, instrument)
SELECT DISTINCT satellite, instrument FROM stg_modis_raw;

-- 3. IMPORT_BATCH: one row per source file (one file per year: modis_<year>_Rwanda.csv)
INSERT INTO import_batch (source_file, product_version, load_date, record_count)
SELECT 'modis_' || SUBSTR(acq_date, 1, 4) || '_Rwanda.csv', MIN(version), SYSDATE, COUNT(*)
FROM   stg_modis_raw
GROUP  BY SUBSTR(acq_date, 1, 4);

-- 4. DISTRICT: Rwanda's 30 districts. Centre points are APPROXIMATE reference values: verify them
--    against an official source (for example NISR or HDX administrative boundaries) before you rely on them.
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Nyarugenge', 'Kigali City', -1.95, 30.06);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Gasabo', 'Kigali City', -1.9, 30.12);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Kicukiro', 'Kigali City', -1.99, 30.1);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Gisagara', 'Southern', -2.6, 29.85);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Huye', 'Southern', -2.6, 29.74);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Kamonyi', 'Southern', -2.0, 29.9);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Muhanga', 'Southern', -2.08, 29.76);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Nyamagabe', 'Southern', -2.47, 29.58);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Nyanza', 'Southern', -2.35, 29.75);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Nyaruguru', 'Southern', -2.7, 29.58);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Ruhango', 'Southern', -2.22, 29.78);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Karongi', 'Western', -2.07, 29.35);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Ngororero', 'Western', -1.87, 29.62);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Nyabihu', 'Western', -1.67, 29.5);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Nyamasheke', 'Western', -2.35, 29.15);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Rubavu', 'Western', -1.68, 29.35);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Rusizi', 'Western', -2.48, 28.91);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Rutsiro', 'Western', -1.95, 29.33);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Burera', 'Northern', -1.5, 29.86);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Gakenke', 'Northern', -1.69, 29.78);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Gicumbi', 'Northern', -1.58, 30.06);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Musanze', 'Northern', -1.5, 29.63);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Rulindo', 'Northern', -1.75, 30.07);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Bugesera', 'Eastern', -2.15, 30.09);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Gatsibo', 'Eastern', -1.6, 30.41);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Kayonza', 'Eastern', -1.88, 30.64);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Kirehe', 'Eastern', -2.28, 30.7);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Ngoma', 'Eastern', -2.17, 30.5);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Nyagatare', 'Eastern', -1.3, 30.33);
INSERT INTO district (district_name, province, centre_latitude, centre_longitude) VALUES ('Rwamagana', 'Eastern', -1.95, 30.43);

-- 5. PROTECTED_AREA
INSERT INTO protected_area (area_name, area_type) VALUES ('Akagera National Park', 'NATIONAL_PARK');
INSERT INTO protected_area (area_name, area_type) VALUES ('Nyungwe National Park', 'NATIONAL_PARK');
INSERT INTO protected_area (area_name, area_type) VALUES ('Volcanoes National Park', 'NATIONAL_PARK');
INSERT INTO protected_area (area_name, area_type) VALUES ('Gishwati-Mukura National Park', 'NATIONAL_PARK');

-- 6. PROTECTED_AREA_DISTRICT (which districts each area touches: verify against official park maps)
INSERT INTO protected_area_district (area_id, district_id) VALUES ((SELECT area_id FROM protected_area WHERE area_name = 'Akagera National Park'), (SELECT district_id FROM district WHERE district_name = 'Nyagatare'));
INSERT INTO protected_area_district (area_id, district_id) VALUES ((SELECT area_id FROM protected_area WHERE area_name = 'Akagera National Park'), (SELECT district_id FROM district WHERE district_name = 'Gatsibo'));
INSERT INTO protected_area_district (area_id, district_id) VALUES ((SELECT area_id FROM protected_area WHERE area_name = 'Akagera National Park'), (SELECT district_id FROM district WHERE district_name = 'Kayonza'));
INSERT INTO protected_area_district (area_id, district_id) VALUES ((SELECT area_id FROM protected_area WHERE area_name = 'Akagera National Park'), (SELECT district_id FROM district WHERE district_name = 'Kirehe'));
INSERT INTO protected_area_district (area_id, district_id) VALUES ((SELECT area_id FROM protected_area WHERE area_name = 'Nyungwe National Park'), (SELECT district_id FROM district WHERE district_name = 'Nyamasheke'));
INSERT INTO protected_area_district (area_id, district_id) VALUES ((SELECT area_id FROM protected_area WHERE area_name = 'Nyungwe National Park'), (SELECT district_id FROM district WHERE district_name = 'Rusizi'));
INSERT INTO protected_area_district (area_id, district_id) VALUES ((SELECT area_id FROM protected_area WHERE area_name = 'Nyungwe National Park'), (SELECT district_id FROM district WHERE district_name = 'Nyamagabe'));
INSERT INTO protected_area_district (area_id, district_id) VALUES ((SELECT area_id FROM protected_area WHERE area_name = 'Nyungwe National Park'), (SELECT district_id FROM district WHERE district_name = 'Nyaruguru'));
INSERT INTO protected_area_district (area_id, district_id) VALUES ((SELECT area_id FROM protected_area WHERE area_name = 'Volcanoes National Park'), (SELECT district_id FROM district WHERE district_name = 'Musanze'));
INSERT INTO protected_area_district (area_id, district_id) VALUES ((SELECT area_id FROM protected_area WHERE area_name = 'Volcanoes National Park'), (SELECT district_id FROM district WHERE district_name = 'Nyabihu'));
INSERT INTO protected_area_district (area_id, district_id) VALUES ((SELECT area_id FROM protected_area WHERE area_name = 'Volcanoes National Park'), (SELECT district_id FROM district WHERE district_name = 'Burera'));
INSERT INTO protected_area_district (area_id, district_id) VALUES ((SELECT area_id FROM protected_area WHERE area_name = 'Volcanoes National Park'), (SELECT district_id FROM district WHERE district_name = 'Rubavu'));
INSERT INTO protected_area_district (area_id, district_id) VALUES ((SELECT area_id FROM protected_area WHERE area_name = 'Gishwati-Mukura National Park'), (SELECT district_id FROM district WHERE district_name = 'Rutsiro'));
INSERT INTO protected_area_district (area_id, district_id) VALUES ((SELECT area_id FROM protected_area WHERE area_name = 'Gishwati-Mukura National Park'), (SELECT district_id FROM district WHERE district_name = 'Nyabihu'));
INSERT INTO protected_area_district (area_id, district_id) VALUES ((SELECT area_id FROM protected_area WHERE area_name = 'Gishwati-Mukura National Park'), (SELECT district_id FROM district WHERE district_name = 'Ngororero'));

-- 7. RANGER_POST (SIMULATED posts and coordinates: state this in the presentation)
INSERT INTO ranger_post (post_name, district_id, area_id, latitude, longitude) VALUES ('Akagera North Post', (SELECT district_id FROM district WHERE district_name = 'Nyagatare'), (SELECT area_id FROM protected_area WHERE area_name = 'Akagera National Park'), -1.4, 30.72);
INSERT INTO ranger_post (post_name, district_id, area_id, latitude, longitude) VALUES ('Akagera Central Post', (SELECT district_id FROM district WHERE district_name = 'Kayonza'), (SELECT area_id FROM protected_area WHERE area_name = 'Akagera National Park'), -1.8, 30.75);
INSERT INTO ranger_post (post_name, district_id, area_id, latitude, longitude) VALUES ('Akagera South Post', (SELECT district_id FROM district WHERE district_name = 'Kirehe'), (SELECT area_id FROM protected_area WHERE area_name = 'Akagera National Park'), -2.25, 30.72);
INSERT INTO ranger_post (post_name, district_id, area_id, latitude, longitude) VALUES ('Gatsibo Forest Post', (SELECT district_id FROM district WHERE district_name = 'Gatsibo'), NULL, -1.6, 30.42);
INSERT INTO ranger_post (post_name, district_id, area_id, latitude, longitude) VALUES ('Ngoma Plateau Post', (SELECT district_id FROM district WHERE district_name = 'Ngoma'), NULL, -2.17, 30.52);
INSERT INTO ranger_post (post_name, district_id, area_id, latitude, longitude) VALUES ('Bugesera Post', (SELECT district_id FROM district WHERE district_name = 'Bugesera'), NULL, -2.25, 30.25);
INSERT INTO ranger_post (post_name, district_id, area_id, latitude, longitude) VALUES ('Nyungwe North Post', (SELECT district_id FROM district WHERE district_name = 'Nyamasheke'), (SELECT area_id FROM protected_area WHERE area_name = 'Nyungwe National Park'), -2.35, 29.2);
INSERT INTO ranger_post (post_name, district_id, area_id, latitude, longitude) VALUES ('Nyungwe West Post', (SELECT district_id FROM district WHERE district_name = 'Rusizi'), (SELECT area_id FROM protected_area WHERE area_name = 'Nyungwe National Park'), -2.55, 29.05);
INSERT INTO ranger_post (post_name, district_id, area_id, latitude, longitude) VALUES ('Nyungwe South Post', (SELECT district_id FROM district WHERE district_name = 'Nyaruguru'), (SELECT area_id FROM protected_area WHERE area_name = 'Nyungwe National Park'), -2.7, 29.35);
INSERT INTO ranger_post (post_name, district_id, area_id, latitude, longitude) VALUES ('Volcanoes Post A', (SELECT district_id FROM district WHERE district_name = 'Musanze'), (SELECT area_id FROM protected_area WHERE area_name = 'Volcanoes National Park'), -1.46, 29.55);
INSERT INTO ranger_post (post_name, district_id, area_id, latitude, longitude) VALUES ('Volcanoes Post B', (SELECT district_id FROM district WHERE district_name = 'Nyabihu'), (SELECT area_id FROM protected_area WHERE area_name = 'Volcanoes National Park'), -1.48, 29.42);
INSERT INTO ranger_post (post_name, district_id, area_id, latitude, longitude) VALUES ('Gishwati Post', (SELECT district_id FROM district WHERE district_name = 'Rutsiro'), (SELECT area_id FROM protected_area WHERE area_name = 'Gishwati-Mukura National Park'), -1.85, 29.4);
INSERT INTO ranger_post (post_name, district_id, area_id, latitude, longitude) VALUES ('Mukura Post', (SELECT district_id FROM district WHERE district_name = 'Ngororero'), (SELECT area_id FROM protected_area WHERE area_name = 'Gishwati-Mukura National Park'), -2.0, 29.45);
INSERT INTO ranger_post (post_name, district_id, area_id, latitude, longitude) VALUES ('Central Hills Post', (SELECT district_id FROM district WHERE district_name = 'Kamonyi'), NULL, -2.0, 29.9);

-- 8. RANGER (SIMULATED anonymous codes, 3 per post for 14 posts = 42 rangers)
INSERT INTO ranger (ranger_code, post_id, rank_title, status)
SELECT 'RGR-' || LPAD(n.i, 3, '0'),
       p.post_id,
       CASE WHEN MOD(n.i, 3) = 1 THEN 'Senior Ranger' ELSE 'Ranger' END,
       'ACTIVE'
FROM   (SELECT LEVEL AS i FROM dual CONNECT BY LEVEL <= 42) n
JOIN   (SELECT post_id,
               ROW_NUMBER() OVER (ORDER BY post_id) AS rn,
               COUNT(*)     OVER ()                 AS cnt
        FROM   ranger_post) p
  ON   p.rn = MOD(n.i - 1, p.cnt) + 1;

-- 9. HOTSPOT_DETECTION: convert text to numbers and dates (NLS-safe) and look up the parent keys
INSERT INTO hotspot_detection
       (batch_id, satellite_id, type_code, latitude, longitude, acq_datetime,
        brightness_k, bright_t31_k, scan_km, track_km, frp_mw, confidence, day_night)
SELECT b.batch_id,
       s.satellite_id,
       TO_NUMBER(g.type, '99', 'NLS_NUMERIC_CHARACTERS=''.,'''),
       TO_NUMBER(g.latitude,   '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,'''),
       TO_NUMBER(g.longitude,  '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,'''),
       TO_DATE(g.acq_date || g.acq_time, 'YYYY-MM-DDHH24MI'),
       TO_NUMBER(g.brightness, '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,'''),
       TO_NUMBER(g.bright_t31, '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,'''),
       TO_NUMBER(g.scan,       '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,'''),
       TO_NUMBER(g.track,      '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,'''),
       TO_NUMBER(g.frp,        '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,'''),
       TO_NUMBER(g.confidence, '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,'''),
       g.daynight
FROM   stg_modis_raw g
JOIN   import_batch b ON b.source_file = 'modis_' || SUBSTR(g.acq_date, 1, 4) || '_Rwanda.csv'
JOIN   satellite    s ON s.satellite_name = g.satellite;

-- 10. SAMPLE OPERATIONAL DATA: one alert per satellite pass that has a detection with confidence >= 80,
--     the nearest post (simple squared-degree distance) is dispatched, with a two-ranger team.
--     Half of the alerts are closed with a controlled outcome. Phase V procedures replace this logic.
DECLARE
  v_n        PLS_INTEGER := 0;
  v_closed   PLS_INTEGER;
  v_rank     PLS_INTEGER;
  v_alert_id fire_alert.alert_id%TYPE;
  v_resp_id  alert_response.response_id%TYPE;
  v_post_id  ranger_post.post_id%TYPE;
  v_risk     VARCHAR2(10);
  v_opened   DATE;
BEGIN
  FOR p IN (SELECT acq_datetime, satellite_id, MAX(frp_mw) AS max_frp,
                   AVG(latitude) AS lat, AVG(longitude) AS lon
              FROM hotspot_detection
             GROUP BY acq_datetime, satellite_id
            HAVING MAX(confidence) >= 80
             ORDER BY acq_datetime, satellite_id) LOOP
    v_n      := v_n + 1;
    v_closed := CASE WHEN MOD(v_n, 2) = 0 THEN 1 ELSE 0 END;
    v_opened := p.acq_datetime + 30/1440;
    v_risk   := CASE WHEN p.max_frp >= 100 THEN 'CRITICAL'
                     WHEN p.max_frp >= 50  THEN 'HIGH'
                     WHEN p.max_frp >= 20  THEN 'MEDIUM'
                     ELSE 'LOW' END;

    INSERT INTO fire_alert (risk_level, status, opened_at, closed_at, closure_note)
    VALUES (v_risk,
            CASE WHEN v_closed = 1 THEN 'CLOSED' ELSE 'DISPATCHED' END,
            v_opened,
            CASE WHEN v_closed = 1 THEN v_opened + 4/24 END,
            CASE WHEN v_closed = 1 THEN 'Fire controlled (sample data)' END)
    RETURNING alert_id INTO v_alert_id;

    UPDATE hotspot_detection SET alert_id = v_alert_id
     WHERE acq_datetime = p.acq_datetime AND satellite_id = p.satellite_id;

    SELECT post_id INTO v_post_id
      FROM (SELECT post_id FROM ranger_post
             ORDER BY POWER(latitude - p.lat, 2) + POWER(longitude - p.lon, 2))
     WHERE ROWNUM = 1;

    INSERT INTO alert_response (alert_id, post_id, dispatched_at, arrived_at, outcome)
    VALUES (v_alert_id, v_post_id, v_opened + 15/1440,
            CASE WHEN v_closed = 1 THEN v_opened + 75/1440 END,
            CASE WHEN v_closed = 1 THEN 'CONTROLLED' END)
    RETURNING response_id INTO v_resp_id;

    v_rank := 0;
    FOR r IN (SELECT ranger_id FROM ranger WHERE post_id = v_post_id ORDER BY ranger_id FETCH FIRST 2 ROWS ONLY) LOOP
      v_rank := v_rank + 1;
      INSERT INTO response_ranger (response_id, ranger_id, role_on_team)
      VALUES (v_resp_id, r.ranger_id, CASE WHEN v_rank = 1 THEN 'LEADER' ELSE 'MEMBER' END);
    END LOOP;
  END LOOP;
  DBMS_OUTPUT.PUT_LINE(v_n || ' alerts created');
END;
/

COMMIT;

-- Row counts of every table
SELECT 'import_batch' AS tbl, COUNT(*) AS n FROM import_batch UNION ALL
SELECT 'satellite', COUNT(*) FROM satellite UNION ALL
SELECT 'detection_type', COUNT(*) FROM detection_type UNION ALL
SELECT 'district', COUNT(*) FROM district UNION ALL
SELECT 'protected_area', COUNT(*) FROM protected_area UNION ALL
SELECT 'protected_area_district', COUNT(*) FROM protected_area_district UNION ALL
SELECT 'ranger_post', COUNT(*) FROM ranger_post UNION ALL
SELECT 'ranger', COUNT(*) FROM ranger UNION ALL
SELECT 'hotspot_detection', COUNT(*) FROM hotspot_detection UNION ALL
SELECT 'fire_alert', COUNT(*) FROM fire_alert UNION ALL
SELECT 'alert_response', COUNT(*) FROM alert_response UNION ALL
SELECT 'response_ranger', COUNT(*) FROM response_ranger;

-- Collect optimizer statistics for the execution-plan comparison later
EXEC DBMS_STATS.GATHER_SCHEMA_STATS(USER);
