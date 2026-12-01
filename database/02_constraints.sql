-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : XXX   (EDIT: mon, tue, wed or thu)
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : 02_constraints.sql (Phase IV, Task 3 and 4: keys, checks, foreign keys and delete rules)
-- Run as  : shema_admin, connected to my PDB (<group>_20251sen313_shema_fire_db)
-- ============================================================================
SET ECHO ON

-- Every constraint is created ENABLE VALIDATE. Index-backed constraints use the Phase III index tablespace.

-- 1. PRIMARY KEYS
ALTER TABLE import_batch ADD CONSTRAINT pk_import_batch PRIMARY KEY (batch_id) USING INDEX TABLESPACE wildfire_idx ENABLE VALIDATE;
ALTER TABLE satellite ADD CONSTRAINT pk_satellite PRIMARY KEY (satellite_id) USING INDEX TABLESPACE wildfire_idx ENABLE VALIDATE;
ALTER TABLE detection_type ADD CONSTRAINT pk_detection_type PRIMARY KEY (type_code) USING INDEX TABLESPACE wildfire_idx ENABLE VALIDATE;
ALTER TABLE district ADD CONSTRAINT pk_district PRIMARY KEY (district_id) USING INDEX TABLESPACE wildfire_idx ENABLE VALIDATE;
ALTER TABLE protected_area ADD CONSTRAINT pk_protected_area PRIMARY KEY (area_id) USING INDEX TABLESPACE wildfire_idx ENABLE VALIDATE;
ALTER TABLE protected_area_district ADD CONSTRAINT pk_protected_area_district PRIMARY KEY (area_id, district_id) USING INDEX TABLESPACE wildfire_idx ENABLE VALIDATE;
ALTER TABLE ranger_post ADD CONSTRAINT pk_ranger_post PRIMARY KEY (post_id) USING INDEX TABLESPACE wildfire_idx ENABLE VALIDATE;
ALTER TABLE ranger ADD CONSTRAINT pk_ranger PRIMARY KEY (ranger_id) USING INDEX TABLESPACE wildfire_idx ENABLE VALIDATE;
ALTER TABLE fire_alert ADD CONSTRAINT pk_fire_alert PRIMARY KEY (alert_id) USING INDEX TABLESPACE wildfire_idx ENABLE VALIDATE;
ALTER TABLE hotspot_detection ADD CONSTRAINT pk_hotspot_detection PRIMARY KEY (detection_id) USING INDEX TABLESPACE wildfire_idx ENABLE VALIDATE;
ALTER TABLE alert_response ADD CONSTRAINT pk_alert_response PRIMARY KEY (response_id) USING INDEX TABLESPACE wildfire_idx ENABLE VALIDATE;
ALTER TABLE response_ranger ADD CONSTRAINT pk_response_ranger PRIMARY KEY (response_id, ranger_id) USING INDEX TABLESPACE wildfire_idx ENABLE VALIDATE;

-- 2. UNIQUE
ALTER TABLE import_batch ADD CONSTRAINT uq_import_batch_source_file UNIQUE (source_file) USING INDEX TABLESPACE wildfire_idx ENABLE VALIDATE;  -- A file is registered only once
ALTER TABLE satellite ADD CONSTRAINT uq_satellite_satellite_name UNIQUE (satellite_name) USING INDEX TABLESPACE wildfire_idx ENABLE VALIDATE;  -- Each satellite appears once
ALTER TABLE district ADD CONSTRAINT uq_district_district_name UNIQUE (district_name) USING INDEX TABLESPACE wildfire_idx ENABLE VALIDATE;  -- A district appears once
ALTER TABLE protected_area ADD CONSTRAINT uq_protected_area_area_name UNIQUE (area_name) USING INDEX TABLESPACE wildfire_idx ENABLE VALIDATE;  -- An area appears once
ALTER TABLE ranger_post ADD CONSTRAINT uq_ranger_post_post_name UNIQUE (post_name) USING INDEX TABLESPACE wildfire_idx ENABLE VALIDATE;  -- A post name appears once
ALTER TABLE ranger ADD CONSTRAINT uq_ranger_ranger_code UNIQUE (ranger_code) USING INDEX TABLESPACE wildfire_idx ENABLE VALIDATE;  -- A code identifies one ranger
ALTER TABLE hotspot_detection ADD CONSTRAINT uq_hotspot_detection_natural_key UNIQUE (satellite_id, latitude, longitude, acq_datetime) USING INDEX TABLESPACE wildfire_idx ENABLE VALIDATE;  -- The same pixel at the same time is stored once

