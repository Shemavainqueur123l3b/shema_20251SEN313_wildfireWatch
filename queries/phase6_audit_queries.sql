-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda
-- Script  : phase6_audit_queries.sql
-- ============================================================================

SELECT * FROM audit_log ORDER BY audit_id DESC;

SELECT db_user, result, COUNT(*) AS attempt_count
FROM audit_log
GROUP BY db_user, result
ORDER BY db_user, result;

SELECT TO_CHAR(action_date, 'YYYY-MM-DD') AS action_day,
       table_name,
       operation,
       COUNT(*) AS denied_attempts
FROM audit_log
WHERE result = 'DENIED'
GROUP BY TO_CHAR(action_date, 'YYYY-MM-DD'), table_name, operation
ORDER BY action_day DESC;
