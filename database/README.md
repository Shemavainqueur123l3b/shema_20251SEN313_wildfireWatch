# Phase IV: tables, data loading and validation: run order

Run as `shema_admin` in my PDB (SQL Developer: Run Script, F5). Phase III must be finished first.

| Order | Script | Does |
|---|---|---|
| 1 | `ddl/01_create_tables.sql` | 12 tables in `wildfire_data`, parents first |
| 2 | `ddl/02_constraints.sql` | primary, unique, check and foreign keys (with delete rules), all validated |
| 3 | `ddl/03_indexes.sql` | foreign-key, composite and function-based indexes in `wildfire_idx` |
| 4 | `dml/05_staging_load.sql` | creates `stg_modis_raw` (all text) and `clean_log`. **Then import the CSV files with the SQL Developer wizard** (steps are in the script) |
| 5 | `dml/06_clean.sql` | cleaning steps with rows changed per step |
| 6 | `dml/07_load_tables.sql` | loads parents then children, creates sample alerts, responses and teams |
| 7 | `ddl/04_views.sql` | 4 views (run after loading so the queries show rows) |
| 8 | `tests/08_constraint_tests.sql` | each constraint type rejects bad data |
| 9 | `tests/09_cascade_tests.sql` | CASCADE, SET NULL and NO ACTION demonstrations (rolled back) |
| 10 | `tests/10_validation.sql` | counts, orphans, constraint status |
| 11 | `../queries/phase4_test_queries.sql` | joins, GROUP BY, subqueries, views |
| 12 | `../queries/explain_plan_before_after.sql` | plan before and after an index |

Screenshots (each showing the PDB name): the ERD, tables list, a few rows of each main table, constraint status, each rejection from test 08, the cascade output from test 09, the validation output, the views and the two execution plans. Save them in `screenshots/`.

Notes: simulated data (ranger posts, rangers, sample alerts, approximate district centres) must be declared as simulated in the README and the presentation.
