-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- ============================================================================
-- Script  : 05_verify.sql  (Phase III, Task 6: verification)
-- Run as  : SYSDBA in the CDB root; the script switches into my PDB. Spool the output or take screenshots.
-- ============================================================================
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
COLUMN name FORMAT A40
COLUMN con_name FORMAT A32
COLUMN username FORMAT A20
COLUMN tablespace_name FORMAT A20
COLUMN default_tablespace FORMAT A20
COLUMN temporary_tablespace FORMAT A20

DEFINE grp = b
DEFINE pdb_name = &grp._20251sen313_shema_fire_db

SPOOL ../../screenshots/05_verify_output.txt

-- 1. My PDB exists and is open (from the root)
ALTER SESSION SET CONTAINER = CDB$ROOT;
SELECT con_id, name, open_mode, restricted FROM v$pdbs WHERE name = UPPER('&pdb_name');
SELECT con_name, state FROM dba_pdb_saved_states WHERE con_name = UPPER('&pdb_name');

-- 2. Archive log mode of the database (a CDB-level setting)
SELECT name, log_mode FROM v$database;

-- Everything below is inside my PDB
ALTER SESSION SET CONTAINER = &pdb_name;
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS con_name,
       TO_CHAR(SYSTIMESTAMP, 'YYYY-MM-DD HH24:MI:SS') AS run_at
FROM dual;

-- 3. Admin user: default and temporary tablespaces, and quotas
SELECT username, default_tablespace, temporary_tablespace, account_status
FROM dba_users WHERE username = 'SHEMA_ADMIN';
SELECT tablespace_name, ROUND(bytes/1024/1024) AS used_mb, DECODE(max_bytes, -1, 'UNLIMITED', TO_CHAR(ROUND(max_bytes/1024/1024))) AS quota_mb
FROM dba_ts_quotas WHERE username = 'SHEMA_ADMIN';

-- 4. Each tablespace: size, autoextend, next increment and maximum size
SELECT f.tablespace_name, 'PERMANENT' AS kind,
       ROUND(f.bytes/1024/1024) AS size_mb, f.autoextensible,
       ROUND(f.increment_by * t.block_size/1024/1024) AS next_mb,
       ROUND(f.maxbytes/1024/1024) AS max_mb
FROM dba_data_files f JOIN dba_tablespaces t ON t.tablespace_name = f.tablespace_name
WHERE f.tablespace_name LIKE 'WILDFIRE%'
UNION ALL
SELECT f.tablespace_name, 'TEMPORARY',
       ROUND(f.bytes/1024/1024), f.autoextensible,
       ROUND(f.increment_by * t.block_size/1024/1024),
       ROUND(f.maxbytes/1024/1024)
FROM dba_temp_files f JOIN dba_tablespaces t ON t.tablespace_name = f.tablespace_name
WHERE f.tablespace_name LIKE 'WILDFIRE%'
ORDER BY 1;

SPOOL OFF
