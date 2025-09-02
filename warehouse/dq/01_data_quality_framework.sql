-- =====================================================
-- COMPREHENSIVE DATA QUALITY FRAMEWORK
-- =====================================================
-- Automated data quality monitoring, validation, and alerting
-- Covers completeness, accuracy, consistency, timeliness, and validity

-- =====================================================
-- 1. DATA QUALITY METRICS STORAGE
-- =====================================================

-- Main DQ metrics table
CREATE OR REPLACE TABLE merchant_growth.dq.data_quality_metrics (
  metric_id STRING PRIMARY KEY,
  table_name STRING,
  column_name STRING,
  metric_type STRING, -- completeness, accuracy, consistency, timeliness, validity
  metric_name STRING,
  metric_value FLOAT,
  threshold_value FLOAT,
  status STRING, -- PASS, WARN, FAIL
  severity STRING, -- LOW, MEDIUM, HIGH, CRITICAL
  description STRING,
  detected_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP,
  last_updated_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP
);

-- DQ violations log
CREATE OR REPLACE TABLE merchant_growth.dq.data_quality_violations (
  violation_id STRING PRIMARY KEY,
  table_name STRING,
  column_name STRING,
  violation_type STRING,
  violation_details STRING,
  record_count INT,
  sample_records VARIANT, -- JSON array of sample problematic records
  severity STRING,
  detected_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP,
  resolved_at TIMESTAMP_NTZ,
  resolution_notes STRING
);

-- DQ alerts configuration
CREATE OR REPLACE TABLE merchant_growth.dq.alert_config (
  alert_id STRING PRIMARY KEY,
  table_name STRING,
  metric_type STRING,
  threshold_value FLOAT,
  alert_severity STRING,
  notification_channels STRING, -- JSON array: ['email', 'slack', 'snowflake']
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP
);

-- Data freshness monitoring
CREATE OR REPLACE TABLE merchant_growth.dq.data_freshness (
  table_name STRING PRIMARY KEY,
  expected_update_frequency_hours INT,
  last_update_timestamp TIMESTAMP_NTZ,
  current_freshness_hours INT,
  freshness_status STRING, -- FRESH, STALE, VERY_STALE
  alert_sent BOOLEAN DEFAULT FALSE,
  last_checked_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP
);

-- =====================================================
-- 2. DATA QUALITY CHECK FUNCTIONS
-- =====================================================

-- Function to check completeness (null/missing values)
CREATE OR REPLACE FUNCTION merchant_growth.dq.check_completeness(
  table_name STRING,
  column_name STRING,
  threshold_pct FLOAT DEFAULT 95.0
) RETURNS TABLE (
  metric_id STRING,
  metric_value FLOAT,
  status STRING,
  description STRING
) AS
$$
  SELECT 
    'COMPLETENESS_' || table_name || '_' || column_name AS metric_id,
    (COUNT(*) - COUNT(column_name)) / COUNT(*) * 100 AS metric_value,
    CASE 
      WHEN (COUNT(*) - COUNT(column_name)) / COUNT(*) * 100 <= (100 - threshold_pct) THEN 'PASS'
      WHEN (COUNT(*) - COUNT(column_name)) / COUNT(*) * 100 <= (100 - threshold_pct + 5) THEN 'WARN'
      ELSE 'FAIL'
    END AS status,
    'Completeness check for ' || table_name || '.' || column_name AS description
  FROM IDENTIFIER(table_name)
$$;

