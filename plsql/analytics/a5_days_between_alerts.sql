-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : a5_days_between_alerts.sql (LAG and LEAD)
-- Run as  : shema_admin, connected to my PDB
-- ============================================================================
SET ECHO ON
SET LINESIZE 200
-- BUSINESS QUESTION: How many days pass between one alert and the next, and where are the long quiet gaps?
-- DECISION: long gaps show the fire-free period; short gaps show clusters of alerts where staff may be stretched.
-- LAG looks at the previous alert, LEAD at the next one, both ordered by opening time.
SELECT alert_id,
       risk_level,
       opened_at,
       ROUND(opened_at - LAG(opened_at)  OVER (ORDER BY opened_at), 1) AS days_since_previous,
       ROUND(LEAD(opened_at) OVER (ORDER BY opened_at) - opened_at, 1) AS days_until_next
FROM   fire_alert
ORDER  BY opened_at;
