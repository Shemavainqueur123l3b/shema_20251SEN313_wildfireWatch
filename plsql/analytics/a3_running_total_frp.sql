-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : a3_running_total_frp.sql (running total with SUM OVER)
-- Run as  : shema_admin, connected to my PDB
-- ============================================================================
SET ECHO ON
SET LINESIZE 200
-- BUSINESS QUESTION: How much fire energy has built up so far in each year, day by day?
-- DECISION: comparing the running total of this year with earlier years shows whether the season is heavier than usual.
-- SUM(SUM(frp)) OVER (...ORDER BY day) adds each day's fire power to the days before it, restarting every year.
SELECT TRUNC(acq_datetime) AS fire_day,
       ROUND(SUM(frp_mw), 1) AS day_frp_mw,
       ROUND(SUM(SUM(frp_mw)) OVER (PARTITION BY EXTRACT(YEAR FROM acq_datetime)
                                    ORDER BY TRUNC(acq_datetime)), 1) AS running_total_frp_mw
FROM   hotspot_detection
GROUP  BY TRUNC(acq_datetime), EXTRACT(YEAR FROM acq_datetime)
ORDER  BY fire_day;
