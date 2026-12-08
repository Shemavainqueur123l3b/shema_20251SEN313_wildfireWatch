-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : 02_simple_triggers.sql
-- Run as  : shema_admin
-- ============================================================================

CREATE OR REPLACE TRIGGER trg_hotspot_detection_mutation
BEFORE INSERT OR UPDATE OR DELETE ON hotspot_detection
DECLARE
  v_state VARCHAR2(20);
  v_operation VARCHAR2(10);
BEGIN
  IF INSERTING THEN v_operation := 'INSERT';
  ELSIF UPDATING THEN v_operation := 'UPDATE';
  ELSE v_operation := 'DELETE';
  END IF;
  v_state := fn_is_mutation_restricted;
  IF v_state <> 'ALLOWED' THEN
    sp_log_mutation('HOTSPOT_DETECTION',
                    v_operation,
                    'DENIED',
                    'Mutation denied: ' || v_state);
    RAISE_APPLICATION_ERROR(-20901, 'WildfireWatch rule: HOTSPOT_DETECTION cannot be changed on a weekday or public holiday.');
  END IF;
  sp_log_mutation('HOTSPOT_DETECTION',
                  v_operation,
                  'ALLOWED',
                  'Mutation allowed outside a weekday or holiday.');
END;
/

CREATE OR REPLACE TRIGGER trg_ranger_mutation
BEFORE INSERT OR UPDATE OR DELETE ON ranger
DECLARE
  v_state VARCHAR2(20);
  v_operation VARCHAR2(10);
BEGIN
  IF INSERTING THEN v_operation := 'INSERT';
  ELSIF UPDATING THEN v_operation := 'UPDATE';
  ELSE v_operation := 'DELETE';
  END IF;
  v_state := fn_is_mutation_restricted;
  IF v_state <> 'ALLOWED' THEN
    sp_log_mutation('RANGER',
                    v_operation,
                    'DENIED',
                    'Mutation denied: ' || v_state);
    RAISE_APPLICATION_ERROR(-20902, 'WildfireWatch rule: RANGER cannot be changed on a weekday or public holiday.');
  END IF;
  sp_log_mutation('RANGER',
                  v_operation,
                  'ALLOWED',
                  'Mutation allowed outside a weekday or holiday.');
END;
/
CREATE OR REPLACE TRIGGER trg_fire_alert_mutation
BEFORE INSERT OR UPDATE OR DELETE ON fire_alert
DECLARE
  v_state VARCHAR2(20);
  v_operation VARCHAR2(10);
BEGIN
  IF INSERTING THEN v_operation := 'INSERT';
  ELSIF UPDATING THEN v_operation := 'UPDATE';
  ELSE v_operation := 'DELETE';
  END IF;
  v_state := fn_is_mutation_restricted;
  IF v_state <> 'ALLOWED' THEN
    sp_log_mutation('FIRE_ALERT', v_operation, 'DENIED',
                    'Mutation denied: ' || v_state);
    RAISE_APPLICATION_ERROR(-20904, 'WildfireWatch rule: FIRE_ALERT cannot be changed on a weekday or public holiday.');
  END IF;
  sp_log_mutation('FIRE_ALERT', v_operation, 'ALLOWED',
                  'Mutation allowed outside a weekday or holiday.');
END;
/
SHOW ERRORS
