-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : XXX   (EDIT: mon, tue, wed or thu)
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : 03_indexes.sql (Phase IV, Task 5: indexes in the index tablespace)
-- Run as  : shema_admin, connected to my PDB (<group>_20251sen313_shema_fire_db)
-- ============================================================================
SET ECHO ON

-- 1. Foreign-key indexes (Oracle does not create them). Primary keys and unique constraints already have indexes (02_constraints.sql).
CREATE INDEX idx_hotspot_detection_batch_id ON hotspot_detection (batch_id) TABLESPACE wildfire_idx;  -- Foreign key to IMPORT_BATCH: joins and deletes on the parent
CREATE INDEX idx_hotspot_detection_type_code ON hotspot_detection (type_code) TABLESPACE wildfire_idx;  -- Foreign key to DETECTION_TYPE
CREATE INDEX idx_hotspot_detection_alert_id ON hotspot_detection (alert_id) TABLESPACE wildfire_idx;  -- Foreign key to FIRE_ALERT: finds all detections of one alert, and keeps ON DELETE SET NULL fast
CREATE INDEX idx_alert_response_alert_id ON alert_response (alert_id) TABLESPACE wildfire_idx;  -- Foreign key to FIRE_ALERT: ON DELETE CASCADE scans this column
CREATE INDEX idx_alert_response_post_id ON alert_response (post_id) TABLESPACE wildfire_idx;  -- Foreign key to RANGER_POST: response history per post
CREATE INDEX idx_response_ranger_ranger_id ON response_ranger (ranger_id) TABLESPACE wildfire_idx;  -- Foreign key to RANGER (response_id is already the first column of the primary key)
CREATE INDEX idx_ranger_post_id ON ranger (post_id) TABLESPACE wildfire_idx;  -- Foreign key to RANGER_POST: list the rangers of a post
CREATE INDEX idx_ranger_post_district_id ON ranger_post (district_id) TABLESPACE wildfire_idx;  -- Foreign key to DISTRICT
CREATE INDEX idx_ranger_post_area_id ON ranger_post (area_id) TABLESPACE wildfire_idx;  -- Foreign key to PROTECTED_AREA: keeps ON DELETE SET NULL fast
CREATE INDEX idx_protected_area_district_district_id ON protected_area_district (district_id) TABLESPACE wildfire_idx;  -- Foreign key to DISTRICT (area_id is already the first column of the primary key)

-- 2. Composite index: reports filter by date range and then by confidence
CREATE INDEX idx_hotspot_detection_acq_conf ON hotspot_detection (acq_datetime, confidence) TABLESPACE wildfire_idx;

-- 3. Function-based index: monthly summaries group and filter on TO_CHAR(acq_datetime, 'YYYY-MM')
CREATE INDEX idx_hotspot_detection_acq_month ON hotspot_detection (TO_CHAR(acq_datetime, 'YYYY-MM')) TABLESPACE wildfire_idx;

-- 4. Open alerts are the most queried; filter by status, then order by opening time
CREATE INDEX idx_fire_alert_status_opened ON fire_alert (status, opened_at) TABLESPACE wildfire_idx;

-- Check that every index is in the index tablespace
SELECT index_name, table_name, tablespace_name, uniqueness FROM user_indexes ORDER BY table_name, index_name;
