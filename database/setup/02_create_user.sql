-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- ============================================================================
-- Script  : 02_create_user.sql  (Phase III, Task 2: PDB admin user)
-- Run as  : SYSDBA in the CDB root; the script switches into my PDB
-- ============================================================================
SET ECHO ON
SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE

DEFINE grp = b
DEFINE pdb_name = &grp._20251sen313_shema_fire_db

ALTER SESSION SET CONTAINER = &pdb_name;
SHOW CON_NAME

-- The user is normally created together with the PDB (script 01). This block creates it only if it is missing.
DECLARE
  v_count PLS_INTEGER;
BEGIN
  SELECT COUNT(*) INTO v_count FROM dba_users WHERE username = 'SHEMA_ADMIN';
  IF v_count = 0 THEN
    EXECUTE IMMEDIATE 'CREATE USER shema_admin IDENTIFIED BY shema';
    DBMS_OUTPUT.PUT_LINE('SHEMA_ADMIN created.');
  ELSE
    DBMS_OUTPUT.PUT_LINE('SHEMA_ADMIN already exists (created with the PDB).');
  END IF;
END;
/
-- Password = my first name (lab-only convention; never use weak passwords on a real system)
ALTER USER shema_admin IDENTIFIED BY shema ACCOUNT UNLOCK;

-- DBA role inside this PDB only
GRANT DBA TO shema_admin;

-- Connect as the new user to my PDB and confirm (take the screenshot here)
CONNECT shema_admin/shema@//localhost:1521/&pdb_name
SHOW USER
SHOW CON_NAME
SELECT SYS_CONTEXT('USERENV','SESSION_USER') AS db_user,
       SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       TO_CHAR(SYSTIMESTAMP, 'YYYY-MM-DD HH24:MI:SS') AS run_at
FROM dual;
