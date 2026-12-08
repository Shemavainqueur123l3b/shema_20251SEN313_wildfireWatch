import os
from datetime import date

import altair as alt
import oracledb
import pandas as pd
import streamlit as st


def get_connection():
    return oracledb.connect(
        user=os.environ["ORACLE_USER"],
        password=os.environ["ORACLE_PASSWORD"],
        dsn=os.environ["ORACLE_DSN"],
    )


def query(sql, params=None):
    with get_connection() as connection:
        with connection.cursor() as cursor:
            cursor.execute(sql, params or {})
            columns = [column[0].lower() for column in cursor.description]
            return pd.DataFrame(cursor.fetchall(), columns=columns)


def display_table(data: pd.DataFrame, light_mode: bool) -> None:
    if light_mode:
        styled_data = (
            data.style.format(na_rep="None").set_properties(
                **{
                    "background-color": "#ffffff",
                    "color": "#1f2937",
                    "border-color": "#dfe5ef",
                }
            )
            .set_table_styles(
                [
                    {
                        "selector": "table",
                        "props": [
                            ("width", "100%"),
                            ("border-collapse", "collapse"),
                            ("background-color", "#ffffff"),
                        ],
                    },
                    {
                        "selector": "th",
                        "props": [
                            ("background-color", "#ffffff"),
                            ("color", "#1f2937"),
                            ("border", "1px solid #dfe5ef"),
                        ],
                    },
                    {
                        "selector": "td",
                        "props": [
                            ("background-color", "#ffffff"),
                            ("color", "#1f2937"),
                            ("border", "1px solid #dfe5ef"),
                        ],
                    },
                ]
            )
        )
        with st.container(height=500):
            st.table(styled_data)
    else:
        st.dataframe(data, use_container_width=True)


st.set_page_config(page_title="WildfireWatch Rwanda", layout="wide")

menu, appearance = st.columns([8, 2])
with menu:
    selected_page = st.radio(
        "Menu",
        ["Dashboard"],
        horizontal=True,
        label_visibility="collapsed",
    )
with appearance:
    light_mode = st.toggle("Light mode", value=False)

if selected_page != "Dashboard":
    st.stop()

if light_mode:
    st.markdown(
        """
        <style>
        [data-testid="stAppViewContainer"], [data-testid="stHeader"] {
            background-color: #f7f9fc;
        }
        [data-testid="stSidebar"] {
            background-color: #edf2f7;
        }
        [data-testid="stAppViewContainer"] h1,
        [data-testid="stAppViewContainer"] h2,
        [data-testid="stAppViewContainer"] h3,
        [data-testid="stAppViewContainer"] h4,
        [data-testid="stAppViewContainer"] p,
        [data-testid="stWidgetLabel"] p,
        [data-testid="stMetricLabel"],
        [data-testid="stMetricValue"] {
            color: #1f2937 !important;
        }
        [data-testid="stMetric"] {
            background-color: #ffffff;
            border: 1px solid #dfe5ef;
            border-radius: 0.6rem;
            padding: 1rem;
        }
        [data-testid="stTextInput"] input {
            background-color: #ffffff;
            color: #1f2937;
        }
        [data-testid="stTextInput"] input::placeholder {
            color: #1f2937;
            opacity: 1;
        }
        </style>
        """,
        unsafe_allow_html=True,
    )

st.title("WildfireWatch Rwanda")
st.caption("Live Oracle dashboard - PDB b_20251sen313_shema_fire_db")

