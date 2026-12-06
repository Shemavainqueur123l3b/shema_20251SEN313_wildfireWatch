-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : 11_sp_load_hotspots.sql (procedure: explicit cursor, BULK COLLECT, FORALL)
-- Run as  : shema_admin, connected to my PDB
-- ============================================================================
SET ECHO ON

-- Loads cleaned staging rows of one source file into HOTSPOT_DETECTION in bulk.
-- Why bulk: staging holds hundreds to thousands of rows; fetching and inserting 500 at a time costs far fewer
-- SQL/PL-SQL switches than one INSERT per row. Rows that fail validation or break a constraint (for example a
-- duplicate pixel) are counted and skipped; they do not stop the load.
-- IN : p_source_file (for example modis_2025_Rwanda.csv)   OUT: rows inserted and rows rejected
CREATE OR REPLACE PROCEDURE sp_load_hotspots (
  p_source_file IN  import_batch.source_file%TYPE,
  p_inserted    OUT PLS_INTEGER,
  p_rejected    OUT PLS_INTEGER
) AS
  TYPE t_row IS RECORD (
    satellite_id hotspot_detection.satellite_id%TYPE,
    type_code    hotspot_detection.type_code%TYPE,
    latitude     hotspot_detection.latitude%TYPE,
    longitude    hotspot_detection.longitude%TYPE,
    acq_datetime hotspot_detection.acq_datetime%TYPE,
    brightness_k hotspot_detection.brightness_k%TYPE,
    bright_t31_k hotspot_detection.bright_t31_k%TYPE,
    scan_km      hotspot_detection.scan_km%TYPE,
    track_km     hotspot_detection.track_km%TYPE,
    frp_mw       hotspot_detection.frp_mw%TYPE,
    confidence   hotspot_detection.confidence%TYPE,
    day_night    hotspot_detection.day_night%TYPE);
  TYPE t_rows IS TABLE OF t_row;

  v_rows     t_rows;
  v_valid    t_rows;
  v_batch_id import_batch.batch_id%TYPE;
  v_version  import_batch.product_version%TYPE;
  e_bulk_errors EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_bulk_errors, -24381);

  -- Explicit cursor over the staging rows of this file. Text that cannot be converted becomes NULL
  -- (DEFAULT NULL ON CONVERSION ERROR) and is then rejected by fn_is_valid_detection.
  CURSOR cur_stg IS
    SELECT s.satellite_id,
           TO_NUMBER(g.type DEFAULT NULL ON CONVERSION ERROR, '99', 'NLS_NUMERIC_CHARACTERS=''.,'''),
           TO_NUMBER(g.latitude   DEFAULT NULL ON CONVERSION ERROR, '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,'''),
           TO_NUMBER(g.longitude  DEFAULT NULL ON CONVERSION ERROR, '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,'''),
           TO_DATE(g.acq_date || g.acq_time DEFAULT NULL ON CONVERSION ERROR, 'YYYY-MM-DDHH24MI'),
           TO_NUMBER(g.brightness DEFAULT NULL ON CONVERSION ERROR, '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,'''),
           TO_NUMBER(g.bright_t31 DEFAULT NULL ON CONVERSION ERROR, '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,'''),
           TO_NUMBER(g.scan       DEFAULT NULL ON CONVERSION ERROR, '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,'''),
           TO_NUMBER(g.track      DEFAULT NULL ON CONVERSION ERROR, '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,'''),
           TO_NUMBER(g.frp        DEFAULT NULL ON CONVERSION ERROR, '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,'''),
           TO_NUMBER(g.confidence DEFAULT NULL ON CONVERSION ERROR, '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,'''),
           SUBSTR(g.daynight, 1, 1)
      FROM stg_modis_raw g
      LEFT JOIN satellite s ON s.satellite_name = g.satellite
     WHERE 'modis_' || SUBSTR(g.acq_date, 1, 4) || '_Rwanda.csv' = p_source_file
     ORDER BY g.stg_id;
BEGIN
  p_inserted := 0;
  p_rejected := 0;

  -- Find the batch for this file, or create it from the staging data
  BEGIN
    SELECT batch_id INTO v_batch_id FROM import_batch WHERE source_file = p_source_file;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      SELECT MIN(version) INTO v_version
        FROM stg_modis_raw
       WHERE 'modis_' || SUBSTR(acq_date, 1, 4) || '_Rwanda.csv' = p_source_file;
      IF v_version IS NULL THEN
        RAISE pkg_fire_mgmt.e_no_staging_rows;
      END IF;
      INSERT INTO import_batch (source_file, product_version, record_count)
      VALUES (p_source_file, v_version, 0)
      RETURNING batch_id INTO v_batch_id;
  END;

  OPEN cur_stg;
  LOOP
    FETCH cur_stg BULK COLLECT INTO v_rows LIMIT pkg_fire_mgmt.c_bulk_limit;
    EXIT WHEN v_rows.COUNT = 0;

    v_valid := t_rows();
    FOR i IN 1 .. v_rows.COUNT LOOP
      IF v_rows(i).satellite_id IS NOT NULL
         AND v_rows(i).type_code IS NOT NULL
         AND v_rows(i).acq_datetime IS NOT NULL
         AND fn_is_valid_detection(v_rows(i).latitude, v_rows(i).longitude,
                                   v_rows(i).confidence, v_rows(i).frp_mw) = 'Y' THEN
        v_valid.EXTEND;
        v_valid(v_valid.LAST) := v_rows(i);
      ELSE
        p_rejected := p_rejected + 1;
      END IF;
    END LOOP;

    IF v_valid.COUNT > 0 THEN
      BEGIN
        FORALL i IN 1 .. v_valid.COUNT SAVE EXCEPTIONS
          INSERT INTO hotspot_detection
                 (batch_id, satellite_id, type_code, latitude, longitude, acq_datetime,
                  brightness_k, bright_t31_k, scan_km, track_km, frp_mw, confidence, day_night)
          VALUES (v_batch_id, v_valid(i).satellite_id, v_valid(i).type_code, v_valid(i).latitude,
                  v_valid(i).longitude, v_valid(i).acq_datetime, v_valid(i).brightness_k,
                  v_valid(i).bright_t31_k, v_valid(i).scan_km, v_valid(i).track_km,
                  v_valid(i).frp_mw, v_valid(i).confidence, v_valid(i).day_night);
        p_inserted := p_inserted + v_valid.COUNT;
      EXCEPTION
        WHEN e_bulk_errors THEN
          p_rejected := p_rejected + SQL%BULK_EXCEPTIONS.COUNT;
          p_inserted := p_inserted + v_valid.COUNT - SQL%BULK_EXCEPTIONS.COUNT;
      END;
    END IF;
  END LOOP;
  CLOSE cur_stg;

  UPDATE import_batch
     SET record_count = (SELECT COUNT(*) FROM hotspot_detection WHERE batch_id = v_batch_id)
   WHERE batch_id = v_batch_id;
EXCEPTION
  WHEN pkg_fire_mgmt.e_no_staging_rows THEN
    RAISE_APPLICATION_ERROR(-20111, 'No staging rows found for file ' || p_source_file);
  WHEN OTHERS THEN
    IF cur_stg%ISOPEN THEN
      CLOSE cur_stg;
    END IF;
    p_inserted := 0;
    p_rejected := 0;
    RAISE;
END sp_load_hotspots;
/
SHOW ERRORS
