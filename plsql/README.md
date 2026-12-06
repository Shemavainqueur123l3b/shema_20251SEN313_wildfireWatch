# Phase V: PL/SQL development: design answers

**Student:** Shema Vainqueur | **ID:** 20251SEN313 | **Project:** WildfireWatch Rwanda
These are draft answers. Rewrite them in your own words and keep them matching your code: you must be able to explain every line.

## Objects and run order

| Order | Script | Object | Kind |
|---|---|---|---|
| 1 | `packages/01_pkg_fire_mgmt_spec.sql` | `pkg_fire_mgmt` (spec) | constants, exceptions, public API |
| 2 | `functions/02_fn_calc_risk_level.sql` | `fn_calc_risk_level` | function: calculate |
| 3 | `functions/03_fn_haversine_km.sql` | `fn_haversine_km` | function: calculate |
| 4 | `functions/04_fn_nearest_post.sql` | `fn_nearest_post` | function: look up |
| 5 | `functions/05_fn_response_minutes.sql` | `fn_response_minutes` | function: look up and calculate |
| 6 | `functions/06_fn_is_valid_detection.sql` | `fn_is_valid_detection` | function: validate |
| 7 | `procedures/07_sp_open_alert.sql` | `sp_open_alert` | procedure (IN, OUT) |
| 8 | `procedures/08_sp_assign_post.sql` | `sp_assign_post` | procedure (IN, IN OUT, OUT) |
| 9 | `procedures/09_sp_record_arrival.sql` | `sp_record_arrival` | procedure (IN) |
| 10 | `procedures/10_sp_close_alert.sql` | `sp_close_alert` | procedure (IN, default parameter) |
| 11 | `procedures/11_sp_load_hotspots.sql` | `sp_load_hotspots` | procedure: explicit cursor, BULK COLLECT, FORALL |
| 12 | `packages/12_pkg_fire_mgmt_body.sql` | `pkg_fire_mgmt` (body) | package body with private helpers |
| 13 | `compile_check.sql` | | proof that everything compiled |
| 14 | `analytics/a1` to `a5` | | 5 window-function analyses |

Then run the tests in `tests/` (see `tests/README.md`). The package spec comes first because the functions and procedures use its constants and exceptions; the body comes last because it calls them.

## Design questions

**1. Which business problem does each subprogram solve, and why in the database?**

| Subprogram | Problem it solves |
|---|---|
| `fn_calc_risk_level` | Gives every alert the same, fair risk level from fire power and confidence |
| `fn_haversine_km` | Real distance in km between a fire and a post (degrees are not distances) |
| `fn_nearest_post` | Finds who should respond |
| `fn_response_minutes` | Measures how fast a team arrived |
| `fn_is_valid_detection` | Stops bad satellite rows (outside Rwanda, impossible values) |
| `sp_open_alert` | Turns the detections of one satellite pass into one alert |
| `sp_assign_post` | Sends the nearest (or a chosen) post and a team |
| `sp_record_arrival` | Records that the team arrived and the result |
| `sp_close_alert` | Closes an alert only when a team has arrived |
| `sp_load_hotspots` | Loads many detections quickly and safely |
| `pkg_fire_mgmt.handle_new_fire` | Opens the alert and sends a post as one unit |
| `pkg_fire_mgmt.escalate_unanswered` | Raises the risk of alerts nobody has reached |
| `pkg_fire_mgmt.season_of`, `report_top_districts` | Seasonal fire reporting |

Why in the database: every tool (APEX, a dashboard, the scheduled job, SQL Developer) must follow the same rules, so the rules live next to the data and cannot be bypassed. It also avoids many round trips between an application and the database, and the Phase VI triggers enforce the same rules at the table level.

**2. How does the code keep working if a column type or size changes?** Parameters, variables and the bulk record type are declared with `%TYPE` (for example `hotspot_detection.frp_mw%TYPE`), so they follow the column automatically. Nothing hard-codes a length or precision.

**3. Which values might change, and how are they kept out of the code?** Thresholds (fire power levels, minimum confidence), the Rwanda bounding box, the alert delay, the bulk batch size and the team size are named constants in the `pkg_fire_mgmt` specification, so a change is made in one place. The coordinate limits must also match the CHECK constraints from Phase IV; if one changes, update the other. Error numbers and their exceptions are declared once in the same spec.

**4. Which Oracle errors can each subprogram raise, and what does the user see?**

