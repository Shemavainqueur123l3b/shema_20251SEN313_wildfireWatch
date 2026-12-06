-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- ============================================================================
-- Script  : 06_em_express.sql  (Phase III, Task 5: EM Express HTTPS port)
-- Port    : 55xx where xx = last two digits of the student ID (20251SEN313 -> 13) = 5513
-- Run as  : shema_admin connected to MY PDB
-- ============================================================================
SET ECHO ON
DEFINE grp = b
DEFINE pdb_name = &grp._20251sen313_shema_fire_db

CONNECT shema_admin/shema@//localhost:1522/&pdb_name
SHOW CON_NAME

EXEC DBMS_XDB_CONFIG.SETHTTPSPORT(5513);
SELECT DBMS_XDB_CONFIG.GETHTTPSPORT AS https_port FROM dual;

-- Then open https://localhost:5513/em and log in as shema_admin (password: shema), container = my PDB name.
-- If the page does not load: check SHOW PARAMETER dispatchers (an XDB dispatcher is needed), the
-- Oracle version (EM Express is not in every edition), and that the listener lists my PDB service.
-- Fallback allowed by the task: SQL Developer -> View -> DBA -> connection -> Storage -> Tablespaces.
