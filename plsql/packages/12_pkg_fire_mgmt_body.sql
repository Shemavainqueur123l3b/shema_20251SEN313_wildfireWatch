SET ECHO ON

CREATE OR REPLACE PACKAGE BODY pkg_fire_mgmt AS

  ----------------------------------------------------------------------------
  -- PRIVATE (hidden from other users): helpers that are only meaningful inside this package
  ----------------------------------------------------------------------------
  -- Next higher risk level; CRITICAL stays CRITICAL.
  FUNCTION next_level (p_level IN fire_alert.risk_level%TYPE) RETURN fire_alert.risk_level%TYPE IS
  BEGIN
    CASE p_level
      WHEN 'LOW'      THEN RETURN 'MEDIUM';
      WHEN 'MEDIUM'   THEN RETURN 'HIGH';
      WHEN 'HIGH'     THEN RETURN 'CRITICAL';
      WHEN 'CRITICAL' THEN RETURN 'CRITICAL';
    END CASE;
  EXCEPTION
    WHEN CASE_NOT_FOUND THEN
      RAISE_APPLICATION_ERROR(-20109, 'Unknown risk level ' || p_level);
  END next_level;

  -- Writes a line to the output; logging must never break a business transaction.
  PROCEDURE log_msg (p_text IN VARCHAR2) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE(TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') || '  ' || p_text);
  EXCEPTION
    WHEN OTHERS THEN
      NULL;
  END log_msg;

  ----------------------------------------------------------------------------
  -- PUBLIC
  ----------------------------------------------------------------------------
  PROCEDURE handle_new_fire (
    p_acq_datetime IN     hotspot_detection.acq_datetime%TYPE,
    p_satellite_id IN     hotspot_detection.satellite_id%TYPE,
    p_alert_id     OUT    fire_alert.alert_id%TYPE,
    p_post_id      IN OUT ranger_post.post_id%TYPE
  ) IS
    v_response_id alert_response.response_id%TYPE;
  BEGIN
    SAVEPOINT sp_handle_new_fire;
    sp_open_alert(p_acq_datetime, p_satellite_id, p_alert_id);
    sp_assign_post(p_alert_id, p_post_id, v_response_id);
    log_msg('Alert ' || p_alert_id || ' opened and post ' || p_post_id || ' dispatched');
    -- No COMMIT: the caller commits once it is happy with the whole unit.
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK TO SAVEPOINT sp_handle_new_fire;
      p_alert_id := NULL;
      RAISE;
  END handle_new_fire;

  FUNCTION season_of (p_date IN DATE) RETURN VARCHAR2 DETERMINISTIC IS
  BEGIN
    IF p_date IS NULL THEN
      RAISE e_invalid_input;
    END IF;
    RETURN CASE
             WHEN EXTRACT(MONTH FROM p_date) IN (12, 1, 2) THEN 'SHORT DRY'
             WHEN EXTRACT(MONTH FROM p_date) IN (3, 4, 5)  THEN 'LONG RAIN'
             WHEN EXTRACT(MONTH FROM p_date) IN (6, 7, 8)  THEN 'LONG DRY'
             ELSE 'SHORT RAIN'
           END;
  EXCEPTION
    WHEN e_invalid_input THEN
      RAISE_APPLICATION_ERROR(-20109, 'A date is required to find the season');
  END season_of;

  PROCEDURE escalate_unanswered (
    p_hours     IN  NUMBER,
    p_escalated OUT PLS_INTEGER
  ) IS
    v_next_level fire_alert.risk_level%TYPE;
    -- Explicit cursor with FOR UPDATE: each alert is locked and changed one by one
    CURSOR cur_unanswered (cp_cutoff DATE) IS
      SELECT a.alert_id, a.risk_level
        FROM fire_alert a
       WHERE a.status IN ('OPEN', 'DISPATCHED')
         AND a.opened_at < cp_cutoff
         AND a.risk_level <> 'CRITICAL'
         AND NOT EXISTS (SELECT 1 FROM alert_response r
                          WHERE r.alert_id = a.alert_id AND r.arrived_at IS NOT NULL)
         FOR UPDATE OF a.risk_level;
  BEGIN
    p_escalated := 0;
    IF p_hours IS NULL OR p_hours < 0 THEN
      RAISE e_invalid_input;
    END IF;

    FOR rec IN cur_unanswered(SYSDATE - p_hours / 24) LOOP
      v_next_level := next_level(rec.risk_level);
      UPDATE fire_alert SET risk_level = v_next_level WHERE CURRENT OF cur_unanswered;
      p_escalated := p_escalated + 1;
    END LOOP;
    log_msg(p_escalated || ' alert(s) escalated after ' || p_hours || ' hour(s) without arrival');
  EXCEPTION
    WHEN e_invalid_input THEN
      p_escalated := 0;
      RAISE_APPLICATION_ERROR(-20109, 'Hours must be a number of zero or more');
    WHEN OTHERS THEN
      p_escalated := 0;
      RAISE;
  END escalate_unanswered;

  PROCEDURE report_top_districts (
    p_year  IN NUMBER,
    p_top_n IN PLS_INTEGER DEFAULT 5
  ) IS
    -- Window functions: ROW_NUMBER finds the nearest district of every detection, RANK orders districts per season.
    CURSOR cur_rank (cp_year NUMBER, cp_top NUMBER) IS
      SELECT season, district_name, hotspots, season_rank
        FROM (SELECT season, district_name, hotspots,
                     RANK() OVER (PARTITION BY season ORDER BY hotspots DESC) AS season_rank
                FROM (SELECT pkg_fire_mgmt.season_of(acq_datetime) AS season, district_name, COUNT(*) AS hotspots
                        FROM (SELECT h.acq_datetime, d.district_name,
                                     ROW_NUMBER() OVER (PARTITION BY h.detection_id
                                          ORDER BY fn_haversine_km(h.latitude, h.longitude, d.centre_latitude, d.centre_longitude)) AS rn
                                FROM hotspot_detection h
                                CROSS JOIN district d
                               WHERE EXTRACT(YEAR FROM h.acq_datetime) = cp_year)
                       WHERE rn = 1
                       GROUP BY pkg_fire_mgmt.season_of(acq_datetime), district_name))
       WHERE season_rank <= cp_top
       ORDER BY season, season_rank;
    v_row   cur_rank%ROWTYPE;
    v_found PLS_INTEGER := 0;
  BEGIN
    IF p_year IS NULL OR p_year NOT BETWEEN 2000 AND 2100 OR p_top_n IS NULL OR p_top_n < 1 THEN
      RAISE e_invalid_input;
    END IF;

    OPEN cur_rank(p_year, p_top_n);
    LOOP
      FETCH cur_rank INTO v_row;
      EXIT WHEN cur_rank%NOTFOUND;
      v_found := v_found + 1;
      DBMS_OUTPUT.PUT_LINE(RPAD(v_row.season, 11) || ' #' || v_row.season_rank || '  ' ||
                           RPAD(v_row.district_name, 14) || v_row.hotspots || ' hotspots');
    END LOOP;
    CLOSE cur_rank;

    IF v_found = 0 THEN
      DBMS_OUTPUT.PUT_LINE('No detections found for ' || p_year);
    END IF;
  EXCEPTION
    WHEN e_invalid_input THEN
      RAISE_APPLICATION_ERROR(-20109, 'Year must be between 2000 and 2100 and top N at least 1');
    WHEN OTHERS THEN
      IF cur_rank%ISOPEN THEN
        CLOSE cur_rank;
      END IF;
      RAISE;
  END report_top_districts;

END pkg_fire_mgmt;
/
