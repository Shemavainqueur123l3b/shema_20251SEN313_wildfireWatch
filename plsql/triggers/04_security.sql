-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : 04_security.sql
-- Run as  : shema_admin
-- ============================================================================

CREATE ROLE wildfire_reader;
CREATE ROLE wildfire_clerk;
CREATE ROLE wildfire_manager;
CREATE ROLE wildfire_dashboard;

GRANT SELECT ON vw_hotspot_report TO wildfire_reader;
GRANT SELECT ON vw_monthly_hotspot_summary TO wildfire_reader;
GRANT SELECT ON vw_high_confidence_hotspots TO wildfire_reader;
GRANT SELECT ON vw_alert_response_time TO wildfire_reader;

GRANT SELECT ON hotspot_detection TO wildfire_dashboard;
GRANT SELECT ON satellite TO wildfire_dashboard;
GRANT SELECT ON fire_alert TO wildfire_dashboard;
GRANT SELECT ON alert_response TO wildfire_dashboard;
GRANT SELECT ON audit_log TO wildfire_dashboard;

GRANT wildfire_reader TO wildfire_clerk;
GRANT SELECT, INSERT, UPDATE ON hotspot_detection TO wildfire_clerk;
GRANT EXECUTE ON sp_open_alert TO wildfire_clerk;
GRANT EXECUTE ON sp_assign_post TO wildfire_clerk;
GRANT EXECUTE ON sp_record_arrival TO wildfire_clerk;
GRANT EXECUTE ON sp_close_alert TO wildfire_clerk;

GRANT wildfire_clerk TO wildfire_manager;
GRANT SELECT ON audit_log TO wildfire_manager;
GRANT EXECUTE ON pkg_fire_mgmt TO wildfire_manager;

-- Lab-only example user. Replace <strong_password> with a real secret outside lab use.
-- CREATE USER wildfire_app IDENTIFIED BY "<strong_password>";
-- GRANT wildfire_clerk TO wildfire_app;