-- Function to check data accuracy (value ranges, formats)
CREATE OR REPLACE FUNCTION merchant_growth.dq.check_accuracy(
  table_name STRING,
  column_name STRING,
  check_type STRING,
  check_params VARIANT
) RETURNS TABLE (
  metric_id STRING,
  metric_value FLOAT,
  status STRING,
  description STRING
) AS $$
BEGIN
  RETURN TABLE (
    SELECT 
      'ACCURACY_' || table_name || '_' || column_name || '_' || check_type AS metric_id,
      CASE check_type
        WHEN 'email_format' THEN 
          (COUNT(*) - COUNT(CASE WHEN REGEXP_LIKE(column_name, '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$') THEN 1 END)) / COUNT(*) * 100
        WHEN 'phone_format' THEN 
          (COUNT(*) - COUNT(CASE WHEN REGEXP_LIKE(column_name, '^\\+?[1-9]\\d{1,14}$') THEN 1 END)) / COUNT(*) * 100
        WHEN 'positive_values' THEN 
          COUNT(CASE WHEN column_name <= 0 THEN 1 END) / COUNT(*) * 100
        WHEN 'date_range' THEN 
          COUNT(CASE WHEN column_name < check_params:min_date OR column_name > check_params:max_date THEN 1 END) / COUNT(*) * 100
        ELSE 0
      END AS metric_value,
      CASE 
        WHEN metric_value <= 5 THEN 'PASS'
        WHEN metric_value <= 10 THEN 'WARN'
        ELSE 'FAIL'
      END AS status,
      'Accuracy check (' || check_type || ') for ' || table_name || '.' || column_name AS description
    FROM IDENTIFIER(table_name)
  );
END;
$$;

-- Function to check data consistency (referential integrity)
CREATE OR REPLACE FUNCTION merchant_growth.dq.check_consistency(
  parent_table STRING,
  child_table STRING,
  parent_key STRING,
  child_key STRING
) RETURNS TABLE (
  metric_id STRING,
  metric_value FLOAT,
  status STRING,
  description STRING
) AS $$
BEGIN
  RETURN TABLE (
    SELECT 
      'CONSISTENCY_' || child_table || '_' || child_key AS metric_id,
      COUNT(*) / (SELECT COUNT(*) FROM IDENTIFIER(child_table)) * 100 AS metric_value,
      CASE 
        WHEN COUNT(*) / (SELECT COUNT(*) FROM IDENTIFIER(child_table)) * 100 <= 5 THEN 'PASS'
        WHEN COUNT(*) / (SELECT COUNT(*) FROM IDENTIFIER(child_table)) * 100 <= 10 THEN 'WARN'
        ELSE 'FAIL'
      END AS status,
      'Referential integrity check: ' || child_table || '.' || child_key || ' -> ' || parent_table || '.' || parent_key AS description
    FROM IDENTIFIER(child_table) c
    LEFT JOIN IDENTIFIER(parent_table) p ON c.child_key = p.parent_key
    WHERE p.parent_key IS NULL
  );
END;
$$;

-- =====================================================
-- 3. AUTOMATED DQ MONITORING PROCEDURES
-- =====================================================

-- Main DQ monitoring procedure
CREATE OR REPLACE PROCEDURE merchant_growth.dq.run_data_quality_checks()
RETURNS STRING
LANGUAGE SQL
AS $$
DECLARE
  check_result STRING;
  alert_count INT DEFAULT 0;
