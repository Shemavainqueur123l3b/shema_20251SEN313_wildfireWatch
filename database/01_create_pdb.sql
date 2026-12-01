-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : XXX   (EDIT: mon, tue, wed or thu - the same value as DEFINE grp below)
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- ============================================================================
-- Script  : 01_create_pdb.sql  (Phase III, Task 1: create the pluggable database)
-- Run as  : SYSDBA, connected to the CDB root (CDB$ROOT)
--           sqlplus / as sysdba     or     CONNECT sys/<your_password>@//localhost:1521/<cdb_service> AS SYSDBA
-- ============================================================================
SET ECHO ON
SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE

-- >>> EDIT THIS LINE ONLY: your group day (mon, tue, wed or thu) <<<
DEFINE grp = XXX
-- Pattern GroupName_StudentID_FirstName_ProjectName_DB (lowercase, max 30 characters)
DEFINE pdb_name = &grp._20251sen313_shema_fire_db

-- Guard 1: the group must have been edited
BEGIN
  IF LOWER('&grp') NOT IN ('mon','tue','wed','thu') THEN
    RAISE_APPLICATION_ERROR(-20001, 'Edit DEFINE grp first (mon, tue, wed or thu).');
  END IF;
END;
/
-- Guard 2: name rules (starts with a letter, lowercase letters/digits/underscores, 30 characters or fewer)
BEGIN
  IF LENGTH('&pdb_name') > 30 OR NOT REGEXP_LIKE('&pdb_name', '^[a-z][a-z0-9_]*$') THEN
    RAISE_APPLICATION_ERROR(-20002, 'PDB name breaks the naming rule: &pdb_name');
  END IF;
END;
/
-- Guard 3: this script must run in the root container
SHOW CON_NAME

-- Where the seed database files live (used by FILE_NAME_CONVERT below)
SELECT name FROM v$datafile WHERE con_id = (SELECT con_id FROM v$pdbs WHERE name = 'PDB$SEED');

-- Create the PDB. Oracle requires an ADMIN USER clause: this creates my PDB admin user
-- (shema_admin). Its password is my first name (lab-only convention, never use this on a real system).
-- If your CDB uses Oracle Managed Files (db_create_file_dest is set), delete the FILE_NAME_CONVERT line.
CREATE PLUGGABLE DATABASE &pdb_name
  ADMIN USER shema_admin IDENTIFIED BY shema
  FILE_NAME_CONVERT = ('pdbseed', '&pdb_name');

-- Open it, then save its state so it opens automatically after a CDB restart
ALTER PLUGGABLE DATABASE &pdb_name OPEN;
ALTER PLUGGABLE DATABASE &pdb_name SAVE STATE;

-- Proof for the screenshot
SELECT con_id, name, open_mode, restricted FROM v$pdbs WHERE name = UPPER('&pdb_name');
SELECT con_name, state FROM dba_pdb_saved_states WHERE con_name = UPPER('&pdb_name');
SELECT TO_CHAR(SYSTIMESTAMP, 'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;
