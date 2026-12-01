# Data dictionary (Phase II, logical design)

**Student:** Shema Vainqueur | **ID:** 20251SEN313 | **Project:** WildfireWatch Rwanda
Oracle data types and sizes are left out on purpose; they are added in Phase IV. "Req" means the value must be present (NOT NULL). Tables marked *(simulated)* hold reference data I build myself, because FIRMS does not provide them.

## IMPORT_BATCH: one load of one source file
| Column | Key | Req | Unique | Meaning |
|---|---|---|---|---|
| batch_id | PK | Yes | Yes | Identifier of the load |
| source_file | | Yes | Yes | File name loaded, for example `modis_2025_Rwanda.csv` |
| product_version | | Yes | No | FIRMS product version from the CSV (`61.03`) |
| load_date | | Yes | No | Date the file was loaded |
| record_count | | Yes | No | Rows loaded, used to check that nothing was lost |

## SATELLITE
| Column | Key | Req | Unique | Meaning |
|---|---|---|---|---|
| satellite_id | PK | Yes | Yes | Identifier |
| satellite_name | | Yes | Yes | `Terra` or `Aqua` |
| instrument | | Yes | No | Sensor on board (`MODIS`) |

## DETECTION_TYPE
| Column | Key | Req | Unique | Meaning |
|---|---|---|---|---|
| type_code | PK | Yes | Yes | FIRMS code (0, 1, 2, 3) |
| type_description | | Yes | No | What the code means, for example presumed vegetation fire |

## HOTSPOT_DETECTION: one satellite fire pixel
| Column | Key | Req | Unique | Meaning |
|---|---|---|---|---|
| detection_id | PK | Yes | Yes | Identifier |
| batch_id | FK → IMPORT_BATCH | Yes | No | File this detection was loaded from |
| satellite_id | FK → SATELLITE | Yes | Part of UQ | Satellite that saw it |
| type_code | FK → DETECTION_TYPE | Yes | No | Kind of hotspot |
| alert_id | FK → FIRE_ALERT | No | No | Alert this detection belongs to; empty until an alert is opened |
| latitude | | Yes | Part of UQ | Pixel centre latitude (degrees) |
| longitude | | Yes | Part of UQ | Pixel centre longitude (degrees) |
| acq_datetime | | Yes | Part of UQ | Date and time of the satellite pass (from `acq_date` + `acq_time`) |
| brightness_k | | Yes | No | Brightness temperature, channel 21/22 (Kelvin) |
| bright_t31_k | | Yes | No | Brightness temperature, channel 31 (Kelvin) |
| scan_km | | Yes | No | Pixel size along scan direction (km) |
| track_km | | Yes | No | Pixel size along track direction (km) |
| frp_mw | | Yes | No | Fire radiative power (megawatts) |
| confidence | | Yes | No | Detection confidence 0 to 100 |
| day_night | | Yes | No | `D` (day) or `N` (night) |

Unique rule: (satellite_id, latitude, longitude, acq_datetime), so the same pixel cannot be loaded twice.

## FIRE_ALERT: a fire event under follow-up
| Column | Key | Req | Unique | Meaning |
|---|---|---|---|---|
| alert_id | PK | Yes | Yes | Identifier |
| risk_level | | Yes | No | LOW, MEDIUM, HIGH or CRITICAL, decided when the alert is opened |
| status | | Yes | No | OPEN, DISPATCHED, RESPONDED or CLOSED |
| opened_at | | Yes | No | When the alert was opened |
| closed_at | | No | No | When it was closed; must not be before `opened_at` |
| closure_note | | No | No | Short reason or outcome text |

## ALERT_RESPONSE: a post sent to an alert
| Column | Key | Req | Unique | Meaning |
|---|---|---|---|---|
| response_id | PK | Yes | Yes | Identifier |
| alert_id | FK → FIRE_ALERT | Yes | No | Alert being answered |
| post_id | FK → RANGER_POST | Yes | No | Post sent (the nearest one at dispatch time) |
| dispatched_at | | Yes | No | When the post was sent |
| arrived_at | | No | No | When the team arrived; empty until it does |
| outcome | | No | No | Result, for example CONTROLLED or FALSE_ALARM |

## RESPONSE_RANGER: junction (many rangers per response, many responses per ranger)
| Column | Key | Req | Unique | Meaning |
|---|---|---|---|---|
| response_id | PK, FK → ALERT_RESPONSE | Yes | Part of PK | The response |
| ranger_id | PK, FK → RANGER | Yes | Part of PK | The ranger on the team |
| role_on_team | | Yes | No | Leader or member |

## RANGER *(simulated)*
| Column | Key | Req | Unique | Meaning |
|---|---|---|---|---|
| ranger_id | PK | Yes | Yes | Identifier |
| ranger_code | | Yes | Yes | Anonymous code such as RGR-001 (no real names) |
| post_id | FK → RANGER_POST | Yes | No | Post the ranger belongs to |
| rank_title | | Yes | No | Role title |
| status | | Yes | No | ACTIVE or INACTIVE |

## RANGER_POST *(simulated)*
| Column | Key | Req | Unique | Meaning |
|---|---|---|---|---|
| post_id | PK | Yes | Yes | Identifier |
| post_name | | Yes | Yes | Name of the post |
| district_id | FK → DISTRICT | Yes | No | District where the post is |
| area_id | FK → PROTECTED_AREA | No | No | Protected area it serves, if any |
| latitude | | Yes | No | Post latitude, used to find the nearest post |
| longitude | | Yes | No | Post longitude |

## DISTRICT (public administrative units)
| Column | Key | Req | Unique | Meaning |
|---|---|---|---|---|
| district_id | PK | Yes | Yes | Identifier |
| district_name | | Yes | Yes | One of Rwanda's 30 districts |
| province | | Yes | No | Province or City of Kigali |
| centre_latitude | | Yes | No | Reference point used to assign detections to districts |
| centre_longitude | | Yes | No | Reference point longitude |

## PROTECTED_AREA *(simulated list from public park information)*
| Column | Key | Req | Unique | Meaning |
|---|---|---|---|---|
| area_id | PK | Yes | Yes | Identifier |
| area_name | | Yes | Yes | For example Akagera or Nyungwe |
| area_type | | Yes | No | National park, forest reserve and similar |

## PROTECTED_AREA_DISTRICT: junction
| Column | Key | Req | Unique | Meaning |
|---|---|---|---|---|
| area_id | PK, FK → PROTECTED_AREA | Yes | Part of PK | The protected area |
| district_id | PK, FK → DISTRICT | Yes | Part of PK | A district it lies in |

## Added later (Phase VI)
HOLIDAYS (holiday dates for the weekday and holiday rule) and AUDIT_LOG (user, date and time, table, operation, result).
