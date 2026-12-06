-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : a1_rank_districts_by_season.sql (RANK and ROW_NUMBER)
-- Run as  : shema_admin, connected to my PDB
-- ============================================================================
SET ECHO ON
SET LINESIZE 200
-- BUSINESS QUESTION: In each climate season, which districts have the most fire detections?
-- DECISION: park managers can place extra patrols and fire-awareness campaigns in the top districts before that season starts.
-- Each detection is first matched to its nearest district centre (ROW_NUMBER), then districts are ranked within the season (RANK).
SELECT *
FROM  (SELECT season, district_name, hotspots,
              RANK() OVER (PARTITION BY season ORDER BY hotspots DESC) AS season_rank
       FROM  (SELECT pkg_fire_mgmt.season_of(acq_datetime) AS season, district_name, COUNT(*) AS hotspots
              FROM  (SELECT h.acq_datetime, d.district_name,
                            ROW_NUMBER() OVER (PARTITION BY h.detection_id
                                 ORDER BY fn_haversine_km(h.latitude, h.longitude, d.centre_latitude, d.centre_longitude)) AS rn
                     FROM   hotspot_detection h CROSS JOIN district d)
              WHERE rn = 1
              GROUP BY pkg_fire_mgmt.season_of(acq_datetime), district_name))
WHERE season_rank <= 3
ORDER BY season, season_rank;
