-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : 04_views.sql (Phase IV, Task 6: views)
-- Run as  : shema_admin, connected to my PDB (b_20251sen313_shema_fire_db)
-- ============================================================================
SET ECHO ON

-- 1. REPORTING view: joins four tables into one readable result
CREATE OR REPLACE VIEW vw_hotspot_report AS
SELECT h.detection_id,
       h.acq_datetime,
       h.latitude,
       h.longitude,
       s.satellite_name,
       s.instrument,
       t.type_description,
       h.confidence,
       h.frp_mw,
       h.day_night,
       b.source_file,
       h.alert_id
FROM   hotspot_detection h
JOIN   satellite      s ON s.satellite_id = h.satellite_id
JOIN   detection_type t ON t.type_code    = h.type_code
JOIN   import_batch   b ON b.batch_id     = h.batch_id;
-- Purpose: managers read detections with names instead of numeric keys.

-- 2. SUMMARY view: GROUP BY month and satellite
CREATE OR REPLACE VIEW vw_monthly_hotspot_summary AS
SELECT TO_CHAR(h.acq_datetime, 'YYYY-MM') AS month,
       s.satellite_name,
       COUNT(*)                       AS hotspots,
       ROUND(AVG(h.confidence), 1)    AS avg_confidence,
       ROUND(SUM(h.frp_mw), 1)        AS total_frp_mw,
       MAX(h.frp_mw)                  AS max_frp_mw
FROM   hotspot_detection h
JOIN   satellite s ON s.satellite_id = h.satellite_id
GROUP  BY TO_CHAR(h.acq_datetime, 'YYYY-MM'), s.satellite_name;
-- Purpose: fire frequency and intensity per month (used by seasonal reports and dashboards).

-- 3. PROTECTED view: WITH READ ONLY, so nobody can change detections through it
CREATE OR REPLACE VIEW vw_high_confidence_hotspots AS
SELECT detection_id, acq_datetime, latitude, longitude, confidence, frp_mw, alert_id
FROM   hotspot_detection
WHERE  confidence >= 80
WITH READ ONLY;
-- Why READ ONLY (not CHECK OPTION): this view is only for reading trusted detections. Satellite
-- data must never be edited by hand, so every INSERT, UPDATE or DELETE through the view is refused.

-- 4. Response-time view (extra): minutes between dispatch and arrival per alert
CREATE OR REPLACE VIEW vw_alert_response_time AS
SELECT a.alert_id,
       a.risk_level,
       a.status,
       p.post_name,
       d.district_name,
       r.dispatched_at,
       r.arrived_at,
       ROUND((r.arrived_at - r.dispatched_at) * 24 * 60) AS response_minutes
FROM   fire_alert a
JOIN   alert_response r ON r.alert_id  = a.alert_id
JOIN   ranger_post    p ON p.post_id   = r.post_id
JOIN   district       d ON d.district_id = p.district_id;

-- Query each view
SELECT * FROM vw_hotspot_report            FETCH FIRST 10 ROWS ONLY;
SELECT * FROM vw_monthly_hotspot_summary   ORDER BY month, satellite_name FETCH FIRST 12 ROWS ONLY;
SELECT * FROM vw_high_confidence_hotspots  FETCH FIRST 10 ROWS ONLY;
SELECT * FROM vw_alert_response_time       FETCH FIRST 10 ROWS ONLY;

-- Proof that the protected view refuses changes (expected: ORA-42399 cannot perform a DML operation on a read-only view)
DELETE FROM vw_high_confidence_hotspots WHERE ROWNUM = 1;
ROLLBACK;
