-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : a4_top_detections_per_year.sql (ROW_NUMBER and DENSE_RANK)
-- Run as  : shema_admin, connected to my PDB
-- ============================================================================
SET ECHO ON
SET LINESIZE 200
-- BUSINESS QUESTION: Which are the three most intense detections of each year?
-- DECISION: review these fires first to learn where and when the worst fires happen, and to check the response they received.
-- ROW_NUMBER gives a unique order; DENSE_RANK shows ties (equal fire power share a rank).
SELECT *
FROM  (SELECT EXTRACT(YEAR FROM acq_datetime) AS yr, detection_id, acq_datetime, latitude, longitude, frp_mw, confidence,
              ROW_NUMBER() OVER (PARTITION BY EXTRACT(YEAR FROM acq_datetime) ORDER BY frp_mw DESC, detection_id) AS row_no,
              DENSE_RANK() OVER (PARTITION BY EXTRACT(YEAR FROM acq_datetime) ORDER BY frp_mw DESC) AS tie_rank
       FROM   hotspot_detection)
WHERE row_no <= 3
ORDER BY yr, row_no;
