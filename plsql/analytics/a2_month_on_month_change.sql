-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : a2_month_on_month_change.sql (LAG)
-- Run as  : shema_admin, connected to my PDB
-- ============================================================================
SET ECHO ON
SET LINESIZE 200
-- BUSINESS QUESTION: How does the number of fire detections change from one month to the next?
-- DECISION: a sharp rise warns that the fire season is starting, so rangers can be put on alert earlier.
-- LAG gives the previous month's count on the same row. Months with no detections do not appear in the data.
WITH monthly AS (
  SELECT TRUNC(acq_datetime, 'MM') AS month_start, COUNT(*) AS hotspots
  FROM   hotspot_detection
  GROUP  BY TRUNC(acq_datetime, 'MM'))
SELECT TO_CHAR(month_start, 'YYYY-MM') AS month,
       hotspots,
       LAG(hotspots) OVER (ORDER BY month_start) AS previous_month,
       hotspots - LAG(hotspots) OVER (ORDER BY month_start) AS change_count,
       ROUND(100 * (hotspots - LAG(hotspots) OVER (ORDER BY month_start))
                 / NULLIF(LAG(hotspots) OVER (ORDER BY month_start), 0), 1) AS pct_change
FROM   monthly
ORDER  BY month_start;
