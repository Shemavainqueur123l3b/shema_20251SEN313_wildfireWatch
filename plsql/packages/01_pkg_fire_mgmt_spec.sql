-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : 01_pkg_fire_mgmt_spec.sql (package specification: constants, exceptions, public API)
-- Run as  : shema_admin, connected to my PDB
-- ============================================================================
SET ECHO ON

CREATE OR REPLACE PACKAGE pkg_fire_mgmt AS
  ----------------------------------------------------------------------------
  -- Business values live here, not inside the code (Design question 3).
  -- The coordinate limits must match the CHECK constraints created in Phase IV.
  ----------------------------------------------------------------------------
  c_frp_critical     CONSTANT NUMBER      := 100;       -- fire power (MW) for CRITICAL
  c_frp_high         CONSTANT NUMBER      := 50;        -- fire power (MW) for HIGH
  c_frp_medium       CONSTANT NUMBER      := 20;        -- fire power (MW) for MEDIUM
  c_conf_min_alert   CONSTANT NUMBER      := 80;        -- minimum confidence to open an alert
  c_lat_min          CONSTANT NUMBER      := -3.0;      -- Rwanda bounding box
  c_lat_max          CONSTANT NUMBER      := -0.9;
  c_lon_min          CONSTANT NUMBER      := 28.7;
  c_lon_max          CONSTANT NUMBER      := 31.1;
  c_alert_delay_days CONSTANT NUMBER      := 30/1440;   -- alert opens 30 minutes after the satellite pass
  c_bulk_limit       CONSTANT PLS_INTEGER := 500;       -- rows fetched per round in bulk loading
  c_team_size        CONSTANT PLS_INTEGER := 2;         -- rangers sent with each response

  ----------------------------------------------------------------------------
  -- User-defined exceptions (each mapped to an application error number)
  ----------------------------------------------------------------------------
  e_no_detections      EXCEPTION; PRAGMA EXCEPTION_INIT(e_no_detections,      -20101);
  e_alert_not_found    EXCEPTION; PRAGMA EXCEPTION_INIT(e_alert_not_found,    -20102);
  e_alert_closed       EXCEPTION; PRAGMA EXCEPTION_INIT(e_alert_closed,       -20103);
  e_low_confidence     EXCEPTION; PRAGMA EXCEPTION_INIT(e_low_confidence,     -20104);
  e_unknown_post       EXCEPTION; PRAGMA EXCEPTION_INIT(e_unknown_post,       -20105);
  e_response_not_found EXCEPTION; PRAGMA EXCEPTION_INIT(e_response_not_found, -20106);
  e_invalid_arrival    EXCEPTION; PRAGMA EXCEPTION_INIT(e_invalid_arrival,    -20107);
  e_no_arrival         EXCEPTION; PRAGMA EXCEPTION_INIT(e_no_arrival,         -20108);
  e_invalid_input      EXCEPTION; PRAGMA EXCEPTION_INIT(e_invalid_input,      -20109);
  e_no_posts           EXCEPTION; PRAGMA EXCEPTION_INIT(e_no_posts,           -20110);
  e_no_staging_rows    EXCEPTION; PRAGMA EXCEPTION_INIT(e_no_staging_rows,    -20111);

  ----------------------------------------------------------------------------
  -- Public subprograms
  ----------------------------------------------------------------------------
  -- One transaction unit: open the alert AND send a post, or do neither.
  PROCEDURE handle_new_fire (
    p_acq_datetime IN     hotspot_detection.acq_datetime%TYPE,
    p_satellite_id IN     hotspot_detection.satellite_id%TYPE,
    p_alert_id     OUT    fire_alert.alert_id%TYPE,
    p_post_id      IN OUT ranger_post.post_id%TYPE);

  -- Climate season of a date (used by reports and analytics).
  FUNCTION season_of (p_date IN DATE) RETURN VARCHAR2 DETERMINISTIC;

  -- Raise the risk level of alerts nobody has reached after p_hours hours.
  PROCEDURE escalate_unanswered (
    p_hours     IN  NUMBER,
    p_escalated OUT PLS_INTEGER);

  -- Print the top districts per season for a year.
  PROCEDURE report_top_districts (
    p_year  IN NUMBER,
    p_top_n IN PLS_INTEGER DEFAULT 5);
END pkg_fire_mgmt;
/
SHOW ERRORS
