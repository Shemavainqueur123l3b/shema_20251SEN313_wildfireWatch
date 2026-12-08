WildfireWatch Rwanda
GitHub: https://github.com/Shemavainqueur123l3b/shema_20251SEN313_wildfireWatch  
Student: Shema Vainqueur | ID: 20251SEN313 | Course: INSY 8311 (PL/SQL) | Instructor: Eric Maniraguha
Problem statement
Wildfires repeatedly damage Rwanda's forests and parks (for example Nyungwe in 2023 and Akagera in 2012). Satellites detect hotspots, but detections are not stored, linked to a ranger post, or tracked until someone responds, so there is no record of response time, repeat fire locations or unanswered alerts.
Objectives
Main: build an Oracle PL/SQL database that records satellite fire detections for Rwanda and tracks each alert to closure.
Specific:
Load and validate real NASA FIRMS hotspot data.
Score each detection and open alerts automatically.
Assign the nearest ranger post and record response time.
Report fire frequency by park, district and season.
Keep an audit log of every change.
Data source
NASA FIRMS archive download: MODIS Collection 6 active-fire detections (Terra and Aqua) for Rwanda, CSV, one file per year, 2020-2025 combined (row count to be confirmed after download): https://firms.modaps.eosdis.nasa.gov/. Columns: latitude, longitude, brightness, scan, track, acq_date, acq_time, satellite, instrument, confidence, version, bright_t31, frp, daynight, type. See `data/DATA\_NOTES.md`. Acknowledgement text is in `docs/research/research\_log.md`. Ranger posts and park boundaries are simulated reference tables built from public park information.
Innovation
Analytics dashboard: a live Streamlit app connects to the Oracle PDB and displays hotspot KPIs, monthly trends, active critical alerts, ranger-arrival confirmations, a downloadable alert report, bind-variable detection search, and audit records. The project changed from the planned scheduled automation to a live dashboard so the database results and security controls can be demonstrated interactively; the dashboard is read-only and PL/SQL remains responsible for business rules. Setup and security instructions: `innovation/README.md`.
Planned tables
DISTRICT, PROTECTED_AREA, RANGER_POST, RANGER, HOTSPOT_DETECTION, FIRE_ALERT, ALERT_RESPONSE, AUDIT_LOG.
Planned PL/SQL features
Functions: `calc\_risk\_level`, `response\_minutes`
Procedures: `open\_alert`, `close\_alert`, `load\_hotspots`
Cursor: fire count ranking by district, park and season
Package: `fire\_mgmt`
Triggers: invalid coordinates or confidence; block closing an alert with no response; audit logging
Exceptions: invalid location, duplicate detection, unassigned post
Final submission structure
`data/` — raw FIRMS data, dataset notes and quality profiling.
`database/` — Oracle setup, DDL, data loading and database tests.
`plsql/` — analytics, functions, procedures, packages and triggers.
`queries/`, `tests/`, `trace/` — project queries, test evidence and performance traces.
`docs/` — proposal, research, business-process/design artifacts, reports and presentation.
`innovation/` — Streamlit dashboard, setup instructions and dashboard screenshots.
`screenshots/` — database setup evidence.
References
See `docs/research/research\_log.md` and the proposal in `docs/proposal/`.
Phase II - Data sourcing, normalization and logical design
Raw data: `data/raw/` (unedited FIRMS files) and `data/dataset\_card.md` (source, licence, size, quality counts)
Normalization UNF to 3NF with real rows and field mapping: `docs/design/normalization.md`
Logical ERD (crow's foot): `docs/design/erd.png` (source `docs/design/erd.dot`)
Data dictionary: `docs/design/data\_dictionary.md`
Quality profile script: `data/profile\_raw.py` (read-only)
Phase III - Database (PDB) creation
Scripts and run order: `database/setup/` (see `database/setup/README.md`). Evidence in `screenshots/`.
Phase IV - Tables, data loading and validation
Final ERD: `docs/design/erd.png` (editable `docs/design/erd.drawio`)
Data dictionary, table justifications and foreign-key decisions: `docs/design/data\_dictionary.md`
Scripts and run order: `database/README.md` (`database/ddl/`, `database/dml/`, `database/tests/`, `queries/`)
Simulated data (declared): ranger posts, rangers, sample alerts and responses, approximate district centre points. The detections are real NASA FIRMS data.
Phase V - PL/SQL development
Design answers, object list and run order: `plsql/README.md`
Functions, procedures and the `pkg\_fire\_mgmt` package: `plsql/functions/`, `plsql/procedures/`, `plsql/packages/`
Window-function analyses with their business questions: `plsql/analytics/`
Tests and recorded results: `tests/` (see `tests/README.md`)
Phase I - Business Process Modeling
Selected process: satellite fire detection to ranger response and alert closure.
Modeling tool: diagrams.net (draw.io).
Editable diagram: `docs/business\_process/business\_process\_diagram.drawio`.
Explanation: `docs/business\_process/business\_process\_explanation.pdf`.
The draw.io account must publish a shareable “anyone with the link” link before submission.
Phase VI - Advanced programming and auditing
Holiday and audit objects: `plsql/triggers/01\_phase6\_objects.sql`.
Simple triggers: `plsql/triggers/02\_simple\_triggers.sql`.
Compound trigger: `plsql/triggers/03\_compound\_trigger.sql`.
Roles and privileges: `plsql/triggers/04\_security.sql`.
Audit queries: `queries/phase6\_audit\_queries.sql`.
Restriction tests: `tests/phase6\_test\_restriction.sql`.
Trace commands and comparison: `trace/`.
Phase VI report: `docs/phase6\_report.pdf`.
Phase VII - Innovation and final presentation
Innovation: a read-only Streamlit analytics dashboard connected to the real Oracle PDB; live evidence is in `innovation/screenshots/`.
Source and run instructions: `innovation/README.md`, `innovation/app.py`.
Complete project and dashboard run guide: `docs/WildfireWatch\_Project\_and\_Dashboard\_Guide.pdf`.
Data pipeline: `docs/pipeline/data\_pipeline.png` and `docs/pipeline/data\_pipeline.drawio`.
Final presentation: `docs/presentation/GrpB\_20251SEN313\_Shema\_WildfireWatch\_presentation.pptx`.
How to run
Run `database/setup/01\_create\_pdb.sql` as SYSDBA in the CDB root.
Run `database/setup/02\_create\_user.sql`, then `03\_tablespaces.sql`.
Review `04\_archive\_log.sql`; do not enable archivelog on a shared lab server.
Run `05\_verify.sql` and collect evidence.
Run `database/ddl/01\_create\_tables.sql`, `02\_constraints.sql`, `03\_indexes.sql`.
Create and populate staging using `database/dml/05\_staging\_load.sql`, then run `06\_clean.sql` and `07\_load\_tables.sql`.
Run `04\_views.sql`.
Run constraint, cascade and validation tests in `database/tests/`.
Run Phase V package/functions/procedures in the run order shown in `plsql/README.md`.
Run the Phase VI object script, simple triggers, compound trigger and security script.
Run `tests/phase6\_test\_restriction.sql`.
Start the innovation app after setting Oracle environment variables described in `innovation/README.md`.
Data pipeline
The pipeline is: NASA FIRMS raw CSV -> read-only quality profile and Phase II design -> Oracle PDB and tablespaces -> staging/cleaning/loading -> PL/SQL business logic -> restriction triggers and audit log -> Streamlit -> reports and decisions.
Challenges and solutions
Raw date, time and measurement fields arrived as text, so staging kept every field as VARCHAR2 and the cleaning script converted types.
Multiple hotspots can occur in one satellite pass, so the schema groups detections under one alert instead of opening duplicate alerts.
The raw file had no district or ranger-post fields, so reference and junction tables were documented as simulated/public administrative data.
Oracle does not support ON UPDATE CASCADE, so primary keys are stable identity values and key changes require a transactionally controlled parent/child update pattern.
Oracle SQL trace/TKPROF evidence depends on server access and trace-file permissions.
Future work
Add 2020-2025 FIRMS CSVs and refresh the dataset to meet the 500-record minimum with real records.
Add VIIRS detections and weather observations.
Use geospatial district assignment instead of the reference bounding point.
Schedule the import and unanswered-alert escalation job with DBMS_SCHEDULER.
Add email or REST notifications for critical alerts.
Identity and PDB
Project: WildfireWatch Rwanda
Name: Shema Vainqueur
Student ID: 20251SEN313
Group: B
PDB: b_20251sen313_shema_fire_db
