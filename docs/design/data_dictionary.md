# Data dictionary (Phase IV, final)

**Student:** Shema Vainqueur | **ID:** 20251SEN313 | **Project:** WildfireWatch Rwanda
This file extends the Phase II dictionary with Oracle data types, table justifications, constraints and the foreign-key decisions. It is generated from the same definition as the CREATE scripts, so it matches the tables exactly.
Naming: `nn_<table>_<column>` NOT NULL, `pk_<table>`, `uq_<table>_<name>`, `ck_<table>_<name>`, `fk_<child>_<parent>`, `idx_<table>_<column>`, `vw_<purpose>`.

## 1. Tables

### IMPORT_BATCH

**Purpose:** One load of one source file. Keeps where each detection came from and the FIRMS product version.

**Normalization (3NF):** 3NF: `product_version` depends on the batch, not on a detection, so it sits here once instead of on every detection row.

**Keys:** Surrogate key (identity): file names can change, a number never does. `source_file` is UNIQUE so one file cannot be registered twice.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| batch_id | NUMBER(10) | No | NOT NULL, PK, identity | Identifier of the load; referenced by every detection loaded from that file |
| source_file | VARCHAR2(100) | No | NOT NULL, UNIQUE | File name, for example modis_2025_Rwanda.csv; proves where the data came from |
| product_version | VARCHAR2(10) | No | NOT NULL | FIRMS product version (61.03); kept as text because it is a label, not a quantity |
| load_date | DATE | No | NOT NULL, DEFAULT SYSDATE | When the load happened; defaults to now so loaders do not have to supply it |
| record_count | NUMBER(10) | No | NOT NULL, CHECK record_count | Rows loaded; compared with the table count to prove nothing was lost |

### SATELLITE

**Purpose:** The satellites (Terra, Aqua) and their sensor. Removes the partial dependency instrument -> satellite.

**Normalization (3NF):** 3NF: `instrument` depends on the satellite only, so it is stored once per satellite.

**Keys:** Surrogate key (identity); `satellite_name` is UNIQUE because it is what the CSV contains.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| satellite_id | NUMBER(5) | No | NOT NULL, PK, identity | Identifier; small number because there are only a few satellites |
| satellite_name | VARCHAR2(20) | No | NOT NULL, UNIQUE | Terra or Aqua, as written in the CSV |
| instrument | VARCHAR2(20) | No | NOT NULL | Sensor on board (MODIS) |

### DETECTION_TYPE

**Purpose:** Meaning of the FIRMS `type` code. Removes the transitive dependency type -> description.

**Normalization (3NF):** 3NF: the description depends on the code, not on the detection, so it is stored once per code.

**Keys:** Natural key: the FIRMS code itself (0 to 3) is already unique and stable, so no surrogate is needed.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| type_code | NUMBER(2) | No | NOT NULL, PK, CHECK type_code | FIRMS code exactly as in the CSV |
| type_description | VARCHAR2(60) | No | NOT NULL | Plain-language meaning, for example presumed vegetation fire |

### DISTRICT

**Purpose:** Rwanda's 30 districts, used for location reporting and to place ranger posts.

**Normalization (3NF):** 3NF: province depends on the district, so it is stored once here, not on every post or detection.

**Keys:** Surrogate key (identity); `district_name` is UNIQUE.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| district_id | NUMBER(3) | No | NOT NULL, PK, identity | Identifier; at most 30 districts |
| district_name | VARCHAR2(40) | No | NOT NULL, UNIQUE | Official district name |
| province | VARCHAR2(30) | No | NOT NULL, CHECK province | Province or City of Kigali |
| centre_latitude | NUMBER(9,6) | No | NOT NULL, CHECK centre_latitude | Reference point used to assign a coordinate to the nearest district |
| centre_longitude | NUMBER(9,6) | No | NOT NULL, CHECK centre_longitude | Reference point longitude |

### PROTECTED_AREA

**Purpose:** National parks and forests where fires matter most.

**Normalization (3NF):** 3NF: only facts about the area itself; which districts it covers is in the junction table.

