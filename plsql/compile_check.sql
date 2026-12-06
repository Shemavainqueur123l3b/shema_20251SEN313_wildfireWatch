-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : compile_check.sql (Design question 7: prove every object compiled without errors)
-- Run as  : shema_admin, connected to my PDB
-- ============================================================================
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

-- Every object must be VALID
SELECT object_type, object_name, status
FROM   user_objects
WHERE  object_type IN ('FUNCTION', 'PROCEDURE', 'PACKAGE', 'PACKAGE BODY')
ORDER  BY object_type, object_name;

-- Objects that are not valid (the query must return no rows)
SELECT object_type, object_name, status
FROM   user_objects
WHERE  object_type IN ('FUNCTION', 'PROCEDURE', 'PACKAGE', 'PACKAGE BODY') AND status <> 'VALID';

-- Compilation errors (the query must return no rows)
SELECT name, type, line, position, text FROM user_errors ORDER BY name, sequence;
