-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : 03b_fix_tablespaces.sql (Phase III, Task 3: bring existing tablespaces to the required settings)
-- Run as  : shema_admin (DBA role), connected to my PDB
-- ============================================================================
SET ECHO ON
SHOW CON_NAME

-- BEFORE: what the tablespaces look like now
SELECT tablespace_name, 'PERMANENT' AS kind, ROUND(bytes/1024/1024) AS size_mb, autoextensible,
       ROUND(increment_by * 8192/1024/1024) AS next_mb, ROUND(maxbytes/1024/1024) AS max_mb
FROM   dba_data_files WHERE tablespace_name LIKE 'WILDFIRE%'
UNION ALL
SELECT tablespace_name, 'TEMPORARY', ROUND(bytes/1024/1024), autoextensible,
       ROUND(increment_by * 8192/1024/1024), ROUND(maxbytes/1024/1024)
FROM   dba_temp_files WHERE tablespace_name LIKE 'WILDFIRE%'
ORDER  BY 1;

-- Required: data 100M / NEXT 10M / MAX 1G; index 50M / 10M / 500M; temp 50M / 10M / 500M
-- These tablespaces are BIGFILE (the default on Oracle 26ai Free), so RESIZE and AUTOEXTEND are set on the tablespace.
ALTER TABLESPACE wildfire_data RESIZE 100M;
ALTER TABLESPACE wildfire_data AUTOEXTEND ON NEXT 10M MAXSIZE 1G;

ALTER TABLESPACE wildfire_idx RESIZE 50M;
ALTER TABLESPACE wildfire_idx AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

ALTER TABLESPACE wildfire_temp RESIZE 50M;
ALTER TABLESPACE wildfire_temp AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

-- AFTER: must now show the required values
SELECT tablespace_name, 'PERMANENT' AS kind, ROUND(bytes/1024/1024) AS size_mb, autoextensible,
       ROUND(increment_by * 8192/1024/1024) AS next_mb, ROUND(maxbytes/1024/1024) AS max_mb
FROM   dba_data_files WHERE tablespace_name LIKE 'WILDFIRE%'
UNION ALL
SELECT tablespace_name, 'TEMPORARY', ROUND(bytes/1024/1024), autoextensible,
       ROUND(increment_by * 8192/1024/1024), ROUND(maxbytes/1024/1024)
FROM   dba_temp_files WHERE tablespace_name LIKE 'WILDFIRE%'
ORDER  BY 1;

-- If a RESIZE fails because the tablespace is a SMALLFILE one, use the file form instead, for example:
-- ALTER DATABASE DATAFILE '<file name from the BEFORE query>' RESIZE 50M;
-- ALTER DATABASE DATAFILE '<file name>' AUTOEXTEND ON NEXT 10M MAXSIZE 500M;
-- (for temp: ALTER DATABASE TEMPFILE ... instead of DATAFILE)