**Keys:** Surrogate key (identity); `area_name` is UNIQUE.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| area_id | NUMBER(5) | No | NOT NULL, PK, identity | Identifier |
| area_name | VARCHAR2(80) | No | NOT NULL, UNIQUE | For example Akagera National Park |
| area_type | VARCHAR2(30) | No | NOT NULL, CHECK area_type | Kind of area, restricted to a fixed list |

### PROTECTED_AREA_DISTRICT

**Purpose:** Junction table: a protected area can span several districts and a district can hold several areas (many-to-many).

**Normalization (3NF):** 3NF: the only columns are the two keys, so nothing depends on part of the key.

**Keys:** Composite primary key (area_id, district_id): the pair itself is the identity and prevents duplicates.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| area_id | NUMBER(5) | No | NOT NULL, PK (part), FK → PROTECTED_AREA | The protected area |
| district_id | NUMBER(3) | No | NOT NULL, PK (part), FK → DISTRICT | A district it lies in |

### RANGER_POST

**Purpose:** Bases from which ranger teams are sent (simulated reference data).

**Normalization (3NF):** 3NF: district is stored as a key; the district name and province are not repeated here.

**Keys:** Surrogate key (identity); `post_name` is UNIQUE.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| post_id | NUMBER(5) | No | NOT NULL, PK, identity | Identifier |
| post_name | VARCHAR2(80) | No | NOT NULL, UNIQUE | Name of the post |
| district_id | NUMBER(3) | No | NOT NULL, FK → DISTRICT | District where the post is; every post has one |
| area_id | NUMBER(5) | Yes | FK → PROTECTED_AREA | Protected area served; optional because a post may be outside any area |
| latitude | NUMBER(9,6) | No | NOT NULL, CHECK latitude | Used to find the nearest post to a fire |
| longitude | NUMBER(9,6) | No | NOT NULL, CHECK longitude | Used to find the nearest post to a fire |

### RANGER

**Purpose:** Rangers who join response teams (simulated; anonymous codes, no personal data).

**Normalization (3NF):** 3NF: only facts about the ranger; the post is stored as a key.

**Keys:** Surrogate key (identity); `ranger_code` is UNIQUE.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| ranger_id | NUMBER(6) | No | NOT NULL, PK, identity | Identifier |
| ranger_code | VARCHAR2(12) | No | NOT NULL, UNIQUE | Anonymous code such as RGR-001 |
| post_id | NUMBER(5) | No | NOT NULL, FK → RANGER_POST | Home post |
| rank_title | VARCHAR2(30) | No | NOT NULL | Role title |
| status | VARCHAR2(10) | No | NOT NULL, CHECK status, DEFAULT 'ACTIVE' | ACTIVE by default; INACTIVE instead of deleting a ranger who left |

### FIRE_ALERT

**Purpose:** A fire event under follow-up; groups the detections of one fire.

**Normalization (3NF):** 3NF: risk level and status describe the alert, not any single detection.

**Keys:** Surrogate key (identity); alerts have no natural key.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| alert_id | NUMBER(10) | No | NOT NULL, PK, identity | Identifier |
| risk_level | VARCHAR2(10) | No | NOT NULL, CHECK risk_level | Decided when the alert is opened |
| status | VARCHAR2(12) | No | NOT NULL, CHECK status, CHECK closed_consistency, DEFAULT 'OPEN' | Life-cycle step; new alerts start OPEN |
| opened_at | DATE | No | NOT NULL, CHECK closed_at, DEFAULT SYSDATE | Start time, used for response-time measures |
| closed_at | DATE | Yes | CHECK closed_at, CHECK closed_consistency | Empty until the alert is closed |
| closure_note | VARCHAR2(200) | Yes |  | Optional free-text reason |

Rules that involve several columns: `ck_fire_alert_closed_at`: An alert cannot close before it opened; `ck_fire_alert_closed_consistency`: CLOSED and a closing time must go together.

### HOTSPOT_DETECTION

**Purpose:** One satellite fire pixel: the main fact table, loaded from the cleaned FIRMS data.

