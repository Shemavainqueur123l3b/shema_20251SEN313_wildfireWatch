# Dataset card: NASA FIRMS MODIS active-fire detections, Rwanda

| Item | Value |
|---|---|
| Source | NASA FIRMS, country archive download: https://firms.modaps.eosdis.nasa.gov/country/ |
| Product | MODIS Collection 6.1 active fire and thermal anomalies (Terra and Aqua), product `version` 61.03 |
| Licence / terms | NASA FIRMS data is available for educational use; the NASA acknowledgement text is in `docs/research/research_log.md`. The exact Earthdata terms page should be checked before public distribution. |
| Format | CSV, comma-separated, one header row, 15 columns |
| Files | `data/raw/modis_2025_Rwanda.csv` (135 records). This is the currently available real NASA FIRMS Rwanda file in the repository. |
| Size | 135 real records in the current raw file. Additional years must be obtained from NASA FIRMS to expand the repository beyond the Phase II 500-record target without inventing rows. |
| Date collected | 13 November 2026 (2025 file) |
| One record is | One MODIS thermal-anomaly pixel (about 1 km) detected by Terra or Aqua at one overpass time |
| Personal data | None: satellite detections only |
| Raw file rule | Files in `data/raw/` are never edited. Cleaning happens in staging tables in Phase IV. |

## Columns
latitude, longitude, brightness, scan, track, acq_date, acq_time, satellite, instrument, confidence, version, bright_t31, frp, daynight, type

## Quality check (counts, nothing fixed yet)
Produced by `python data/profile_raw.py`, which only reads the files. **Re-run it after adding the other years and paste the new numbers here.**

| Check | Count (2025 file, 135 records) |
|---|---|
| Missing or blank values (any column) | 0 |
| Exact duplicate rows | 0 |
| Duplicates on (latitude, longitude, acq_date, acq_time, satellite) | 0 |
| Coordinates outside a bounding box around Rwanda | 0 |
| Dates that do not parse as YYYY-MM-DD | 0 |
| `acq_time` values stored as 4-digit text (need conversion to a time) | 135 |
| Numeric columns that arrive as text (latitude, longitude, brightness, scan, track, confidence, bright_t31, frp, type) | 9 of 15 columns, all 135 rows |
| confidence = 0 | 2 |
| confidence = 0 but frp ≥ 50 (contradictory) | 1 |
| Low confidence (below 30) | 6 |
| Nominal confidence (30 to 79) | 85 |
| High confidence (80 or more) | 44 |
| `type` = 2 (not a presumed vegetation fire) | 1 |
| Night detections (`daynight` = N) | 11 |
| Aqua / Terra records | 88 / 47 |
| Satellite passes (date, time, satellite) | 52 |
| Passes with more than one hotspot | 26 (largest: 13) |
| Distinct acquisition dates | 44 |

**Findings for Phase IV:** convert text to numbers and dates; decide how to treat the 2 confidence-0 rows; group same-pass hotspots into one alert; the file has no district, park or ranger post, so those tables are built separately.
