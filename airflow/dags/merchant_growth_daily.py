from datetime import datetime, timedelta
import os
from airflow import DAG
from airflow.models import Variable
from airflow.providers.snowflake.operators.snowflake import SnowflakeOperator

DEFAULT_ARGS = {"owner": "growth", "retries": 1, "retry_delay": timedelta(minutes=5)}

# Parametrize experiment
EXPERIMENT_ID = Variable.get("EXPERIMENT_ID", default_var=os.getenv("EXPERIMENT_ID", "PHOTO_TOP20_V1"))

# Point this to the folder in your Airflow image where the SQL files are copied
# e.g., /opt/airflow/dags/sql (mount or bake these files into your image)
TEMPLATE_SEARCHPATH = ["/opt/airflow/dags/sql"]

with DAG(
    "merchant_growth_daily_sql_only",
    start_date=datetime(2025, 8, 1),
    schedule_interval="0 6 * * *",
    catchup=False,
    default_args=DEFAULT_ARGS,
    tags=["growth", "sql-only"],
    template_searchpath=TEMPLATE_SEARCHPATH,
) as dag:

    # =====================================================
    # 1. REFRESH ANALYTICS VIEWS
    # =====================================================
    # Each entry is a file relative to TEMPLATE_SEARCHPATH
    refresh_views = SnowflakeOperator(
        task_id="refresh_views",
        snowflake_conn_id="snowflake",
        sql=[
            "views/v_item_cvr.sql",
            "views/v_photo_coverage.sql",
            "views/v_prep_time_metrics.sql",
            "views/v_daypart_heatmap.sql",
            "views/v_zone_metrics.sql",
            "views/v_reliability_scorecard.sql",  # <-- ensure this is the corrected version
            "views/v_promo_iroas.sql",
            "views/v_merchant_performance.sql",
            "views/v_customer_lifetime_value.sql",
            "views/v_order_analytics.sql",
            "views/v_delivery_performance.sql",
            "views/v_revenue_analytics.sql",
        ],
    )

    # =====================================================
    # 2. DATA QUALITY MONITORING
    # =====================================================
    # Will fail if the proc doesn't exist; either create it or replace with concrete SQL.
    run_data_quality_checks = SnowflakeOperator(
        task_id="run_data_quality_checks",
        snowflake_conn_id="snowflake",
        sql="CALL merchant_growth.dq.run_data_quality_checks();",
    )

    # =====================================================
    # 3. EXPERIMENT KPI SNAPSHOTS
    # =====================================================
    snapshot_kpis = SnowflakeOperator(
        task_id="snapshot_kpis",
        snowflake_conn_id="snowflake",
        sql=f"""
INSERT INTO merchant_growth.exp.daily_kpi_store
  (experiment_id, entity_id, dt, arm, kpi_primary, pre_covariate, kpi_secondary)
SELECT
  '{EXPERIMENT_ID}'                                AS experiment_id,
  TO_VARCHAR(i.item_id)                            AS entity_id,
  i.dt                                             AS dt,
  a.arm                                            AS arm,
  i.item_cvr                                       AS kpi_primary,
  i.preperiod_cvr                                  AS pre_covariate,
  OBJECT_CONSTRUCT('late_rate', p.late_rate, 'eta_error', p.eta_error_avg) AS kpi_secondary
FROM merchant_growth.analytics.v_item_cvr i
JOIN merchant_growth.exp.assignments a
  ON a.experiment_id = '{EXPERIMENT_ID}'
 AND a.entity_id     = TO_VARCHAR(i.item_id)
LEFT JOIN merchant_growth.analytics.v_prep_time_metrics p
  ON p.merchant_id = i.merchant_id AND p.dt = i.dt
WHERE i.dt = DATEADD(day, -1, CURRENT_DATE());
""",
    )

    # =====================================================
    # 4. EXPERIMENT ANALYSIS
    # =====================================================
    apply_cuped = SnowflakeOperator(
        task_id="apply_cuped",
        snowflake_conn_id="snowflake",
        sql=f"CALL merchant_growth.exp.sp_apply_cuped('{EXPERIMENT_ID}');",
    )

    guardrails = SnowflakeOperator(
        task_id="guardrails_autopause",
        snowflake_conn_id="snowflake",
        sql=f"CALL merchant_growth.exp.sp_guardrail_autopause('{EXPERIMENT_ID}','late_rate',0.02,3);",
    )

    # =====================================================
    # 5. BUSINESS METRICS CALCULATION
    # =====================================================
    # PRE-AGG driver events to one row per order to avoid 1:N duplication.
    calculate_business_metrics = SnowflakeOperator(
        task_id="calculate_business_metrics",
        snowflake_conn_id="snowflake",
        sql="""
-- Ensure this table exists once:
-- CREATE TABLE IF NOT EXISTS merchant_growth.analytics.daily_business_metrics (
--   metric_date DATE, total_orders NUMBER, total_revenue NUMBER, total_cm NUMBER,
--   avg_order_value FLOAT, unique_customers NUMBER, active_merchants NUMBER,
--   avg_delivery_time FLOAT, customer_satisfaction_rate FLOAT
-- );

WITH delivered AS (
  SELECT
    order_id,
    DATEDIFF('minute',
      MIN(IFF(event_type='pickup',   event_timestamp, NULL)),
      MAX(IFF(event_type='delivery', event_timestamp, NULL))
    ) AS delivery_time_minutes
  FROM merchant_growth.core.driver_events
  GROUP BY 1
),
ratings AS (
  SELECT
    order_id,
    AVG(IFF(is_positive=TRUE, 1, 0)) AS pos_share
  FROM merchant_growth.core.ratings
  GROUP BY 1
),
yesterday_orders AS (
  SELECT *
  FROM merchant_growth.core.orders
  WHERE order_ts >= DATEADD(day, -1, CURRENT_DATE())
    AND order_ts < CURRENT_DATE()
)
INSERT INTO merchant_growth.analytics.daily_business_metrics (
  metric_date, total_orders, total_revenue, total_cm, avg_order_value,
  unique_customers, active_merchants, avg_delivery_time, customer_satisfaction_rate
)
SELECT
  DATEADD(day, -1, CURRENT_DATE()) AS metric_date,
  COUNT(DISTINCT o.order_id) AS total_orders,
  SUM(IFF(o.canceled=FALSE, o.total, 0)) AS total_revenue,
  SUM(IFF(o.canceled=FALSE, o.cm_value, 0)) AS total_cm,
  AVG(IFF(o.canceled=FALSE, o.total, NULL)) AS avg_order_value,
  -- Note: user_id field exists in our aligned schema
  COUNT(DISTINCT o.user_id) AS unique_customers,
  COUNT(DISTINCT o.merchant_id) AS active_merchants,
  AVG(d.delivery_time_minutes) AS avg_delivery_time,
  ROUND(AVG(COALESCE(r.pos_share, 0)) * 100, 2) AS customer_satisfaction_rate
FROM yesterday_orders o
LEFT JOIN delivered d ON d.order_id = o.order_id
LEFT JOIN ratings   r ON r.order_id = o.order_id;
""",
    )

    # =====================================================
    # 6. DATA FRESHNESS UPDATE
    # =====================================================
    # Updated to only include tables that exist in our schema
    update_data_freshness = SnowflakeOperator(
        task_id="update_data_freshness",
        snowflake_conn_id="snowflake",
        sql="""
-- CREATE TABLE IF NOT EXISTS merchant_growth.dq.data_freshness (
--   table_name STRING PRIMARY KEY, last_update_timestamp TIMESTAMP_NTZ
-- );
MERGE INTO merchant_growth.dq.data_freshness t
USING (
  SELECT 'merchant_growth.core.orders'    AS table_name UNION ALL
  SELECT 'merchant_growth.core.merchants' AS table_name UNION ALL
  SELECT 'merchant_growth.core.menu_items' AS table_name UNION ALL
  SELECT 'merchant_growth.core.order_items' AS table_name UNION ALL
  SELECT 'merchant_growth.core.driver_events' AS table_name UNION ALL
  SELECT 'merchant_growth.core.ratings' AS table_name UNION ALL
  SELECT 'merchant_growth.core.refunds' AS table_name UNION ALL
  SELECT 'merchant_growth.core.menu_assets' AS table_name UNION ALL
  SELECT 'merchant_growth.core.business_hours' AS table_name UNION ALL
  SELECT 'merchant_growth.core.delivery_zones' AS table_name UNION ALL
  SELECT 'merchant_growth.core.promotions' AS table_name UNION ALL
  SELECT 'merchant_growth.core.pricing_events' AS table_name UNION ALL
  SELECT 'merchant_growth.core.merchant_action_log' AS table_name
) s
ON t.table_name = s.table_name
WHEN MATCHED THEN UPDATE SET last_update_timestamp = CURRENT_TIMESTAMP()
WHEN NOT MATCHED THEN INSERT (table_name, last_update_timestamp)
VALUES (s.table_name, CURRENT_TIMESTAMP());
""",
    )

    # Dependencies
    refresh_views >> run_data_quality_checks >> snapshot_kpis >> apply_cuped >> guardrails
    refresh_views >> calculate_business_metrics
    refresh_views >> update_data_freshness
