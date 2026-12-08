-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- ============================================================================
-- Script  : 03_tablespaces.sql  (Phase III, Task 3: tablespaces)
-- Run as  : shema_admin (or SYSDBA) connected to MY PDB
-- ============================================================================
SET ECHO ON
WHENEVER SQLERROR EXIT SQL.SQLCODE

DEFINE grp = b
DEFINE pdb_name = &grp._20251sen313_shema_fire_db

CONNECT shema_admin/shema@//localhost:1521/&pdb_name
SHOW CON_NAME

-- Folder of this PDB's own datafiles, so the new files are created next to them
COLUMN pdb_dir NEW_VALUE pdb_dir NOPRINT
SELECT REGEXP_REPLACE(name, '[^\\/]+$', '') AS pdb_dir
FROM v$datafile
WHERE ROWNUM = 1;
-- (If your CDB uses Oracle Managed Files, you can drop the DATAFILE/TEMPFILE clauses.)

-- Data tablespace: 100M, autoextend 10M, max 1G
CREATE TABLESPACE wildfire_data
  DATAFILE '&pdb_dir.wildfire_data01.dbf' SIZE 100M
  AUTOEXTEND ON NEXT 10M MAXSIZE 1G;

-- Index tablespace: 50M, autoextend 10M, max 500M
CREATE TABLESPACE wildfire_idx
  DATAFILE '&pdb_dir.wildfire_idx01.dbf' SIZE 50M
  AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

-- Temporary tablespace: 50M, autoextend 10M, max 500M
CREATE TEMPORARY TABLESPACE wildfire_temp
  TEMPFILE '&pdb_dir.wildfire_temp01.dbf' SIZE 50M
  AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

-- Defaults and quotas for the admin user
ALTER USER shema_admin
  DEFAULT TABLESPACE wildfire_data
  TEMPORARY TABLESPACE wildfire_temp
  QUOTA UNLIMITED ON wildfire_data
  QUOTA UNLIMITED ON wildfire_idx;
