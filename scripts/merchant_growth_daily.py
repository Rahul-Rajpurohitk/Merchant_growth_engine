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
    "merchant_growth_analytics",
    start_date=datetime(2025, 8, 1),
    schedule_interval="*/30 * * * *",  # Run every 30 minutes for real-time merchant analytics
    catchup=False,
    default_args=DEFAULT_ARGS,
    tags=["growth", "merchant-analytics"],
    template_searchpath=TEMPLATE_SEARCHPATH,
) as dag:

    # =====================================================
    # 1. REFRESH ALL MERCHANT ANALYTICS VIEWS
    # =====================================================
    # Refresh all 8 merchant-specific analytics views every 30 minutes
    refresh_merchant_views = SnowflakeOperator(
        task_id="refresh_merchant_views",
        snowflake_conn_id="snowflake",
        sql=[
            "views/merchants/v_merchant_dashboard_overview.sql",
            "views/merchants/v_merchant_customer_insights.sql",
            "views/merchants/v_merchant_menu_optimization.sql",
            "views/merchants/v_merchant_operational_excellence.sql",
            "views/merchants/v_merchant_competitive_intelligence.sql",
            "views/merchants/v_merchant_data_quality_insights.sql",
            "views/merchants/v_merchant_experiment_insights.sql",
            "views/merchants/v_merchant_financial_analytics.sql",
        ],
    )

    # =====================================================
    # 2. DATA QUALITY MONITORING
    # =====================================================
    run_data_quality_checks = SnowflakeOperator(
        task_id="run_data_quality_checks",
        snowflake_conn_id="snowflake",
        sql="CALL merchant_growth.dq.run_data_quality_checks();",
    )

    # =====================================================
    # 3. MERCHANT ANALYTICS METRICS CALCULATION
    # =====================================================
    calculate_merchant_analytics = SnowflakeOperator(
        task_id="calculate_merchant_analytics",
        snowflake_conn_id="snowflake",
        sql="""
-- Populate merchant analytics tables for BI consumption
INSERT INTO merchant_growth.analytics_out.mg_merchant_performance (
    merchant_id, merchant_name, total_orders, total_revenue, avg_rating, 
    conversion_rate, last_updated
)
SELECT 
    merchant_id, merchant_name, total_orders, total_revenue, avg_rating, 
    conversion_rate, CURRENT_TIMESTAMP()
FROM merchant_growth.analytics.v_merchant_dashboard_overview
WHERE NOT EXISTS (
    SELECT 1 FROM merchant_growth.analytics_out.mg_merchant_performance mp 
    WHERE mp.merchant_id = v_merchant_dashboard_overview.merchant_id
);

-- Populate daypart analytics
INSERT INTO merchant_growth.analytics_out.mg_daypart (
    merchant_id, hour_of_day, day_of_week, total_orders, avg_order_value, 
    peak_hour, last_updated
)
SELECT 
    merchant_id, hour_of_day, day_of_week, total_orders, avg_order_value, 
    peak_hour, CURRENT_TIMESTAMP()
FROM merchant_growth.analytics.v_daypart_heatmap
WHERE NOT EXISTS (
    SELECT 1 FROM merchant_growth.analytics_out.mg_daypart d 
    WHERE d.merchant_id = v_daypart_heatmap.merchant_id 
    AND d.hour_of_day = v_daypart_heatmap.hour_of_day 
    AND d.day_of_week = v_daypart_heatmap.day_of_week
);

-- Populate geo zones analytics
INSERT INTO merchant_growth.analytics_out.mg_geo_zones (
    zone_id, zone_name, total_orders, avg_delivery_time, delivery_fee, last_updated
)
SELECT 
    zone_id, zone_name, total_orders, avg_actual_delivery_time, 
    base_delivery_fee, CURRENT_TIMESTAMP()
FROM merchant_growth.analytics.v_zone_metrics
WHERE NOT EXISTS (
    SELECT 1 FROM merchant_growth.analytics_out.mg_geo_zones g 
    WHERE g.zone_id = v_zone_metrics.zone_id
);
""",
    )

    # =====================================================
    # 4. MERCHANT EXPERIMENT INSIGHTS UPDATE
    # =====================================================
    update_merchant_experiments = SnowflakeOperator(
        task_id="update_merchant_experiments",
        snowflake_conn_id="snowflake",
        sql=f"""
-- Update merchant experiment insights
INSERT INTO merchant_growth.exp.daily_kpi_store
  (experiment_id, entity_id, dt, arm, kpi_primary, pre_covariate, kpi_secondary)
SELECT
  '{EXPERIMENT_ID}'                                AS experiment_id,
  TO_VARCHAR(m.merchant_id)                        AS entity_id,
  CURRENT_DATE()                                   AS dt,
  a.arm                                            AS arm,
  m.business_health_score                          AS kpi_primary,
  m.avg_order_value_all_time                      AS pre_covariate,
  OBJECT_CONSTRUCT(
    'total_revenue', m.total_revenue_all_time,
    'customer_count', m.total_unique_customers,
    'satisfaction_rate', m.satisfaction_rate_pct
  ) AS kpi_secondary
FROM merchant_growth.analytics.v_merchant_dashboard_overview m
JOIN merchant_growth.exp.assignments a
  ON a.experiment_id = '{EXPERIMENT_ID}'
 AND a.entity_id     = TO_VARCHAR(m.merchant_id)
WHERE NOT EXISTS (
  SELECT 1 FROM merchant_growth.exp.daily_kpi_store dks
  WHERE dks.experiment_id = '{EXPERIMENT_ID}'
    AND dks.entity_id = TO_VARCHAR(m.merchant_id)
    AND dks.dt = CURRENT_DATE()
);
""",
    )

    # =====================================================
    # 5. MERCHANT FINANCIAL ANALYTICS UPDATE
    # =====================================================
    update_financial_analytics = SnowflakeOperator(
        task_id="update_financial_analytics",
        snowflake_conn_id="snowflake",
        sql="""
-- Update merchant financial analytics in analytics_out tables
MERGE INTO merchant_growth.analytics_out.mg_promo_roi t
USING (
  SELECT 
    merchant_id,
    promotion_id,
    promotion_name,
    promotion_type,
    total_orders,
    total_revenue,
    promotion_cost,
    incremental_revenue,
    roi_percentage,
    CURRENT_TIMESTAMP() as last_updated
  FROM merchant_growth.analytics.v_merchant_financial_analytics
) s
ON t.merchant_id = s.merchant_id AND t.promotion_id = s.promotion_id
WHEN MATCHED THEN UPDATE SET
  total_orders = s.total_orders,
  total_revenue = s.total_revenue,
  promotion_cost = s.promotion_cost,
  incremental_revenue = s.incremental_revenue,
  roi_percentage = s.roi_percentage,
  last_updated = s.last_updated
WHEN NOT MATCHED THEN INSERT (
  merchant_id, promotion_id, promotion_name, promotion_type,
  total_orders, total_revenue, promotion_cost, incremental_revenue, roi_percentage, last_updated
) VALUES (
  s.merchant_id, s.promotion_id, s.promotion_name, s.promotion_type,
  s.total_orders, s.total_revenue, s.promotion_cost, s.incremental_revenue, s.roi_percentage, s.last_updated
);
""",
    )

    # =====================================================
    # 6. DATA FRESHNESS UPDATE
    # =====================================================
    update_data_freshness = SnowflakeOperator(
        task_id="update_data_freshness",
        snowflake_conn_id="snowflake",
        sql="""
-- Update data freshness for merchant analytics
MERGE INTO merchant_growth.dq.data_freshness t
USING (
  SELECT 'merchant_growth.analytics.v_merchant_dashboard_overview' AS table_name UNION ALL
  SELECT 'merchant_growth.analytics.v_merchant_customer_insights' AS table_name UNION ALL
  SELECT 'merchant_growth.analytics.v_merchant_menu_optimization' AS table_name UNION ALL
  SELECT 'merchant_growth.analytics.v_merchant_operational_excellence' AS table_name UNION ALL
  SELECT 'merchant_growth.analytics.v_merchant_competitive_intelligence' AS table_name UNION ALL
  SELECT 'merchant_growth.analytics.v_merchant_data_quality_insights' AS table_name UNION ALL
  SELECT 'merchant_growth.analytics.v_merchant_experiment_insights' AS table_name UNION ALL
  SELECT 'merchant_growth.analytics.v_merchant_financial_analytics' AS table_name
) s
ON t.table_name = s.table_name
WHEN MATCHED THEN UPDATE SET last_update_timestamp = CURRENT_TIMESTAMP()
WHEN NOT MATCHED THEN INSERT (table_name, last_update_timestamp)
VALUES (s.table_name, CURRENT_TIMESTAMP());
""",
    )

    # =====================================================
    # 7. MERCHANT PERFORMANCE ALERTS
    # =====================================================
    check_merchant_alerts = SnowflakeOperator(
        task_id="check_merchant_alerts",
        snowflake_conn_id="snowflake",
        sql="""
-- Check for merchant performance alerts
INSERT INTO merchant_growth.dq.violations (
  table_name, column_name, violation_type, violation_description, 
  affected_rows, severity, created_at
)
SELECT
  'merchant_growth.analytics.v_merchant_dashboard_overview' as table_name,
  'business_health_score' as column_name,
  'LOW_PERFORMANCE' as violation_type,
  'Merchant ' || merchant_id || ' has low business health score: ' || business_health_score as violation_description,
  1 as affected_rows,
  'HIGH' as severity,
  CURRENT_TIMESTAMP() as created_at
FROM merchant_growth.analytics.v_merchant_dashboard_overview
WHERE business_health_score < 50
  AND NOT EXISTS (
    SELECT 1 FROM merchant_growth.dq.violations v
    WHERE v.table_name = 'merchant_growth.analytics.v_merchant_dashboard_overview'
      AND v.column_name = 'business_health_score'
      AND v.violation_description LIKE '%' || merchant_id || '%'
      AND v.created_at >= DATEADD(hour, -1, CURRENT_TIMESTAMP())
  );
""",
    )

    # Dependencies - Sequential flow for merchant analytics
    refresh_merchant_views >> run_data_quality_checks >> calculate_merchant_analytics
    calculate_merchant_analytics >> update_merchant_experiments
    calculate_merchant_analytics >> update_financial_analytics
    refresh_merchant_views >> update_data_freshness
    refresh_merchant_views >> check_merchant_alerts
