# WildfireWatch Rwanda - Business Process Explanation

**Student:** Shema Vainqueur
**Student ID:** 20251SEN313
**Group:** B
**Project:** WildfireWatch Rwanda
**Modeling tool:** diagrams.net (draw.io)

## Selected process

The selected process is the response to a satellite-detected fire hotspot. It begins when NASA FIRMS provides a MODIS observation and ends when a responsible ranger team closes the fire alert or records it as a false alarm. The process ensures that a high-confidence detection becomes a visible alert, receives a response team, is monitored until arrival and outcome, and remains auditable for later reporting.

## Actors and responsibilities

| Actor | Responsibility |
|---|---|
| NASA FIRMS / satellite feed | Supplies real acquisition data, coordinates, confidence and fire radiative power |
| Database administrator or scheduled loader | Imports the CSV, validates it and runs the alert-opening procedure |
| System / PL/SQL procedures | Calculates risk, finds the nearest post and creates the alert and dispatch |
| Dispatch coordinator | Reviews open alerts and confirms or changes the assigned post |
| Ranger post | Receives the dispatch and sends an appropriate team |
| Ranger team | Travels to the location, records arrival and reports the outcome |
| Manager | Reviews frequency, response time and repeat detections |
| Audit subsystem / Oracle triggers | Records allowed and denied mutations |

## Process flow

The process starts when a cleaned MODIS row is loaded. The database checks its coordinates, confidence and fire radiative power. If the row is invalid, the load rejects it and records the reason. If it is valid, the system checks for an existing alert for the same satellite pass. A single pass may contain several hotspots, so valid detections are grouped into one alert. The risk level is calculated from the maximum fire radiative power and confidence. The nearest ranger post is selected using the Haversine calculation, and a team is dispatched.

The ranger post updates the dispatch when the team arrives. At that point the database checks the arrival time against the dispatch time and records the outcome. A manager or dispatch coordinator closes the alert only after a response exists. Any open alert that has not received an arrival can be escalated by the scheduled package procedure. If it is closing or updating a weekday or a listed holiday, the Phase VI triggers deny the mutation. Every denied or allowed attempt is written to the audit log by an autonomous transaction.

## Information movement and decisions

Coordinates and detection measurements move from the raw CSV through the staging table into `HOTSPOT_DETECTION`. The `sp_open_alert` procedure reads detections and writes `FIRE_ALERT`. `sp_assign_post` uses `fn_nearest_post` and writes `ALERT_RESPONSE` and `RESPONSE_RANGER`. The arrival procedure updates `ALERT_RESPONSE`, and the closure procedure updates `FIRE_ALERT`.

Management decisions use window-function reports and views: monthly fire frequency, districts with the highest risk, alert response time and unanswered escalations. These outputs support ranger deployment, seasonal planning and accountability.
