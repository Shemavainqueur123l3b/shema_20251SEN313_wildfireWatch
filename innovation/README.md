# WildfireWatch Rwanda Innovation

Full project and dashboard walkthrough: `../docs/WildfireWatch_Project_and_Dashboard_Guide.pdf`.

**Innovation option:** Analytics dashboard  
**Tool:** Streamlit (tested with 1.68.0)  
**Oracle connection:** python-oracledb thick or thin mode
**PDB:** b_20251sen313_shema_fire_db

## What it does

The Streamlit dashboard shows:

- hotspot totals, average confidence and total fire radiative power;
- monthly hotspot trend;
- an operational decision panel that prioritizes active alerts and recommends the next review step;
- separate tables for active critical alerts and ranger-arrival confirmation status;
- a downloadable CSV of the 25 highest-priority active alerts;
- recent fire alerts and their risk/status;
- audit rows, including denied weekday and holiday mutations;
- a protected, bind-variable search for satellite detections;
- a top menu bar with a Dashboard item and Light mode toggle, including white charts and static, styled tables in light mode.

The dashboard is the selected innovation instead of the scheduled automation described in the initial proposal. It provides live visibility into the real FIRMS detections and Oracle audit data. Business rules remain in PL/SQL triggers and procedures.

The app connects with a dedicated read-only `wildfire_app` account. It cannot change data or disable database rules. Credentials are read only from environment variables and are never committed.

## Setup

1. Install Python 3.10 or later.
2. Install dependencies:

   `python -m pip install -r innovation/requirements.txt`

3. Set environment variables:

   - `ORACLE_USER`
   - `ORACLE_PASSWORD`
   - `ORACLE_DSN`

   Example DSN: `localhost:1522/b_20251sen313_shema_fire_db`

   On Windows:

   ```bat
   set ORACLE_USER=wildfire_app
   set ORACLE_PASSWORD=<your_password>
   set ORACLE_DSN=localhost:1522/b_20251sen313_shema_fire_db
   streamlit run innovation/app.py
   ```

4. Open the local Streamlit URL.

## Database account and privileges

Run `plsql/triggers/04_security.sql` as `shema_admin` to create the `wildfire_dashboard` role and grant it SELECT access only to the tables used by the app. It includes read-only access to `alert_response` so the dashboard can display arrival confirmations. Then create the app account from SQL*Plus, choosing a strong password:

```sql
CREATE USER wildfire_app IDENTIFIED BY "<choose_a_strong_password>";
GRANT CREATE SESSION TO wildfire_app;
GRANT wildfire_dashboard TO wildfire_app;
```

Do not grant the app account DBA, DDL, or DML privileges. It only needs SELECT for the dashboard; Phase VI restrictions continue to govern writes performed by authorized database users.

If the role already exists in an existing PDB, do not rerun the full security script (it creates roles). Run this one-time grant as `shema_admin` instead:

```sql
GRANT SELECT ON alert_response TO wildfire_dashboard;
```

## Screenshots

Live screenshots connected to the PDB:

- `screenshots/dashboard_live.png` — PDB name, real KPI totals and monthly trend.
- `screenshots/dashboard_aqua_search.png` — protected search returning real Aqua detections.

## SQL injection protection

The search and monthly filters use Python-oracledb bind variables. The app never concatenates user input into SQL. The test script `tests/phase6_sql_injection_test.md` demonstrates a malicious input that is passed as one value and returns no unauthorized result.
