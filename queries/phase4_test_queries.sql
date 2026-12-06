-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : phase4_test_queries.sql (Phase IV, Task 10: joins, GROUP BY, subqueries, views)
-- Run as  : shema_admin, connected to my PDB (b_20251sen313_shema_fire_db)
-- ============================================================================
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

-- JOIN 1: detections with satellite and type (4 tables)
SELECT h.detection_id, h.acq_datetime, s.satellite_name, t.type_description, h.confidence, h.frp_mw
FROM   hotspot_detection h
JOIN   satellite s ON s.satellite_id = h.satellite_id
JOIN   detection_type t ON t.type_code = h.type_code
ORDER  BY h.frp_mw DESC FETCH FIRST 10 ROWS ONLY;

-- JOIN 2: alerts with the post and district that responded
SELECT a.alert_id, a.risk_level, a.status, p.post_name, d.district_name, d.province
FROM   fire_alert a
JOIN   alert_response r ON r.alert_id = a.alert_id
JOIN   ranger_post p ON p.post_id = r.post_id
JOIN   district d ON d.district_id = p.district_id
ORDER  BY a.alert_id FETCH FIRST 15 ROWS ONLY;

-- JOIN 3 (many-to-many): the team of each response
SELECT r.response_id, rg.ranger_code, rr.role_on_team, p.post_name
FROM   response_ranger rr
JOIN   alert_response r ON r.response_id = rr.response_id
JOIN   ranger rg ON rg.ranger_id = rr.ranger_id
JOIN   ranger_post p ON p.post_id = rg.post_id
ORDER  BY r.response_id, rr.role_on_team FETCH FIRST 15 ROWS ONLY;

-- GROUP BY 1: detections per year and satellite
SELECT TO_CHAR(h.acq_datetime, 'YYYY') AS year, s.satellite_name, COUNT(*) AS hotspots, ROUND(AVG(h.frp_mw), 1) AS avg_frp
FROM   hotspot_detection h JOIN satellite s ON s.satellite_id = h.satellite_id
GROUP  BY TO_CHAR(h.acq_datetime, 'YYYY'), s.satellite_name ORDER BY 1, 2;

-- GROUP BY 2: fire months (dry-season pattern)
SELECT TO_CHAR(acq_datetime, 'MM') AS month_no, COUNT(*) AS hotspots
FROM   hotspot_detection GROUP BY TO_CHAR(acq_datetime, 'MM') ORDER BY 1;

-- GROUP BY 3: alerts per risk level and status
SELECT risk_level, status, COUNT(*) AS alerts FROM fire_alert GROUP BY risk_level, status ORDER BY 1, 2;

-- GROUP BY with HAVING: posts that answered more than 3 alerts
SELECT p.post_name, COUNT(*) AS responses
FROM   alert_response r JOIN ranger_post p ON p.post_id = r.post_id
GROUP  BY p.post_name HAVING COUNT(*) > 3 ORDER BY responses DESC;

-- SUBQUERY 1: detections hotter than the average fire radiative power
SELECT detection_id, acq_datetime, frp_mw FROM hotspot_detection
WHERE  frp_mw > (SELECT AVG(frp_mw) FROM hotspot_detection) ORDER BY frp_mw DESC FETCH FIRST 10 ROWS ONLY;

-- SUBQUERY 2: posts that never responded to an alert (NOT EXISTS)
SELECT p.post_name FROM ranger_post p
WHERE  NOT EXISTS (SELECT 1 FROM alert_response r WHERE r.post_id = p.post_id);

-- SUBQUERY 3: alerts whose detections include confidence 100
SELECT alert_id, risk_level FROM fire_alert
WHERE  alert_id IN (SELECT alert_id FROM hotspot_detection WHERE confidence = 100);

-- VIEWS
SELECT * FROM vw_hotspot_report FETCH FIRST 5 ROWS ONLY;
SELECT * FROM vw_monthly_hotspot_summary ORDER BY month, satellite_name FETCH FIRST 10 ROWS ONLY;
SELECT * FROM vw_high_confidence_hotspots FETCH FIRST 5 ROWS ONLY;
SELECT * FROM vw_alert_response_time WHERE response_minutes IS NOT NULL FETCH FIRST 5 ROWS ONLY;
