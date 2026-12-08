# TKPROF Transaction Comparison

Student: Shema Vainqueur
PDB: b_20251sen313_shema_fire_db

## Trace A

Command: `trace_commands.txt`, transaction A.

Source: `wildfire_allowed.txt`, generated from the live PDB on 7 December 2026.

| Item | TKPROF value |
|---|---|
| Parse count/time | 1 call; 0.02 s CPU, 0.03 s elapsed |
| Execute count/time | 1 call; 0.00 s CPU, 0.00 s elapsed |
| Fetch count/time | 2 calls; 0.00 s CPU, 0.00 s elapsed |
| Rows returned / consistent gets | 2 / 25 |

## Trace B

Command: `trace_commands.txt`, transaction B.
Source: `wildfire_window.txt`, generated from the live PDB on 7 December 2026.

| Item | TKPROF value |
|---|---|
| Parse count/time | 1 call; 0.05 s CPU, 0.06 s elapsed |
| Execute count/time | 1 call; 0.00 s CPU, 0.00 s elapsed |
| Fetch count/time | 4 calls; 1.02 s CPU, 1.12 s elapsed |
| Rows returned / consistent gets | 32 / 951 |

## Interpretation

The selective aggregate returned two satellite totals in 0.03 seconds elapsed. The window query returned 32 district-month rows in 1.18 seconds and performed repeated nearest-district Haversine calculations for the 135 detections. The figures are specific to this PDB and dataset size. For larger loads, precompute district assignments or use spatial/indexed location lookups to avoid repeating the nearest-district calculation.
