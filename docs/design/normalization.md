# Normalization: UNF → 1NF → 2NF → 3NF

**Student:** Shema Vainqueur | **ID:** 20251SEN313 | **Project:** WildfireWatch Rwanda
**Raw data:** `data/raw/modis_2025_Rwanda.csv` (NASA FIRMS, MODIS Terra/Aqua). Every data row shown below is a real row from this file.

## 1. Entities identified (Task 3)

| Entity (table) | Why it exists | Comes from |
|---|---|---|
| HOTSPOT_DETECTION | One satellite fire pixel: the main fact table | raw CSV rows |
| SATELLITE | Terra or Aqua and its instrument | `satellite`, `instrument` |
| DETECTION_TYPE | Meaning of the `type` code (0, 2, ...) | `type` |
| IMPORT_BATCH | One load of one source file; holds the product version | `version` + file name |
| FIRE_ALERT | A fire event the system opens (groups the detections of one fire) | business process (Phase I) |
| ALERT_RESPONSE | A ranger post dispatched to an alert | business process |
| RESPONSE_RANGER | **Junction:** many rangers join many responses | business process |
| RANGER_POST, RANGER | Where responders are based and who they are (codes only, no names) | reference data (simulated) |
| DISTRICT, PROTECTED_AREA | Where fires happen | reference data (public administrative units) |
| PROTECTED_AREA_DISTRICT | **Junction:** a park can span several districts, and a district can hold several areas | reference data |

That is **12 related tables**, including **2 junction tables** that resolve many-to-many relationships. HOLIDAYS and AUDIT_LOG are added in Phase VI.

## 2. UNF: unnormalised form

The CSV is flat, but the real-world record is nested: one satellite **pass** (date, time, satellite) detects a **list** of hotspots.

```
PASS { acq_date: 2025-08-05, acq_time: 0715, satellite: Terra, instrument: MODIS, version: 61.03,
       hotspots: [
         { lat: -1.4594, lon: 30.5713, brightness: 383.6, confidence: 100, frp: 159.6, daynight: D, type: 0 },
         { lat: -1.4431, lon: 30.5825, brightness: 328, confidence: 83, frp: 19.1, daynight: D, type: 0 },
         { lat: -1.4481, lon: 30.5551, brightness: 317.3, confidence: 50, frp: 10.2, daynight: D, type: 0 },
         ... 10 more hotspots in this same pass ] }
```

**Problem:** one pass holds a repeating list of hotspots (a **repeating group**). In the 2025 file, 26 of 52 passes hold more than one hotspot, and the largest holds 13.

## 3. 1NF: remove the repeating group

One row per hotspot, every column holds a single value. Key: **(acq_date, acq_time, satellite, latitude, longitude)**.

| acq_date | acq_time | satellite | instrument | version | latitude | longitude | brightness | confidence | frp | daynight | type |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 2025-08-05 | 0715 | Terra | MODIS | 61.03 | -1.4594 | 30.5713 | 383.6 | 100 | 159.6 | D | 0 |
| 2025-08-05 | 0715 | Terra | MODIS | 61.03 | -1.4431 | 30.5825 | 328 | 83 | 19.1 | D | 0 |
| 2025-08-05 | 0715 | Terra | MODIS | 61.03 | -1.4481 | 30.5551 | 317.3 | 50 | 10.2 | D | 0 |
| 2025-07-14 | 1222 | Aqua | MODIS | 61.03 | -1.5128 | 30.6161 | 319.2 | 71 | 35.3 | D | 0 |
| 2025-07-14 | 1222 | Aqua | MODIS | 61.03 | -1.5153 | 30.5995 | 317.3 | 51 | 31 | D | 0 |

**Dependency removed:** the repeating group (the hotspot list inside a pass).

## 4. 2NF: remove partial dependencies

With that composite key, some columns depend on only part of it, or on none of it:

- `instrument` depends only on `satellite` (Terra and Aqua both carry MODIS), which is a **partial dependency**.
- `version` (61.03) depends on none of the key: it describes the **file/batch** the row came from, not the hotspot.

**SATELLITE**

| satellite_id | satellite_name | instrument |
|---|---|---|
| 1 | Aqua | MODIS |
| 2 | Terra | MODIS |