-- 3. CHECK
ALTER TABLE import_batch ADD CONSTRAINT ck_import_batch_record_count CHECK (record_count >= 0) ENABLE VALIDATE;  -- A load cannot contain a negative number of rows
ALTER TABLE detection_type ADD CONSTRAINT ck_detection_type_type_code CHECK (type_code BETWEEN 0 AND 3) ENABLE VALIDATE;  -- FIRMS only defines codes 0, 1, 2 and 3
ALTER TABLE district ADD CONSTRAINT ck_district_province CHECK (province IN ('Kigali City','Southern','Western','Northern','Eastern')) ENABLE VALIDATE;  -- Only Rwanda's five provinces are valid
ALTER TABLE district ADD CONSTRAINT ck_district_centre_latitude CHECK (centre_latitude BETWEEN -3.0 AND -0.9) ENABLE VALIDATE;  -- Keeps coordinates inside Rwanda
ALTER TABLE district ADD CONSTRAINT ck_district_centre_longitude CHECK (centre_longitude BETWEEN 28.7 AND 31.1) ENABLE VALIDATE;  -- Keeps coordinates inside Rwanda
ALTER TABLE protected_area ADD CONSTRAINT ck_protected_area_area_type CHECK (area_type IN ('NATIONAL_PARK','FOREST_RESERVE','WETLAND','OTHER')) ENABLE VALIDATE;  -- Stops free-text spellings of the type
ALTER TABLE ranger_post ADD CONSTRAINT ck_ranger_post_latitude CHECK (latitude BETWEEN -3.0 AND -0.9) ENABLE VALIDATE;  -- Keeps the post inside Rwanda
ALTER TABLE ranger_post ADD CONSTRAINT ck_ranger_post_longitude CHECK (longitude BETWEEN 28.7 AND 31.1) ENABLE VALIDATE;  -- Keeps the post inside Rwanda
ALTER TABLE ranger ADD CONSTRAINT ck_ranger_status CHECK (status IN ('ACTIVE','INACTIVE')) ENABLE VALIDATE;  -- Only two valid states
ALTER TABLE fire_alert ADD CONSTRAINT ck_fire_alert_risk_level CHECK (risk_level IN ('LOW','MEDIUM','HIGH','CRITICAL')) ENABLE VALIDATE;  -- Fixed list of risk levels
ALTER TABLE fire_alert ADD CONSTRAINT ck_fire_alert_status CHECK (status IN ('OPEN','DISPATCHED','RESPONDED','CLOSED')) ENABLE VALIDATE;  -- Fixed list of statuses
ALTER TABLE fire_alert ADD CONSTRAINT ck_fire_alert_closed_at CHECK (closed_at IS NULL OR closed_at >= opened_at) ENABLE VALIDATE;  -- An alert cannot close before it opened
ALTER TABLE fire_alert ADD CONSTRAINT ck_fire_alert_closed_consistency CHECK ((status = 'CLOSED' AND closed_at IS NOT NULL) OR (status <> 'CLOSED' AND closed_at IS NULL)) ENABLE VALIDATE;  -- CLOSED and a closing time must go together
ALTER TABLE hotspot_detection ADD CONSTRAINT ck_hotspot_detection_latitude CHECK (latitude BETWEEN -3.0 AND -0.9) ENABLE VALIDATE;  -- Rejects coordinates outside Rwanda
ALTER TABLE hotspot_detection ADD CONSTRAINT ck_hotspot_detection_longitude CHECK (longitude BETWEEN 28.7 AND 31.1) ENABLE VALIDATE;  -- Rejects coordinates outside Rwanda
ALTER TABLE hotspot_detection ADD CONSTRAINT ck_hotspot_detection_brightness_k CHECK (brightness_k > 0) ENABLE VALIDATE;  -- A temperature in Kelvin is positive
ALTER TABLE hotspot_detection ADD CONSTRAINT ck_hotspot_detection_scan_km CHECK (scan_km > 0) ENABLE VALIDATE;  -- A pixel size is positive
ALTER TABLE hotspot_detection ADD CONSTRAINT ck_hotspot_detection_track_km CHECK (track_km > 0) ENABLE VALIDATE;  -- A pixel size is positive
ALTER TABLE hotspot_detection ADD CONSTRAINT ck_hotspot_detection_frp_mw CHECK (frp_mw >= 0) ENABLE VALIDATE;  -- Radiative power cannot be negative
ALTER TABLE hotspot_detection ADD CONSTRAINT ck_hotspot_detection_confidence CHECK (confidence BETWEEN 0 AND 100) ENABLE VALIDATE;  -- Confidence is a percentage
ALTER TABLE hotspot_detection ADD CONSTRAINT ck_hotspot_detection_day_night CHECK (day_night IN ('D','N')) ENABLE VALIDATE;  -- Only day or night
ALTER TABLE alert_response ADD CONSTRAINT ck_alert_response_outcome CHECK (outcome IN ('CONTROLLED','FALSE_ALARM','UNREACHABLE','ONGOING')) ENABLE VALIDATE;  -- Fixed list of outcomes
ALTER TABLE alert_response ADD CONSTRAINT ck_alert_response_arrived_at CHECK (arrived_at IS NULL OR arrived_at >= dispatched_at) ENABLE VALIDATE;  -- A team cannot arrive before it was sent
ALTER TABLE response_ranger ADD CONSTRAINT ck_response_ranger_role_on_team CHECK (role_on_team IN ('LEADER','MEMBER')) ENABLE VALIDATE;  -- Only two valid roles

