-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : 10_validation.sql (Phase IV, Task 10: validate the loaded data)
-- Run as  : shema_admin, connected to my PDB (b_20251sen313_shema_fire_db)
-- ============================================================================
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

-- 1. Staging versus tables. Rows removed during cleaning (steps 4 to 7 in clean_log) explain any difference.
SELECT (SELECT COUNT(*) FROM stg_modis_raw)       AS rows_in_staging_after_cleaning,
       (SELECT COUNT(*) FROM hotspot_detection)   AS rows_in_hotspot_detection,
       (SELECT COUNT(*) FROM stg_modis_raw) - (SELECT COUNT(*) FROM hotspot_detection) AS difference
FROM   dual;
SELECT step_no, step_name, rows_changed FROM clean_log ORDER BY step_no;

-- 2. Rows per batch: record_count in IMPORT_BATCH must match the loaded detections
SELECT b.source_file, b.record_count, COUNT(h.detection_id) AS loaded_rows,
       CASE WHEN b.record_count = COUNT(h.detection_id) THEN 'MATCH' ELSE 'DIFFERENT' END AS result
FROM   import_batch b LEFT JOIN hotspot_detection h ON h.batch_id = b.batch_id
GROUP  BY b.source_file, b.record_count ORDER BY b.source_file;

-- 3. Orphan check: every child row must have its parent (all counts must be 0)
SELECT 'protected_area_district.area_id -> protected_area' AS fk, COUNT(*) AS orphan_rows FROM protected_area_district c WHERE c.area_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM protected_area p WHERE p.area_id = c.area_id)
UNION ALL
SELECT 'protected_area_district.district_id -> district' AS fk, COUNT(*) AS orphan_rows FROM protected_area_district c WHERE c.district_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM district p WHERE p.district_id = c.district_id)
UNION ALL
SELECT 'ranger_post.district_id -> district' AS fk, COUNT(*) AS orphan_rows FROM ranger_post c WHERE c.district_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM district p WHERE p.district_id = c.district_id)
UNION ALL
SELECT 'ranger_post.area_id -> protected_area' AS fk, COUNT(*) AS orphan_rows FROM ranger_post c WHERE c.area_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM protected_area p WHERE p.area_id = c.area_id)
UNION ALL
SELECT 'ranger.post_id -> ranger_post' AS fk, COUNT(*) AS orphan_rows FROM ranger c WHERE c.post_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM ranger_post p WHERE p.post_id = c.post_id)
UNION ALL
SELECT 'hotspot_detection.batch_id -> import_batch' AS fk, COUNT(*) AS orphan_rows FROM hotspot_detection c WHERE c.batch_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM import_batch p WHERE p.batch_id = c.batch_id)
UNION ALL
SELECT 'hotspot_detection.satellite_id -> satellite' AS fk, COUNT(*) AS orphan_rows FROM hotspot_detection c WHERE c.satellite_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM satellite p WHERE p.satellite_id = c.satellite_id)
UNION ALL
SELECT 'hotspot_detection.type_code -> detection_type' AS fk, COUNT(*) AS orphan_rows FROM hotspot_detection c WHERE c.type_code IS NOT NULL AND NOT EXISTS (SELECT 1 FROM detection_type p WHERE p.type_code = c.type_code)
UNION ALL
SELECT 'hotspot_detection.alert_id -> fire_alert' AS fk, COUNT(*) AS orphan_rows FROM hotspot_detection c WHERE c.alert_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM fire_alert p WHERE p.alert_id = c.alert_id)
UNION ALL
SELECT 'alert_response.alert_id -> fire_alert' AS fk, COUNT(*) AS orphan_rows FROM alert_response c WHERE c.alert_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM fire_alert p WHERE p.alert_id = c.alert_id)
UNION ALL
SELECT 'alert_response.post_id -> ranger_post' AS fk, COUNT(*) AS orphan_rows FROM alert_response c WHERE c.post_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM ranger_post p WHERE p.post_id = c.post_id)
UNION ALL
SELECT 'response_ranger.response_id -> alert_response' AS fk, COUNT(*) AS orphan_rows FROM response_ranger c WHERE c.response_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM alert_response p WHERE p.response_id = c.response_id)
UNION ALL
SELECT 'response_ranger.ranger_id -> ranger' AS fk, COUNT(*) AS orphan_rows FROM response_ranger c WHERE c.ranger_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM ranger p WHERE p.ranger_id = c.ranger_id);

-- 4. All constraints enabled and validated (the query must return no rows)
SELECT constraint_name, table_name, status, validated
FROM   user_constraints
WHERE  constraint_type IN ('P','U','C','R') AND (status <> 'ENABLED' OR validated <> 'VALIDATED');
SELECT status, validated, COUNT(*) AS constraints FROM user_constraints WHERE constraint_type IN ('P','U','C','R') GROUP BY status, validated;

-- 5. Row count of the main tables (the main table should hold 100 to 500+ rows)
SELECT COUNT(*) AS hotspot_rows FROM hotspot_detection;
