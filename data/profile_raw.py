#!/usr/bin/env python3
# Name: Shema Vainqueur | Student ID: 20251SEN313 | Project: WildfireWatch Rwanda
# Purpose: read-only quality profile of every CSV in data/raw/. It never changes the raw files.
# Run from the repo root:  python data/profile_raw.py
import csv, glob, collections, datetime

# Rough bounding box around Rwanda (used only to COUNT suspicious coordinates, nothing is fixed)
LAT_MIN, LAT_MAX, LON_MIN, LON_MAX = -2.90, -1.00, 28.80, 31.00

rows, per_file = [], {}
for path in sorted(glob.glob('data/raw/*.csv')):
    with open(path, newline='', encoding='utf-8') as f:
        r = list(csv.DictReader(f))
    per_file[path] = len(r)
    rows += r

n = len(rows)
cols = list(rows[0].keys()) if rows else []
print(f"Files: {len(per_file)}   Total records: {n}")
for p, c in per_file.items():
    print(f"  {p}: {c}")

print("\nMissing or blank values per column")
for c in cols:
    print(f"  {c}: {sum(1 for x in rows if (x[c] or '').strip() == '')}")

full_dup = n - len({tuple(x.values()) for x in rows})
key_dup = n - len({(x['latitude'], x['longitude'], x['acq_date'], x['acq_time'], x['satellite']) for x in rows})
print(f"\nExact duplicate rows: {full_dup}")
print(f"Duplicates on (latitude, longitude, acq_date, acq_time, satellite): {key_dup}")

def num(x, c):
    try: return float(x[c])
    except ValueError: return None

out_bbox = sum(1 for x in rows if num(x,'latitude') is None or num(x,'longitude') is None or
               not (LAT_MIN <= num(x,'latitude') <= LAT_MAX and LON_MIN <= num(x,'longitude') <= LON_MAX))
print(f"Coordinates outside the Rwanda bounding box: {out_bbox}")

conf = [num(x,'confidence') for x in rows]
print(f"confidence = 0: {sum(1 for v in conf if v == 0)}   outside 0-100: {sum(1 for v in conf if v is None or v < 0 or v > 100)}")
print(f"confidence < 30 (low): {sum(1 for v in conf if v is not None and v < 30)}   30-79 (nominal): {sum(1 for v in conf if v is not None and 30 <= v < 80)}   >= 80 (high): {sum(1 for v in conf if v is not None and v >= 80)}")
print(f"confidence = 0 but frp >= 50: {sum(1 for x in rows if num(x,'confidence') == 0 and (num(x,'frp') or 0) >= 50)}")
print(f"frp <= 0 or blank: {sum(1 for x in rows if (num(x,'frp') or 0) <= 0)}")

bad_date = 0
for x in rows:
    try: datetime.datetime.strptime(x['acq_date'], '%Y-%m-%d')
    except ValueError: bad_date += 1
bad_time = sum(1 for x in rows if not (len(x['acq_time']) == 4 and x['acq_time'].isdigit() and int(x['acq_time'][:2]) < 24 and int(x['acq_time'][2:]) < 60))
print(f"Dates that do not parse as YYYY-MM-DD: {bad_date}")
print(f"acq_time not a valid HHMM (4 digits, text with leading zeros): {bad_time}")

for c in ['satellite', 'instrument', 'daynight', 'type', 'version']:
    print(f"\n{c}: {dict(collections.Counter(x[c] for x in rows))}")

by_year = collections.Counter(x['acq_date'][:4] for x in rows)
print(f"\nRecords per year: {dict(sorted(by_year.items()))}")

passes = collections.Counter((x['acq_date'], x['acq_time'], x['satellite']) for x in rows)
multi = {k: v for k, v in passes.items() if v > 1}
print(f"Satellite passes (date, time, satellite): {len(passes)}   passes with more than one hotspot: {len(multi)}   largest: {max(passes.values()) if passes else 0}")
print(f"Distinct acquisition dates: {len({x['acq_date'] for x in rows})}")

if n < 500:
    print(f"\nWARNING: Phase II needs at least 500 records; you have {n}. Download the other years.")