**IMPORT_BATCH**

| batch_id | source_file | product_version | record_count |
|---|---|---|---|
| 1 | modis_2025_Rwanda.csv | 61.03 | 135 |

**HOTSPOT_DETECTION** (surrogate key `detection_id` added, so every other column depends on the whole key)

| detection_id | batch_id | satellite_id | acq_date | acq_time | latitude | longitude | brightness | confidence | frp | day_night | type |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 1 | 2 | 2025-08-05 | 0715 | -1.4594 | 30.5713 | 383.6 | 100 | 159.6 | D | 0 |
| 2 | 1 | 2 | 2025-08-05 | 0715 | -1.4431 | 30.5825 | 328 | 83 | 19.1 | D | 0 |
| 3 | 1 | 2 | 2025-08-05 | 0715 | -1.4481 | 30.5551 | 317.3 | 50 | 10.2 | D | 0 |
| 4 | 1 | 1 | 2025-07-14 | 1222 | -1.5128 | 30.6161 | 319.2 | 71 | 35.3 | D | 0 |

**Dependencies removed:** the partial dependency `satellite → instrument`, and the batch-level attribute `version`.

## 5. 3NF: remove transitive dependencies

- `type` is only a code. Once its meaning is stored, `detection_id → type → type_description` is a **transitive dependency**, so the code and its description move to **DETECTION_TYPE**. Real example: the detection on `2025-05-27` at lat `-1.6827`, lon `29.2381` has `type = 2`, so it is not a presumed vegetation fire.
- On the business side, a district's province depends on the district, not on a post or a detection, so district details live only in **DISTRICT**. A post's district is stored once in **RANGER_POST**.

**DETECTION_TYPE** (descriptions follow the FIRMS MODIS documentation; confirm them before Phase IV)

| type_code | type_description |
|---|---|
| 0 | Presumed vegetation fire |
| 1 | Active volcano |
| 2 | Other static land source |
| 3 | Offshore detection |

**HOTSPOT_DETECTION (3NF)**

| detection_id | batch_id | satellite_id | type_code | acq_datetime | latitude | longitude | brightness_k | confidence | frp_mw | day_night |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 1 | 2 | 0 | 2025-08-05 07:15 | -1.4594 | 30.5713 | 383.6 | 100 | 159.6 | D |
| 2 | 1 | 2 | 0 | 2025-08-05 07:15 | -1.4431 | 30.5825 | 328 | 83 | 19.1 | D |
| 3 | 1 | 2 | 0 | 2025-08-05 07:15 | -1.4481 | 30.5551 | 317.3 | 50 | 10.2 | D |
| 4 | 1 | 1 | 0 | 2025-07-14 12:22 | -1.5128 | 30.6161 | 319.2 | 71 | 35.3 | D |

**Dependency removed:** the transitive dependency `type → type_description`.

**Design decisions (so they are not mistaken for 3NF violations):**
- **The district of a detection is NOT stored.** It can be derived from latitude and longitude, so storing it would create a dependency between non-key columns. Reports get it through a PL/SQL function and a view in Phase V.
- **`risk_level` lives on FIRE_ALERT.** It is a decision recorded when the alert is opened (from confidence and FRP) and it can be reviewed later.
- **One alert groups many detections.** The proposal said each hotspot may open one alert. After finding that 26 of 52 passes have several hotspots, I changed it: many detections of one fire point to one alert through `HOTSPOT_DETECTION.alert_id` (optional).
- **Rangers are stored as codes** (for example RGR-001), not names, so no personal data is held.

## 6. Field mapping and cleaning checklist (Task 5)

All 15 raw fields are used; none is dropped.

