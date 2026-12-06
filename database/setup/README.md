# Phase III: database (PDB) creation: how to run

Run the scripts in order from `database/setup/` (SQL*Plus, or SQL Developer with "Run Script", F5).

| Order | Script | Run as | Does |
|---|---|---|---|
| 0 | edit the line `DEFINE grp = b` in every script | | sets your group day (mon, tue, wed or thu) |
| 1 | `01_create_pdb.sql` | SYSDBA, CDB root | creates the PDB with admin user `shema_admin`, opens it, saves state |
| 2 | `02_create_user.sql` | SYSDBA, CDB root | grants DBA, connects as `shema_admin` |
| 3 | `03_tablespaces.sql` | `shema_admin`, my PDB | data, index and temp tablespaces; defaults and quotas |
| 4 | `04_archive_log.sql` | SYSDBA, CDB root | shows archive log mode; ARCHIVELOG steps for a local install only |
| 5 | `05_verify.sql` | SYSDBA, CDB root | queries proving each requirement; output spooled to `screenshots/` |
| 6 | `06_em_express.sql` | `shema_admin`, my PDB | sets the EM Express HTTPS port 5513 |

PDB name: `b_20251sen313_shema_fire_db` (29 characters). Passwords here are lab-only; never commit real secrets.

## Screenshots to take (each must show the PDB name and, where possible, the date and time)
1. `01` output: PDB exists, open, saved state
2. `02` output: connected as `shema_admin` to my PDB
3. `03` output: the three tablespaces created
4. `04` output: archive log mode
5. `05` output: all four verification results
6. EM Express (`https://localhost:5513/em`): PDB name, username, tablespaces page (or SQL Developer DBA panel)
Save them in `screenshots/` with names like `phase3_01_pdb_open.png`.