**Normalization (3NF):** 3NF: satellite, type and batch details are keys to their own tables; district is derived, not stored.

**Keys:** Surrogate key (identity); the natural key (satellite, latitude, longitude, time) is enforced as UNIQUE so the same pixel cannot be loaded twice.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| detection_id | NUMBER(10) | No | NOT NULL, PK, identity | Identifier |
| batch_id | NUMBER(10) | No | NOT NULL, FK → IMPORT_BATCH | File this row came from |
| satellite_id | NUMBER(5) | No | NOT NULL, FK → SATELLITE, UNIQUE (part) | Satellite that saw it |
| type_code | NUMBER(2) | No | NOT NULL, FK → DETECTION_TYPE | Kind of hotspot |
| alert_id | NUMBER(10) | Yes | FK → FIRE_ALERT | Alert this detection belongs to; empty until an alert is opened |
| latitude | NUMBER(9,6) | No | NOT NULL, UNIQUE (part), CHECK latitude | Pixel centre latitude |
| longitude | NUMBER(9,6) | No | NOT NULL, UNIQUE (part), CHECK longitude | Pixel centre longitude |
| acq_datetime | DATE | No | NOT NULL, UNIQUE (part) | Date and time of the satellite pass (acq_date + acq_time) |
| brightness_k | NUMBER(6,2) | No | NOT NULL, CHECK brightness_k | Brightness temperature, channel 21/22 (Kelvin) |
| bright_t31_k | NUMBER(6,2) | No | NOT NULL | Brightness temperature, channel 31 (Kelvin) |
| scan_km | NUMBER(4,2) | No | NOT NULL, CHECK scan_km | Pixel size along scan (km) |
| track_km | NUMBER(4,2) | No | NOT NULL, CHECK track_km | Pixel size along track (km) |
| frp_mw | NUMBER(8,2) | No | NOT NULL, CHECK frp_mw | Fire radiative power (megawatts) |
| confidence | NUMBER(3) | No | NOT NULL, CHECK confidence | Detection confidence, 0 to 100 |
| day_night | CHAR(1) | No | NOT NULL, CHECK day_night | D (day) or N (night) |

### ALERT_RESPONSE

**Purpose:** A ranger post sent to an alert; gives dispatch and arrival times for response-time reports.

**Normalization (3NF):** 3NF: facts about one dispatch only; alert and post are keys.

**Keys:** Surrogate key (identity); an alert can have several responses (re-dispatch).

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| response_id | NUMBER(10) | No | NOT NULL, PK, identity | Identifier |
| alert_id | NUMBER(10) | No | NOT NULL, FK → FIRE_ALERT | Alert being answered |
| post_id | NUMBER(5) | No | NOT NULL, FK → RANGER_POST | Post sent |
| dispatched_at | DATE | No | NOT NULL, CHECK arrived_at, DEFAULT SYSDATE | When the team was sent |
| arrived_at | DATE | Yes | CHECK arrived_at | When the team arrived; empty until it does |
| outcome | VARCHAR2(20) | Yes | CHECK outcome | Result of the response; empty while ongoing |

Rules that involve several columns: `ck_alert_response_arrived_at`: A team cannot arrive before it was sent.

### RESPONSE_RANGER

**Purpose:** Junction table: several rangers join a response and a ranger joins many responses (many-to-many).

**Normalization (3NF):** 3NF: `role_on_team` depends on the whole key (this ranger in this response).

**Keys:** Composite primary key (response_id, ranger_id): prevents adding the same ranger twice to one response.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| response_id | NUMBER(10) | No | NOT NULL, PK (part), FK → ALERT_RESPONSE | The response |
| ranger_id | NUMBER(6) | No | NOT NULL, PK (part), FK → RANGER | The ranger on the team |
| role_on_team | VARCHAR2(10) | No | NOT NULL, CHECK role_on_team, DEFAULT 'MEMBER' | LEADER or MEMBER; defaults to MEMBER |

## 2. Referential actions (draft: rewrite the two right-hand columns in your own words before you submit)