| Raw field | Target table.column | Conversion needed in Phase IV |
|---|---|---|
| latitude | HOTSPOT_DETECTION.latitude | text → NUMBER |
| longitude | HOTSPOT_DETECTION.longitude | text → NUMBER |
| brightness | HOTSPOT_DETECTION.brightness_k | text → NUMBER (Kelvin) |
| scan | HOTSPOT_DETECTION.scan_km | text → NUMBER |
| track | HOTSPOT_DETECTION.track_km | text → NUMBER |
| acq_date | HOTSPOT_DETECTION.acq_datetime | text `YYYY-MM-DD`, combined with `acq_time` → DATE |
| acq_time | HOTSPOT_DETECTION.acq_datetime | 4-digit text `HHMM` with leading zeros → time part; confirm the time zone in the FIRMS documentation |
| satellite | SATELLITE.satellite_name (`satellite_id` FK in HOTSPOT_DETECTION) | insert once, trim text |
| instrument | SATELLITE.instrument | insert once per satellite |
| confidence | HOTSPOT_DETECTION.confidence | text → NUMBER 0 to 100, with a CHECK |
| version | IMPORT_BATCH.product_version | keep as text (`61.03`) |
| bright_t31 | HOTSPOT_DETECTION.bright_t31_k | text → NUMBER |
| frp | HOTSPOT_DETECTION.frp_mw | text → NUMBER (megawatts) |
| daynight | HOTSPOT_DETECTION.day_night | CHECK in ('D','N') |
| type | DETECTION_TYPE.type_code (`type_code` FK in HOTSPOT_DETECTION) | text → NUMBER |
| *(file name)* | IMPORT_BATCH.source_file | added by the loader, not in the CSV |

**Phase IV cleaning checklist:** trim all text; convert numbers and dates; build `acq_datetime`; remove exact duplicates (0 found in 2025); check the key `(latitude, longitude, acq_datetime, satellite)` for duplicates across years; review confidence-0 rows; record how many rows each step changed.

## 7. Relationships and cardinality

| Parent | Child | Parent side | Child side |
|---|---|---|---|
| IMPORT_BATCH | HOTSPOT_DETECTION | exactly one | zero or many |
| SATELLITE | HOTSPOT_DETECTION | exactly one | zero or many |
| DETECTION_TYPE | HOTSPOT_DETECTION | exactly one | zero or many |
| FIRE_ALERT | HOTSPOT_DETECTION | zero or one (a detection may have no alert) | one or many (an alert has at least one detection) |
| FIRE_ALERT | ALERT_RESPONSE | exactly one | zero or many (no response means the alert is still open) |
| RANGER_POST | ALERT_RESPONSE | exactly one | zero or many |
| ALERT_RESPONSE | RESPONSE_RANGER | exactly one | zero or many |
| RANGER | RESPONSE_RANGER | exactly one | zero or many |
| RANGER_POST | RANGER | exactly one | zero or many |
| DISTRICT | RANGER_POST | exactly one | zero or many |
| PROTECTED_AREA | RANGER_POST | zero or one (a post may be outside any area) | zero or many |
| PROTECTED_AREA | PROTECTED_AREA_DISTRICT | exactly one | zero or many |
| DISTRICT | PROTECTED_AREA_DISTRICT | exactly one | zero or many |

ERD: `docs/design/erd.png` (source `erd.dot`). Column meanings: `docs/design/data_dictionary.md`.

## 8. Class demo: follow one record (5 minutes)

Raw row: `-1.4594,30.5713,383.6,1,1,2025-08-05,0715,Terra,MODIS,100,61.03,304.1,159.6,D,0`

| Raw value | Ends up in |
|---|---|
| Terra, MODIS | SATELLITE row `Terra / MODIS`; HOTSPOT_DETECTION.satellite_id points to it |
| 61.03 and the file name | IMPORT_BATCH row for `modis_2025_Rwanda.csv`; HOTSPOT_DETECTION.batch_id points to it |
| type = 0 | DETECTION_TYPE row `0`; HOTSPOT_DETECTION.type_code points to it |
| 2025-08-05 and 0715 | HOTSPOT_DETECTION.acq_datetime = 2025-08-05 07:15 |
| lat -1.4594, lon 30.5713 | HOTSPOT_DETECTION.latitude and longitude |
| brightness 383.6, bright_t31 304.1, scan 1, track 1 | brightness_k, bright_t31_k, scan_km, track_km |
| confidence 100, frp 159.6, daynight D | confidence, frp_mw, day_night |
| *(nothing in the CSV)* | Later, `open_alert` creates a FIRE_ALERT linked through HOTSPOT_DETECTION.alert_id; ALERT_RESPONSE links the alert to a ranger post |
