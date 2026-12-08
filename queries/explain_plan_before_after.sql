-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : explain_plan_before_after.sql (Phase IV, Task 5: execution plan before and after an index)
-- Run as  : shema_admin, connected to my PDB (b_20251sen313_shema_fire_db)
-- ============================================================================
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

-- Query: all detections of one alert. alert_id is a foreign key, so this is also what a cascade or join does.
-- Statistics are needed so the optimizer can judge selectivity.
EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'HOTSPOT_DETECTION');

-- BEFORE: drop the index
DROP INDEX idx_hotspot_detection_alert_id;
EXPLAIN PLAN SET STATEMENT_ID = 'before' FOR
  SELECT * FROM hotspot_detection WHERE alert_id = 5;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'before', 'BASIC +COST'));

-- AFTER: create the index again
CREATE INDEX idx_hotspot_detection_alert_id ON hotspot_detection (alert_id) TABLESPACE wildfire_idx;
EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'HOTSPOT_DETECTION');
EXPLAIN PLAN SET STATEMENT_ID = 'after' FOR
  SELECT * FROM hotspot_detection WHERE alert_id = 5;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'after', 'BASIC +COST'));

-- Expected: before = TABLE ACCESS FULL; after = INDEX RANGE SCAN (the table is small, so if the optimizer still
-- prefers a full scan, say so in your report, or choose an alert_id value that matches few rows).
