-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- ============================================================================
-- Script  : 04_archive_log.sql  (Phase III, Task 4: archive logging)
-- Run as  : SYSDBA in the CDB root
-- ============================================================================
-- WHY ARCHIVE LOGGING CANNOT BE SET FOR A SINGLE PDB (write this in your own words before you submit):
-- All PDBs in a container database share one set of control files, online redo logs and one archiver
-- process, so the redo of every PDB goes into the same redo stream. ARCHIVELOG mode is therefore a
-- property of the whole CDB. Changing it needs the instance in MOUNT state, which means restarting the
-- entire CDB and would interrupt every other PDB on the server. A PDB cannot choose its own mode.
-- ============================================================================
SET ECHO ON

-- 1. Check and show the current archive log mode (safe to run anywhere)
SHOW CON_NAME
SELECT name, log_mode FROM v$database;
ARCHIVE LOG LIST

-- 2. LOCAL INSTALLATION ONLY. Do NOT run this on the shared lab server.
--    Remove the comment marks on your own machine, run as SYSDBA in the root, then run step 1 again.
-- SHUTDOWN IMMEDIATE
-- STARTUP MOUNT
-- ALTER DATABASE ARCHIVELOG;
-- ALTER DATABASE OPEN;
-- ALTER PLUGGABLE DATABASE ALL OPEN;       -- or rely on the saved state of my PDB
-- ARCHIVE LOG LIST
