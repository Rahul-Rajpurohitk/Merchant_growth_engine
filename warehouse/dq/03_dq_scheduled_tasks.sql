-- =====================================================
-- DATA QUALITY SCHEDULED TASKS
-- =====================================================
-- Automated data quality monitoring and alerting

-- =====================================================
-- 1. DAILY DATA QUALITY CHECKS
-- =====================================================

-- Daily comprehensive DQ check (runs every 6 hours)
CREATE OR REPLACE TASK merchant_growth.dq.task_daily_data_quality_checks
  WAREHOUSE = ANALYTICS_WH
  SCHEDULE = 'USING CRON 0 */6 * * * UTC'
  AS
  CALL merchant_growth.dq.run_data_quality_checks();

-- =====================================================
-- 2. DATA FRESHNESS MONITORING
-- =====================================================

-- Data freshness check (runs every hour)
CREATE OR REPLACE TASK merchant_growth.dq.task_data_freshness_monitoring
  WAREHOUSE = ANALYTICS_WH
  SCHEDULE = 'USING CRON 0 * * * * UTC'
  AS
  UPDATE merchant_growth.dq.data_freshness 
  SET 
    current_freshness_hours = DATEDIFF('hour', last_update_timestamp, CURRENT_TIMESTAMP()),
    freshness_status = CASE 
      WHEN DATEDIFF('hour', last_update_timestamp, CURRENT_TIMESTAMP()) <= expected_update_frequency_hours THEN 'FRESH'
      WHEN DATEDIFF('hour', last_update_timestamp, CURRENT_TIMESTAMP()) <= expected_update_frequency_hours * 2 THEN 'STALE'
      ELSE 'VERY_STALE'
    END,
    last_checked_at = CURRENT_TIMESTAMP()
  WHERE table_name IN (
    'merchant_growth.core.orders',
    'merchant_growth.core.merchants', 
    'merchant_growth.core.users',
    'merchant_growth.core.menu_items'
  );

-- =====================================================
-- 3. ALERT GENERATION
-- =====================================================

-- Generate alerts for DQ violations (runs every 2 hours)
CREATE OR REPLACE TASK merchant_growth.dq.task_generate_dq_alerts
  WAREHOUSE = ANALYTICS_WH
  SCHEDULE = 'USING CRON 0 */2 * * * UTC'
  AS
  INSERT INTO merchant_growth.dq.data_quality_violations (
    violation_id,
    table_name,
    column_name,
    violation_type,
    violation_details,
    record_count,
    severity,
    detected_at
  )
  SELECT 
    'VIOLATION_' || REPLACE(CURRENT_TIMESTAMP()::STRING, ' ', '_') || '_' || ROW_NUMBER() OVER (ORDER BY detected_at),
    table_name,
    column_name,
    metric_type,
    description,
    1,
    severity,
    detected_at
  FROM merchant_growth.dq.data_quality_metrics
  WHERE status IN ('FAIL', 'WARN')
    AND detected_at >= DATEADD('hour', -2, CURRENT_TIMESTAMP())
    AND NOT EXISTS (
      SELECT 1 FROM merchant_growth.dq.data_quality_violations v
      WHERE v.table_name = merchant_growth.dq.data_quality_metrics.table_name
        AND v.column_name = merchant_growth.dq.data_quality_metrics.column_name
        AND v.violation_type = merchant_growth.dq.data_quality_metrics.metric_type
        AND v.detected_at >= DATEADD('hour', -24, CURRENT_TIMESTAMP())
    );

-- =====================================================
-- 4. DQ METRICS CLEANUP
-- =====================================================

-- Cleanup old DQ metrics (runs daily at 2 AM UTC)
CREATE OR REPLACE TASK merchant_growth.dq.task_cleanup_old_metrics
  WAREHOUSE = ANALYTICS_WH
  SCHEDULE = 'USING CRON 0 2 * * * UTC'
  AS
  DELETE FROM merchant_growth.dq.data_quality_metrics 
  WHERE detected_at < DATEADD('day', -90, CURRENT_TIMESTAMP());