| Rule | Oracle support | What happens to child rows | When and why to use it |
|---|---|---|---|
| ON DELETE CASCADE | Supported | Child rows are deleted together with the parent | When the child has no meaning without the parent, for example a response without its alert, or a junction row |
| ON DELETE SET NULL | Supported (the FK column must allow NULL) | The FK column in the child is set to NULL; the child stays | When the child is valuable on its own, for example a satellite detection that outlives its alert |
| NO ACTION | Oracle default (no clause); deleting a referenced parent fails with ORA-02292 | Nothing changes; the delete is rejected | When history must be protected, for example a post that still has rangers or responses |
| RESTRICT | Not supported in Oracle (exists in MySQL and PostgreSQL) | n/a | n/a |
| ON UPDATE CASCADE | Not supported in Oracle | n/a | n/a |

## 3. Foreign-key decision table

| Foreign key name | Child table | Parent table | Rule chosen | Why this rule |
|---|---|---|---|---|
| fk_protected_area_district_protected_area | PROTECTED_AREA_DISTRICT | PROTECTED_AREA | ON DELETE CASCADE | A link row is meaningless without its area |
| fk_protected_area_district_district | PROTECTED_AREA_DISTRICT | DISTRICT | ON DELETE CASCADE | A link row is meaningless without its district |
| fk_ranger_post_district | RANGER_POST | DISTRICT | NO ACTION | A district with posts must not be deleted by accident |
| fk_ranger_post_protected_area | RANGER_POST | PROTECTED_AREA | ON DELETE SET NULL | If an area is removed, its posts stay on record without an area |
| fk_ranger_ranger_post | RANGER | RANGER_POST | NO ACTION | A post that still has rangers cannot be deleted |
| fk_hotspot_detection_import_batch | HOTSPOT_DETECTION | IMPORT_BATCH | NO ACTION | Detection history must never vanish because a batch record was deleted |
| fk_hotspot_detection_satellite | HOTSPOT_DETECTION | SATELLITE | NO ACTION | A satellite with detections must not be deleted |
| fk_hotspot_detection_detection_type | HOTSPOT_DETECTION | DETECTION_TYPE | NO ACTION | A code in use must not be deleted |
| fk_hotspot_detection_fire_alert | HOTSPOT_DETECTION | FIRE_ALERT | ON DELETE SET NULL | Satellite observations stay on record if an alert is deleted |
| fk_alert_response_fire_alert | ALERT_RESPONSE | FIRE_ALERT | ON DELETE CASCADE | A response cannot exist without its alert |
| fk_alert_response_ranger_post | ALERT_RESPONSE | RANGER_POST | NO ACTION | Response history must keep its post |
| fk_response_ranger_alert_response | RESPONSE_RANGER | ALERT_RESPONSE | ON DELETE CASCADE | Team rows go with their response |
| fk_response_ranger_ranger | RESPONSE_RANGER | RANGER | NO ACTION | A ranger who joined a response stays on record (set INACTIVE instead) |

## 4. How key updates are handled in Oracle (no ON UPDATE CASCADE)

Primary keys here are identity numbers or fixed codes, so they are never updated. If a key ever had to change, there are two safe ways: insert a new parent row with the new key, move the child rows to it, then delete the old parent; or declare the foreign key `DEFERRABLE INITIALLY DEFERRED` so the parent and children can be updated in one transaction and Oracle checks the rule at COMMIT. Rewrite this in your own words before you submit.

## 5. Indexes

Foreign-key columns are indexed (Oracle does not do it automatically). `satellite_id` in HOTSPOT_DETECTION is covered by the leading column of the unique index `uq_hotspot_detection_natural_key`, and `area_id` / `response_id` in the junction tables are covered by the leading column of their primary keys. Full list with one-line reasons: `database/ddl/03_indexes.sql`.

## 6. Added in Phase VI

HOLIDAYS and AUDIT_LOG. Helper tables used only for loading: STG_MODIS_RAW and CLEAN_LOG (see `database/dml/05_staging_load.sql`).
