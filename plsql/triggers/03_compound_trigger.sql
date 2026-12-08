-- ============================================================================
-- Name    : Shema Vainqueur
-- Student : 20251SEN313
-- Group   : B
-- Project : WildfireWatch Rwanda (satellite fire hotspot monitoring and ranger response)
-- Script  : 03_compound_trigger.sql
-- Run as  : shema_admin
-- ============================================================================

CREATE OR REPLACE TRIGGER trg_alert_response_mutation
FOR INSERT OR UPDATE OR DELETE ON alert_response
COMPOUND TRIGGER
  v_state VARCHAR2(20);
  v_operation VARCHAR2(10);

  BEFORE STATEMENT IS
  BEGIN
    IF INSERTING THEN v_operation := 'INSERT';
    ELSIF UPDATING THEN v_operation := 'UPDATE';
    ELSE v_operation := 'DELETE';
    END IF;
    v_state := fn_is_mutation_restricted;
    IF v_state <> 'ALLOWED' THEN
      sp_log_mutation('ALERT_RESPONSE',
                      v_operation,
                      'DENIED',
                      'Mutation denied: ' || v_state);
      RAISE_APPLICATION_ERROR(-20903, 'WildfireWatch rule: ALERT_RESPONSE cannot be changed on a weekday or public holiday.');
    END IF;
  END BEFORE STATEMENT;

  AFTER STATEMENT IS
  BEGIN
    sp_log_mutation('ALERT_RESPONSE',
                    v_operation,
                    'ALLOWED',
                    'Compound-trigger statement completed.');
  END AFTER STATEMENT;
END trg_alert_response_mutation;
/
SHOW ERRORS
