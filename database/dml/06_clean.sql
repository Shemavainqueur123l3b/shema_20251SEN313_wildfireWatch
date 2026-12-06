-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : 06_clean.sql (Phase IV, Task 8: clean the staging data and record rows changed)
-- Run as  : shema_admin, connected to my PDB (b_20251sen313_shema_fire_db)
-- ============================================================================
SET ECHO ON
SET SERVEROUTPUT ON

DELETE FROM clean_log;

DECLARE
  PROCEDURE log_step (p_no NUMBER, p_name VARCHAR2, p_rows NUMBER) IS
  BEGIN
    INSERT INTO clean_log (step_no, step_name, rows_changed) VALUES (p_no, p_name, p_rows);
    DBMS_OUTPUT.PUT_LINE('Step ' || p_no || ': ' || p_name || ' -> ' || p_rows || ' rows');
  END;
BEGIN
  -- 1. Trim leading and trailing spaces in all 15 columns
  UPDATE stg_modis_raw SET latitude = TRIM(latitude),
         longitude = TRIM(longitude),
         brightness = TRIM(brightness),
         scan = TRIM(scan),
         track = TRIM(track),
         acq_date = TRIM(acq_date),
         acq_time = TRIM(acq_time),
         satellite = TRIM(satellite),
         instrument = TRIM(instrument),
         confidence = TRIM(confidence),
         version = TRIM(version),
         bright_t31 = TRIM(bright_t31),
         frp = TRIM(frp),
         daynight = TRIM(daynight),
         type = TRIM(type)
   WHERE latitude <> TRIM(latitude)
      OR longitude <> TRIM(longitude)
      OR brightness <> TRIM(brightness)
      OR scan <> TRIM(scan)
      OR track <> TRIM(track)
      OR acq_date <> TRIM(acq_date)
      OR acq_time <> TRIM(acq_time)
      OR satellite <> TRIM(satellite)
      OR instrument <> TRIM(instrument)
      OR confidence <> TRIM(confidence)
      OR version <> TRIM(version)
      OR bright_t31 <> TRIM(bright_t31)
      OR frp <> TRIM(frp)
      OR daynight <> TRIM(daynight)
      OR type <> TRIM(type);
  log_step(1, 'Trim spaces (rows changed)', SQL%ROWCOUNT);

  -- 2. Standardise spelling and case: satellite = Aqua / Terra, instrument and day/night in capitals
  UPDATE stg_modis_raw
     SET satellite = INITCAP(satellite), instrument = UPPER(instrument), daynight = UPPER(daynight)
   WHERE satellite <> INITCAP(satellite) OR instrument <> UPPER(instrument) OR daynight <> UPPER(daynight);
  log_step(2, 'Standardise case of satellite, instrument, daynight', SQL%ROWCOUNT);

  -- 3. Restore leading zeros lost by spreadsheets (715 -> 0715)
  UPDATE stg_modis_raw SET acq_time = LPAD(acq_time, 4, '0') WHERE LENGTH(acq_time) < 4;
  log_step(3, 'Pad acq_time to 4 digits', SQL%ROWCOUNT);

  -- 4. Remove exact duplicate rows (keep the first)
  DELETE FROM stg_modis_raw
   WHERE ROWID IN (SELECT rid FROM (SELECT ROWID AS rid,
                                           ROW_NUMBER() OVER (PARTITION BY latitude, longitude, brightness, scan, track, acq_date, acq_time, satellite, instrument, confidence, version, bright_t31, frp, daynight, type ORDER BY stg_id) AS rn
                                    FROM stg_modis_raw)
                   WHERE rn > 1);
  log_step(4, 'Delete exact duplicate rows', SQL%ROWCOUNT);

  -- 5. Remove duplicates of the natural key (same pixel, same satellite, same time)
  DELETE FROM stg_modis_raw
   WHERE ROWID IN (SELECT rid FROM (SELECT ROWID AS rid,
                                           ROW_NUMBER() OVER (PARTITION BY satellite, latitude, longitude, acq_date, acq_time ORDER BY stg_id) AS rn
                                    FROM stg_modis_raw)
                   WHERE rn > 1);
  log_step(5, 'Delete duplicates of (satellite, latitude, longitude, date, time)', SQL%ROWCOUNT);

  -- 6. Remove rows whose text cannot be converted to a number or a date
  DELETE FROM stg_modis_raw
   WHERE VALIDATE_CONVERSION(latitude AS NUMBER, '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,''') = 0
       OR VALIDATE_CONVERSION(longitude AS NUMBER, '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,''') = 0
       OR VALIDATE_CONVERSION(brightness AS NUMBER, '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,''') = 0
       OR VALIDATE_CONVERSION(scan AS NUMBER, '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,''') = 0
       OR VALIDATE_CONVERSION(track AS NUMBER, '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,''') = 0
       OR VALIDATE_CONVERSION(confidence AS NUMBER, '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,''') = 0
       OR VALIDATE_CONVERSION(bright_t31 AS NUMBER, '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,''') = 0
       OR VALIDATE_CONVERSION(frp AS NUMBER, '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,''') = 0
       OR VALIDATE_CONVERSION(type AS NUMBER, '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,''') = 0
      OR VALIDATE_CONVERSION(acq_date AS DATE, 'YYYY-MM-DD') = 0
      OR NOT REGEXP_LIKE(acq_time, '^([01][0-9]|2[0-3])[0-5][0-9]$');
  log_step(6, 'Delete rows with values that cannot be converted', SQL%ROWCOUNT);

  -- 7. Remove rows that would break a CHECK constraint (outside Rwanda, confidence outside 0-100, bad flags)
  DELETE FROM stg_modis_raw
   WHERE TO_NUMBER(latitude,  '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,''') NOT BETWEEN -3.0 AND -0.9
      OR TO_NUMBER(longitude, '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,''') NOT BETWEEN 28.7 AND 31.1
      OR TO_NUMBER(confidence, '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,''') NOT BETWEEN 0 AND 100
      OR TO_NUMBER(type, '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,''') NOT BETWEEN 0 AND 3
      OR TO_NUMBER(frp, '9999999.9999999', 'NLS_NUMERIC_CHARACTERS=''.,''') < 0
      OR daynight NOT IN ('D', 'N');
  log_step(7, 'Delete rows that would violate CHECK rules', SQL%ROWCOUNT);

  COMMIT;
END;
/
SELECT step_no, step_name, rows_changed FROM clean_log ORDER BY step_no;
SELECT COUNT(*) AS rows_after_cleaning FROM stg_modis_raw;