BEGIN
  -- Clear old metrics (keep last 30 days)
  DELETE FROM merchant_growth.dq.data_quality_metrics 
  WHERE detected_at < DATEADD('day', -30, CURRENT_TIMESTAMP());
  
  -- 1. Completeness checks
  INSERT INTO merchant_growth.dq.data_quality_metrics
  SELECT 
    metric_id,
    SPLIT_PART(metric_id, '_', 2) AS table_name,
    SPLIT_PART(metric_id, '_', 3) AS column_name,
    'completeness' AS metric_type,
    'null_check' AS metric_name,
    metric_value,
    CASE 
      WHEN SPLIT_PART(metric_id, '_', 2) IN ('orders', 'merchants') THEN 95.0
      ELSE 90.0
    END AS threshold_value,
    status,
    CASE 
      WHEN status = 'FAIL' THEN 'HIGH'
      WHEN status = 'WARN' THEN 'MEDIUM'
      ELSE 'LOW'
    END AS severity,
    description,
    CURRENT_TIMESTAMP(),
    CURRENT_TIMESTAMP()
  FROM TABLE(merchant_growth.dq.check_completeness('merchant_growth.core.orders', 'order_id', 95.0))
  UNION ALL
  SELECT 
    metric_id,
    SPLIT_PART(metric_id, '_', 2) AS table_name,
    SPLIT_PART(metric_id, '_', 3) AS column_name,
    'completeness' AS metric_type,
    'null_check' AS metric_name,
    metric_value,
    95.0 AS threshold_value,
    status,
    CASE 
      WHEN status = 'FAIL' THEN 'HIGH'
      WHEN status = 'WARN' THEN 'MEDIUM'
      ELSE 'LOW'
    END AS severity,
    description,
    CURRENT_TIMESTAMP(),
    CURRENT_TIMESTAMP()
  FROM TABLE(merchant_growth.dq.check_completeness('merchant_growth.core.merchants', 'merchant_id', 95.0));
  
  -- 2. Accuracy checks
  INSERT INTO merchant_growth.dq.data_quality_metrics
  SELECT 
    metric_id,
    SPLIT_PART(metric_id, '_', 2) AS table_name,
    SPLIT_PART(metric_id, '_', 3) AS column_name,
    'accuracy' AS metric_type,
    SPLIT_PART(metric_id, '_', 4) AS metric_name,
    metric_value,
    5.0 AS threshold_value,
    status,
    CASE 
      WHEN status = 'FAIL' THEN 'HIGH'
      WHEN status = 'WARN' THEN 'MEDIUM'
      ELSE 'LOW'
    END AS severity,
    description,
    CURRENT_TIMESTAMP(),
    CURRENT_TIMESTAMP()
  FROM TABLE(merchant_growth.dq.check_accuracy('merchant_growth.core.users', 'email', 'email_format', NULL));
  
  -- 3. Consistency checks
  INSERT INTO merchant_growth.dq.data_quality_metrics
  SELECT 
    metric_id,
    SPLIT_PART(metric_id, '_', 2) AS table_name,
    SPLIT_PART(metric_id, '_', 3) AS column_name,
    'consistency' AS metric_type,
    'referential_integrity' AS metric_name,
    metric_value,
    5.0 AS threshold_value,
    status,
    CASE 
      WHEN status = 'FAIL' THEN 'CRITICAL'
      WHEN status = 'WARN' THEN 'HIGH'
      ELSE 'LOW'
    END AS severity,
    description,
    CURRENT_TIMESTAMP(),
    CURRENT_TIMESTAMP()
  FROM TABLE(merchant_growth.dq.check_consistency('merchant_growth.core.orders', 'merchant_growth.core.order_items', 'order_id', 'order_id'));
  
  -- 4. Data freshness checks
  UPDATE merchant_growth.dq.data_freshness 
  SET 
    current_freshness_hours = DATEDIFF('hour', last_update_timestamp, CURRENT_TIMESTAMP()),
    freshness_status = CASE 
      WHEN DATEDIFF('hour', last_update_timestamp, CURRENT_TIMESTAMP()) <= expected_update_frequency_hours THEN 'FRESH'
      WHEN DATEDIFF('hour', last_update_timestamp, CURRENT_TIMESTAMP()) <= expected_update_frequency_hours * 2 THEN 'STALE'
      ELSE 'VERY_STALE'
    END,
    last_checked_at = CURRENT_TIMESTAMP()
  WHERE table_name IN ('merchant_growth.core.orders', 'merchant_growth.core.merchants');
  
  -- 5. Count alerts
  SELECT COUNT(*) INTO :alert_count
  FROM merchant_growth.dq.data_quality_metrics 
  WHERE status IN ('FAIL', 'WARN') 
    AND detected_at >= DATEADD('hour', -1, CURRENT_TIMESTAMP());
  
  check_result := 'Data quality checks completed. ' || alert_count || ' alerts generated.';
  
  RETURN check_result;
END;
$$;