-- Cleanup old violations (runs weekly on Sunday at 3 AM UTC)
CREATE OR REPLACE TASK merchant_growth.dq.task_cleanup_old_violations
  WAREHOUSE = ANALYTICS_WH
  SCHEDULE = 'USING CRON 0 3 * * 0 UTC'
  AS
  DELETE FROM merchant_growth.dq.data_quality_violations 
  WHERE detected_at < DATEADD('day', -180, CURRENT_TIMESTAMP())
    AND resolved_at IS NOT NULL;

-- =====================================================
-- 5. DQ REPORTING
-- =====================================================

-- Generate daily DQ summary report
CREATE OR REPLACE TASK merchant_growth.dq.task_generate_dq_report
  WAREHOUSE = ANALYTICS_WH
  SCHEDULE = 'USING CRON 0 8 * * * UTC'
  AS
  INSERT INTO merchant_growth.dq.daily_dq_summary (
    report_date,
    total_checks,
    passed_checks,
    warning_checks,
    failed_checks,
    overall_pass_rate,
    critical_issues,
    high_priority_issues,
    medium_priority_issues,
    generated_at
  )
  SELECT
    DATE(CURRENT_DATE()) AS report_date,
    COUNT(*) AS total_checks,
    COUNT(CASE WHEN status = 'PASS' THEN 1 END) AS passed_checks,
    COUNT(CASE WHEN status = 'WARN' THEN 1 END) AS warning_checks,
    COUNT(CASE WHEN status = 'FAIL' THEN 1 END) AS failed_checks,
    ROUND(COUNT(CASE WHEN status = 'PASS' THEN 1 END) / NULLIF(COUNT(*), 0) * 100, 2) AS overall_pass_rate,
    COUNT(CASE WHEN status = 'FAIL' AND severity = 'CRITICAL' THEN 1 END) AS critical_issues,
    COUNT(CASE WHEN status = 'FAIL' AND severity = 'HIGH' THEN 1 END) AS high_priority_issues,
    COUNT(CASE WHEN status IN ('FAIL', 'WARN') AND severity = 'MEDIUM' THEN 1 END) AS medium_priority_issues,
    CURRENT_TIMESTAMP() AS generated_at
  FROM merchant_growth.dq.data_quality_metrics
  WHERE detected_at >= DATEADD('day', -1, CURRENT_DATE());

-- =====================================================
-- 6. TASK DEPENDENCIES
-- =====================================================

-- Set up task dependencies
ALTER TASK merchant_growth.dq.task_data_freshness_monitoring ADD AFTER merchant_growth.dq.task_daily_data_quality_checks;
ALTER TASK merchant_growth.dq.task_generate_dq_alerts ADD AFTER merchant_growth.dq.task_data_freshness_monitoring;
ALTER TASK merchant_growth.dq.task_generate_dq_report ADD AFTER merchant_growth.dq.task_generate_dq_alerts;

-- =====================================================
-- 7. ENABLE ALL TASKS
-- =====================================================

-- Enable all DQ tasks
ALTER TASK merchant_growth.dq.task_daily_data_quality_checks RESUME;
ALTER TASK merchant_growth.dq.task_data_freshness_monitoring RESUME;
ALTER TASK merchant_growth.dq.task_generate_dq_alerts RESUME;
ALTER TASK merchant_growth.dq.task_cleanup_old_metrics RESUME;
ALTER TASK merchant_growth.dq.task_cleanup_old_violations RESUME;
ALTER TASK merchant_growth.dq.task_generate_dq_report RESUME;

-- =====================================================
-- 8. DQ SUMMARY TABLE
-- =====================================================

-- Create daily DQ summary table
CREATE OR REPLACE TABLE merchant_growth.dq.daily_dq_summary (
  report_date DATE PRIMARY KEY,
  total_checks INT,
  passed_checks INT,
  warning_checks INT,
  failed_checks INT,
  overall_pass_rate FLOAT,
  critical_issues INT,
  high_priority_issues INT,
  medium_priority_issues INT,
  generated_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP
);