| Situation | Oracle error | Handled as | Message the user sees |
|---|---|---|---|
| No row found (alert, response, post list) | `NO_DATA_FOUND` | -20102, -20106, -20110 | for example "Alert 5 does not exist" |
| Parent key missing (unknown post) | ORA-02291 | -20105 | "Ranger post 999999 does not exist" |
| CHECK broken (arrival before dispatch, bad outcome) | ORA-02290 | -20107 | "Arrival cannot be before dispatch..." |
| Duplicate pixel during bulk load | ORA-00001 inside `FORALL ... SAVE EXCEPTIONS` (ORA-24381) | counted as rejected | reported in the OUT parameter |
| Text that is not a number or date | conversion error | `DEFAULT NULL ON CONVERSION ERROR`, then rejected by `fn_is_valid_detection` | counted as rejected |
| Bad input values (NULL, negative, out of range) | `VALUE_ERROR` or a rule check | -20109 | "... needs fire power >= 0 and confidence between 0 and 100" |
| Business rules (no detections, low confidence, closed alert, no arrival) | user-defined exceptions | -20101, -20104, -20103, -20108 | a plain sentence naming the problem |

All user-defined exceptions are declared in the package specification with `PRAGMA EXCEPTION_INIT`, so callers can catch them by name. Every subprogram has an exception section.

**5. Where does each COMMIT happen?** In the program that calls the procedures, never inside them. A procedure cannot know whether it is one step of a bigger unit; if it committed, a later failure could not undo it. `handle_new_fire` sets a `SAVEPOINT`, runs `sp_open_alert` and `sp_assign_post`, and on any error does `ROLLBACK TO SAVEPOINT` and re-raises. The caller commits only when the whole unit worked.

**6. What does each window-function result tell the business, and what decision follows?**

| Script | Function | Question | Decision |
|---|---|---|---|
| `a1_rank_districts_by_season.sql` | ROW_NUMBER, RANK | Which districts have most detections per season? | Where to place extra patrols before a season |
| `a2_month_on_month_change.sql` | LAG | How does the monthly count change? | Warn rangers when the fire season starts |
| `a3_running_total_frp.sql` | SUM OVER | How much fire energy has built up this year? | Compare the season with earlier years |
| `a4_top_detections_per_year.sql` | ROW_NUMBER, DENSE_RANK | The three most intense fires each year | Review the worst fires and their response |
| `a5_days_between_alerts.sql` | LAG, LEAD | Days between consecutive alerts | Find quiet periods and busy clusters |

**7. How do I prove every object compiled without errors?** I run `SHOW ERRORS` after each script, then `plsql/compile_check.sql`, which lists every function, procedure and package with its status (all must be VALID) and queries `USER_ERRORS` (must return no rows). The tests then run every subprogram.

**8. Naming convention.** `fn_` functions, `sp_` procedures, `pkg_` packages, `cur_` cursors, `e_` exceptions, `c_` constants, `t_` types, `p_` parameters, `v_` variables, `cp_` cursor parameters, lower case with underscores. A convention lets a reader see what a name is without looking up its declaration, and avoids clashes with column names.

## Testing questions

1. **Normal inputs that must succeed:** a strong detection opens a CRITICAL alert, the nearest post is sent with a two-ranger team, an arrival is recorded, an alert with an arrived team closes, valid staging rows load.
2. **Edge cases on the boundaries:** fire power exactly 20, 50 and 100; confidence exactly 79 and 80; latitude exactly -3.0 and -3.01; arrival at the same minute as dispatch; season boundaries (28 Feb / 1 Mar, 31 May / 1 Jun, 31 Aug / 1 Sep, 30 Nov / 1 Dec).
3. **Invalid inputs and the error each raises:** listed in the table in question 4; each test names the expected error number.
4. **Recording tests:** each check prints `PASS` or `FAIL` with the expected and the actual value; the output is spooled to `tests/results/` and screenshots go in `screenshots/`.
5. **Proof that a failed transaction leaves the data unchanged:** `tests/phase5_test_transactions.sql` opens an alert, fails at the second step, rolls back to the savepoint, then shows the alert and response counts are unchanged and the detection has no alert again. `handle_new_fire` is tested the same way.

## Error numbers

| Number | Exception | Meaning |
|---|---|---|
| -20101 | `e_no_detections` | no unassigned detections |
| -20102 | `e_alert_not_found` | alert does not exist |
| -20103 | `e_alert_closed` | alert already closed |
| -20104 | `e_low_confidence` | below the alert threshold |
| -20105 | `e_unknown_post` | ranger post does not exist |
| -20106 | `e_response_not_found` | response does not exist |
| -20107 | `e_invalid_arrival` | arrival or outcome not valid |
| -20108 | `e_no_arrival` | cannot close: no team has arrived |
| -20109 | `e_invalid_input` | NULL, negative or out-of-range input |
| -20110 | `e_no_posts` | no ranger posts defined |
| -20111 | `e_no_staging_rows` | nothing to load for that file |

Climate seasons in `season_of` (Dec to Feb short dry, Mar to May long rain, Jun to Aug long dry, Sep to Nov short rain) are an approximation: confirm them with a Rwanda Meteorology Agency source.