-- =====================================================
-- 4. DQ MONITORING VIEWS
-- =====================================================

-- Overall DQ health dashboard
CREATE OR REPLACE VIEW merchant_growth.dq.v_data_quality_dashboard AS
SELECT
  table_name,
  metric_type,
  COUNT(*) AS total_checks,
  COUNT(CASE WHEN status = 'PASS' THEN 1 END) AS passed_checks,
  COUNT(CASE WHEN status = 'WARN' THEN 1 END) AS warning_checks,
  COUNT(CASE WHEN status = 'FAIL' THEN 1 END) AS failed_checks,
  ROUND(passed_checks / NULLIF(total_checks, 0) * 100, 2) AS pass_rate_pct,
  MAX(detected_at) AS last_check_time,
  CASE 
    WHEN failed_checks > 0 THEN 'CRITICAL'
    WHEN warning_checks > 0 THEN 'WARNING'
    ELSE 'HEALTHY'
  END AS overall_status
FROM merchant_growth.dq.data_quality_metrics
WHERE detected_at >= DATEADD('day', -7, CURRENT_TIMESTAMP())
GROUP BY 1,2
ORDER BY 1,2;

-- Recent violations
CREATE OR REPLACE VIEW merchant_growth.dq.v_recent_violations AS
SELECT
  violation_id,
  table_name,
  column_name,
  violation_type,
  violation_details,
  record_count,
  severity,
  detected_at,
  CASE 
    WHEN resolved_at IS NOT NULL THEN 'RESOLVED'
    WHEN detected_at < DATEADD('day', -1, CURRENT_TIMESTAMP()) THEN 'OVERDUE'
    ELSE 'OPEN'
  END AS resolution_status
FROM merchant_growth.dq.data_quality_violations
WHERE detected_at >= DATEADD('day', -30, CURRENT_TIMESTAMP())
ORDER BY detected_at DESC;

-- Data freshness status
CREATE OR REPLACE VIEW merchant_growth.dq.v_data_freshness_status AS
SELECT
  table_name,
  expected_update_frequency_hours,
  last_update_timestamp,
  current_freshness_hours,
  freshness_status,
  CASE 
    WHEN freshness_status = 'FRESH' THEN 'GREEN'
    WHEN freshness_status = 'STALE' THEN 'YELLOW'
    ELSE 'RED'
  END AS status_color,
  last_checked_at
FROM merchant_growth.dq.data_freshness
ORDER BY current_freshness_hours DESC;

-- =====================================================
-- 5. INITIAL DATA SETUP
-- =====================================================

-- Insert initial alert configurations
INSERT INTO merchant_growth.dq.alert_config (alert_id, table_name, metric_type, threshold_value, alert_severity, notification_channels)
VALUES
  ('ALERT_ORDERS_COMPLETENESS', 'merchant_growth.core.orders', 'completeness', 95.0, 'HIGH', '["email", "slack"]'),
  ('ALERT_MERCHANTS_COMPLETENESS', 'merchant_growth.core.merchants', 'completeness', 95.0, 'HIGH', '["email", "slack"]'),
  ('ALERT_REFERENTIAL_INTEGRITY', 'merchant_growth.core.order_items', 'consistency', 5.0, 'CRITICAL', '["email", "slack", "snowflake"]'),
  ('ALERT_DATA_FRESHNESS', 'merchant_growth.core.orders', 'timeliness', 24.0, 'HIGH', '["email"]');

-- Insert initial data freshness records
INSERT INTO merchant_growth.dq.data_freshness (table_name, expected_update_frequency_hours, last_update_timestamp)
VALUES
  ('merchant_growth.core.orders', 1, CURRENT_TIMESTAMP()),
  ('merchant_growth.core.merchants', 24, CURRENT_TIMESTAMP()),
  ('merchant_growth.core.users', 24, CURRENT_TIMESTAMP()),
  ('merchant_growth.core.menu_items', 24, CURRENT_TIMESTAMP());