try:
    hotspot_kpis = query(
        """
        SELECT COUNT(*) AS hotspot_count,
               ROUND(AVG(confidence), 1) AS average_confidence,
               ROUND(SUM(frp_mw), 1) AS total_frp_mw
        FROM shema_admin.hotspot_detection
        """
    )
    k1, k2, k3 = st.columns(3)
    k1.metric("Hotspots", int(hotspot_kpis.iloc[0]["hotspot_count"]))
    k2.metric("Average confidence", hotspot_kpis.iloc[0]["average_confidence"])
    k3.metric("Total FRP (MW)", hotspot_kpis.iloc[0]["total_frp_mw"])

    monthly = query(
        """
        SELECT TO_CHAR(acq_datetime, 'YYYY-MM') AS month,
               COUNT(*) AS hotspot_count,
               ROUND(SUM(frp_mw), 1) AS total_frp_mw
        FROM shema_admin.hotspot_detection
        GROUP BY TO_CHAR(acq_datetime, 'YYYY-MM')
        ORDER BY month
        """
    )
    st.subheader("Monthly hotspots")
    if not monthly.empty:
        if light_mode:
            monthly_chart = (
                alt.Chart(monthly)
                .mark_line(point=True, color="#008fa3")
                .encode(
                    x=alt.X("month:N", title="Month"),
                    y=alt.Y("hotspot_count:Q", title="Hotspots"),
                    tooltip=[
                        alt.Tooltip("month:N", title="Month"),
                        alt.Tooltip("hotspot_count:Q", title="Hotspots"),
                    ],
                )
                .properties(height=320)
                .configure(background="#ffffff")
                .configure_view(fill="#ffffff", stroke="#dfe5ef")
                .configure_axis(
                    labelColor="#334155",
                    titleColor="#1f2937",
                    gridColor="#e5e7eb",
                )
            )
            st.altair_chart(
                monthly_chart,
                use_container_width=True,
                theme=None,
            )
        else:
            st.line_chart(monthly.set_index("month")[["hotspot_count"]])

    st.subheader("Operational decisions")
    alert_counts = query(
        """
        SELECT COUNT(CASE WHEN status = 'OPEN' THEN 1 END) AS awaiting_dispatch,
               COUNT(CASE WHEN status = 'DISPATCHED' THEN 1 END) AS awaiting_arrival,
               COUNT(CASE WHEN status = 'RESPONDED' THEN 1 END) AS awaiting_closure,
               COUNT(CASE WHEN risk_level = 'CRITICAL'
                           AND status <> 'CLOSED' THEN 1 END) AS active_critical
        FROM shema_admin.fire_alert
        """
    ).iloc[0]
    awaiting_dispatch = int(alert_counts["awaiting_dispatch"])
    awaiting_arrival = int(alert_counts["awaiting_arrival"])
    awaiting_closure = int(alert_counts["awaiting_closure"])
    active_critical = int(alert_counts["active_critical"])

    decision_metrics = st.columns(4)
    decision_metrics[0].metric("Active critical", active_critical)
    decision_metrics[1].metric("Awaiting dispatch", awaiting_dispatch)
    decision_metrics[2].metric("Awaiting arrival", awaiting_arrival)
    decision_metrics[3].metric("Awaiting closure", awaiting_closure)

    if active_critical:
        st.error(
            f"Priority: review {active_critical} active critical alert(s) and confirm response progress."
        )
    if awaiting_dispatch:
        st.warning(
            f"{awaiting_dispatch} open alert(s) are awaiting dispatch."
        )
    if awaiting_arrival:
        st.info(
            f"Confirm ranger arrival for {awaiting_arrival} dispatched alert(s)."
        )
    if awaiting_closure:
        st.info(
            f"Review outcomes and close {awaiting_closure} responded alert(s) when resolved."
        )
    if not any(
        (active_critical, awaiting_dispatch, awaiting_arrival, awaiting_closure)
    ):
        st.success("No active alerts require action. Continue monitoring detections.")

    st.subheader("Critical alerts for review")
    critical_alerts = query(
        """
        SELECT alert_id, risk_level, status, opened_at,
               ROUND((SYSDATE - opened_at) * 24, 1) AS age_hours
        FROM shema_admin.fire_alert
        WHERE risk_level = 'CRITICAL'
          AND status <> 'CLOSED'
        ORDER BY CASE status
                     WHEN 'OPEN' THEN 1
                     WHEN 'DISPATCHED' THEN 2
                     ELSE 3
                 END,
                 opened_at
        FETCH FIRST 25 ROWS ONLY
        """
    )
    if critical_alerts.empty:
        st.success("No active critical alerts need review.")
    else:
        display_table(critical_alerts, light_mode)

    st.subheader("Ranger arrival confirmations")
    try:
        ranger_confirmations = query(
            """
            SELECT r.response_id, a.alert_id, a.risk_level,
                   a.status AS alert_status, r.post_id, r.dispatched_at,
                   r.arrived_at,
                   CASE
                       WHEN r.response_id IS NULL THEN 'MISSING RESPONSE'
                       WHEN r.arrived_at IS NULL THEN 'PENDING'
                       ELSE 'CONFIRMED'
                   END AS confirmation_status,
                   r.outcome
            FROM shema_admin.fire_alert a
            LEFT JOIN shema_admin.alert_response r ON r.alert_id = a.alert_id
            WHERE a.status IN ('DISPATCHED', 'RESPONDED')
            ORDER BY CASE WHEN r.arrived_at IS NULL THEN 1 ELSE 2 END,
                     r.dispatched_at
            FETCH FIRST 25 ROWS ONLY
            """
        )
    except oracledb.DatabaseError as error:
        st.warning(
            "The ranger confirmation table needs SELECT access to "
            "SHEMA_ADMIN.ALERT_RESPONSE. As shema_admin, run "
            "`GRANT SELECT ON alert_response TO wildfire_dashboard;`."
        )
        st.caption("Oracle error: " + str(error))
    else:
        st.caption(
            "PENDING has no arrival time; CONFIRMED has one; MISSING RESPONSE means no response row is linked."
        )
        if ranger_confirmations.empty:
            st.info("There are no dispatched or responded alerts to confirm.")
        else:
            display_table(ranger_confirmations, light_mode)

    active_alerts = query(
        """
        SELECT alert_id, risk_level, status, opened_at,
               ROUND((SYSDATE - opened_at) * 24, 1) AS age_hours
        FROM shema_admin.fire_alert
        WHERE status <> 'CLOSED'
        ORDER BY CASE risk_level
                     WHEN 'CRITICAL' THEN 1
                     WHEN 'HIGH' THEN 2
                     WHEN 'MEDIUM' THEN 3
                     ELSE 4
                 END,
                 opened_at
        FETCH FIRST 25 ROWS ONLY
        """
    )
    st.caption("Prioritized active alerts, oldest first within each risk level (up to 25).")
    if active_alerts.empty:
        st.info("There are no active alerts to report.")
    else:
        display_table(active_alerts, light_mode)
        st.download_button(
            "Download active-alert report (CSV)",
            data=active_alerts.to_csv(index=False).encode("utf-8"),
            file_name="wildfirewatch_active_alerts.csv",
            mime="text/csv",
        )

    st.subheader("Recent alerts")
    alerts = query(
        """
        SELECT alert_id, risk_level, status, opened_at, closed_at
        FROM shema_admin.fire_alert
        ORDER BY opened_at DESC
        FETCH FIRST 25 ROWS ONLY
        """
    )
    display_table(alerts, light_mode)

    st.subheader("Protected search")
    search_text = st.text_input("Satellite name")
    if search_text:
        # Bind variable: search_text is always a value, never executable SQL.
        detections = query(
            """
            SELECT h.detection_id, h.acq_datetime, h.latitude, h.longitude,
                   h.confidence, h.frp_mw
            FROM shema_admin.hotspot_detection h
            JOIN shema_admin.satellite s ON s.satellite_id = h.satellite_id
            WHERE s.satellite_name = :search_text
            FETCH FIRST 100 ROWS ONLY
            """,
            {"search_text": search_text},
        )
        display_table(detections, light_mode)

    st.subheader("Audit log")
    audit = query(
        """
        SELECT audit_id, db_user, action_date, table_name,
               operation, result, message
        FROM shema_admin.audit_log
        ORDER BY audit_id DESC
        FETCH FIRST 50 ROWS ONLY
        """
    )
    display_table(audit, light_mode)
except KeyError as error:
    st.error("Missing environment variable: " + str(error))
except Exception as error:
    st.error("Could not connect to Oracle: " + str(error))
