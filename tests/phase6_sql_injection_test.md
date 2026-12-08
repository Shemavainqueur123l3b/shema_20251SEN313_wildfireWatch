# SQL Injection Test

The attack value is:

```text
Terra' OR '1'='1
```

In `innovation/app.py`, this value is passed through a bind variable:

```python
WHERE s.satellite_name = :search_text
```

Python-oracledb sends `Terra' OR '1'='1` as a literal value. It cannot alter the `WHERE` clause or add a second SQL condition. The expected result is zero rows unless a satellite is literally named with that string, and the application should show no audit or data changes.

Unsafe form never used:

```python
sql = "WHERE s.satellite_name = '" + search_text + "'"
```
