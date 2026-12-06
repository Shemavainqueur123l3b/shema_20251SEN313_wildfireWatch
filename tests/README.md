# Phase V tests

Run after the PL/SQL objects compile (`plsql/compile_check.sql` must show no invalid objects and no errors). Run the scripts from inside the `tests/` folder so the output is saved to `tests/results/`.

| Script | Covers |
|---|---|
| `phase5_test_functions.sql` | the 5 functions: normal, edge and invalid inputs |
| `phase5_test_procedures.sql` | the 5 procedures, including the bulk loader |
| `phase5_test_package.sql` | `season_of`, `handle_new_fire` (including a failed unit), `escalate_unanswered`, `report_top_districts` |
| `phase5_test_transactions.sql` | proof that a unit that fails part-way leaves the data unchanged |

Each line prints `PASS` or `FAIL` with the expected and the actual value; that is the record a reader compares. Every script ends with `ROLLBACK`, so the tests change nothing permanently. Phase IV tests are in `database/tests/`.