-- 4. FOREIGN KEYS with delete rules (parent tables already exist and have primary keys)
ALTER TABLE protected_area_district ADD CONSTRAINT fk_protected_area_district_protected_area FOREIGN KEY (area_id) REFERENCES protected_area (area_id) ON DELETE CASCADE ENABLE VALIDATE;  -- CASCADE: A link row is meaningless without its area
ALTER TABLE protected_area_district ADD CONSTRAINT fk_protected_area_district_district FOREIGN KEY (district_id) REFERENCES district (district_id) ON DELETE CASCADE ENABLE VALIDATE;  -- CASCADE: A link row is meaningless without its district
ALTER TABLE ranger_post ADD CONSTRAINT fk_ranger_post_district FOREIGN KEY (district_id) REFERENCES district (district_id) ENABLE VALIDATE;  -- NO ACTION: A district with posts must not be deleted by accident
ALTER TABLE ranger_post ADD CONSTRAINT fk_ranger_post_protected_area FOREIGN KEY (area_id) REFERENCES protected_area (area_id) ON DELETE SET NULL ENABLE VALIDATE;  -- SET NULL: If an area is removed, its posts stay on record without an area
ALTER TABLE ranger ADD CONSTRAINT fk_ranger_ranger_post FOREIGN KEY (post_id) REFERENCES ranger_post (post_id) ENABLE VALIDATE;  -- NO ACTION: A post that still has rangers cannot be deleted
ALTER TABLE hotspot_detection ADD CONSTRAINT fk_hotspot_detection_import_batch FOREIGN KEY (batch_id) REFERENCES import_batch (batch_id) ENABLE VALIDATE;  -- NO ACTION: Detection history must never vanish because a batch record was deleted
ALTER TABLE hotspot_detection ADD CONSTRAINT fk_hotspot_detection_satellite FOREIGN KEY (satellite_id) REFERENCES satellite (satellite_id) ENABLE VALIDATE;  -- NO ACTION: A satellite with detections must not be deleted
ALTER TABLE hotspot_detection ADD CONSTRAINT fk_hotspot_detection_detection_type FOREIGN KEY (type_code) REFERENCES detection_type (type_code) ENABLE VALIDATE;  -- NO ACTION: A code in use must not be deleted
ALTER TABLE hotspot_detection ADD CONSTRAINT fk_hotspot_detection_fire_alert FOREIGN KEY (alert_id) REFERENCES fire_alert (alert_id) ON DELETE SET NULL ENABLE VALIDATE;  -- SET NULL: Satellite observations stay on record if an alert is deleted
ALTER TABLE alert_response ADD CONSTRAINT fk_alert_response_fire_alert FOREIGN KEY (alert_id) REFERENCES fire_alert (alert_id) ON DELETE CASCADE ENABLE VALIDATE;  -- CASCADE: A response cannot exist without its alert
ALTER TABLE alert_response ADD CONSTRAINT fk_alert_response_ranger_post FOREIGN KEY (post_id) REFERENCES ranger_post (post_id) ENABLE VALIDATE;  -- NO ACTION: Response history must keep its post
ALTER TABLE response_ranger ADD CONSTRAINT fk_response_ranger_alert_response FOREIGN KEY (response_id) REFERENCES alert_response (response_id) ON DELETE CASCADE ENABLE VALIDATE;  -- CASCADE: Team rows go with their response
ALTER TABLE response_ranger ADD CONSTRAINT fk_response_ranger_ranger FOREIGN KEY (ranger_id) REFERENCES ranger (ranger_id) ENABLE VALIDATE;  -- NO ACTION: A ranger who joined a response stays on record (set INACTIVE instead)

-- DEFAULT values are set in 01_create_tables.sql: load_date, status (alert and ranger), opened_at, dispatched_at, role_on_team.
