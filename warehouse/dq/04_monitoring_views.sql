-- =====================================================
-- ENHANCED MONITORING VIEWS FOR PIPES, STREAMS, AND TASKS
-- =====================================================
-- These views provide comprehensive operational monitoring for the data pipeline
-- They use Snowflake's account usage views for detailed historical data

-- =====================================================
-- 1. ENHANCED PIPE MONITORING (Historical Data)
-- =====================================================
-- Replaces the basic v_pipe_status with detailed historical information
-- Shows file-level processing details, row counts, and error tracking
CREATE OR REPLACE VIEW merchant_growth.dq.v_pipe_status AS
SELECT
  p.name AS pipe_name,
  h.START_TIME,
  h.END_TIME,
  h.FILE_NAME,
  h.ROWS_PARSED,
  h.ROWS_LOADED,
  h.ERROR_COUNT,
  h.BYTES_LOADED,
  h.LAST_LOAD_TIME,
  h.STATE,
  -- Calculate processing duration
  TIMEDIFF('second', h.START_TIME, h.END_TIME) AS processing_duration_seconds,
  -- Calculate success rate
  CASE 
    WHEN h.ROWS_PARSED > 0 THEN (h.ROWS_LOADED::FLOAT / h.ROWS_PARSED::FLOAT) * 100
    ELSE 0 
  END AS success_rate_percent,
  -- Flag for issues
  CASE 
    WHEN h.ERROR_COUNT > 0 THEN 'ERRORS'
    WHEN h.ROWS_PARSED > 0 AND h.ROWS_LOADED = 0 THEN 'NO_ROWS_LOADED'
    WHEN h.STATE != 'COMPLETED' THEN 'INCOMPLETE'
    ELSE 'SUCCESS'
  END AS status_flag
FROM SNOWFLAKE.ACCOUNT_USAGE.PIPE_USAGE_HISTORY h
JOIN SNOWFLAKE.ACCOUNT_USAGE.PIPES p
  ON p.PIPE_ID = h.PIPE_ID
WHERE p.PIPE_NAME LIKE 'merchant_growth%'  -- Filter to our pipes only
QUALIFY ROW_NUMBER() OVER (PARTITION BY p.name ORDER BY h.START_TIME DESC) = 1;

-- =====================================================
-- 2. STREAM MONITORING (Lag Detection)
-- =====================================================
-- Monitors stream staleness and change tracking status
-- Critical for identifying data pipeline lag issues
CREATE OR REPLACE VIEW merchant_growth.dq.v_stream_lag AS
SELECT
  s.TABLE_CATALOG,
  s.TABLE_SCHEMA, 
  s.TABLE_NAME, 
  s.NAME AS STREAM_NAME,
  s.STALE AS IS_STALE,
  s.STREAM_TYPE,
  s.CHANGE_TRACKING,
  s.CREATED,
  s.LAST_REFRESH,
  -- Calculate staleness duration
  CASE 
    WHEN s.STALE = TRUE THEN TIMEDIFF('hour', s.LAST_REFRESH, CURRENT_TIMESTAMP())
    ELSE 0 
  END AS staleness_hours,
  -- Flag for critical issues
  CASE 
    WHEN s.STALE = TRUE AND TIMEDIFF('hour', s.LAST_REFRESH, CURRENT_TIMESTAMP()) > 24 THEN 'CRITICAL_LAG'
    WHEN s.STALE = TRUE AND TIMEDIFF('hour', s.LAST_REFRESH, CURRENT_TIMESTAMP()) > 6 THEN 'HIGH_LAG'
    WHEN s.STALE = TRUE THEN 'MODERATE_LAG'
    ELSE 'CURRENT'
  END AS lag_severity
FROM INFORMATION_SCHEMA.STREAMS s
WHERE s.TABLE_SCHEMA LIKE 'merchant_growth%'  -- Filter to our streams only
ORDER BY staleness_hours DESC;

-- =====================================================
-- 3. TASK MONITORING (Execution Status)
-- =====================================================
-- Monitors task execution status, retries, and performance
-- Essential for identifying workflow issues
CREATE OR REPLACE VIEW merchant_growth.dq.v_task_lag AS
SELECT
  t.name AS task_name,
  t.schema_name,
  t.warehouse_name,
  h.SCHEDULED_TIME,
  h.COMPLETED_TIME,
  h.STATE,
  h.QUERY_TEXT,
  h.QUERY_ID,
  h.RETRIES,
  h.ERROR_CODE,
  h.ERROR_MESSAGE,
  -- Calculate execution duration
  TIMEDIFF('second', h.SCHEDULED_TIME, h.COMPLETED_TIME) AS execution_duration_seconds,
  -- Calculate lag from scheduled time
  TIMEDIFF('minute', h.SCHEDULED_TIME, CURRENT_TIMESTAMP()) AS lag_minutes,
  -- Flag for issues
  CASE 
    WHEN h.STATE = 'FAILED' THEN 'FAILED'
    WHEN h.STATE = 'SKIPPED' THEN 'SKIPPED'
    WHEN h.STATE = 'RUNNING' AND TIMEDIFF('minute', h.SCHEDULED_TIME, CURRENT_TIMESTAMP()) > 30 THEN 'STUCK'
    WHEN h.STATE = 'SUCCEEDED' AND h.RETRIES > 0 THEN 'RETRIED'
    WHEN h.STATE = 'SUCCEEDED' THEN 'SUCCESS'
    ELSE 'UNKNOWN'
  END AS status_flag
FROM SNOWFLAKE.ACCOUNT_USAGE.TASK_HISTORY h
JOIN SNOWFLAKE.ACCOUNT_USAGE.TASKS t
  ON t.TASK_ID = h.TASK_ID
WHERE t.schema_name LIKE 'merchant_growth%'  -- Filter to our tasks only
QUALIFY ROW_NUMBER() OVER (PARTITION BY t.name ORDER BY h.SCHEDULED_TIME DESC) = 1;

-- =====================================================
-- 4. COMPREHENSIVE PIPELINE HEALTH DASHBOARD
-- =====================================================
-- Combines all monitoring views into a single dashboard view
-- Provides overall pipeline health status
CREATE OR REPLACE VIEW merchant_growth.dq.v_pipeline_health AS
WITH pipe_summary AS (
  SELECT 
    COUNT(*) AS total_pipes,
    COUNT(CASE WHEN status_flag = 'SUCCESS' THEN 1 END) AS successful_pipes,
    COUNT(CASE WHEN status_flag IN ('ERRORS', 'NO_ROWS_LOADED', 'INCOMPLETE') THEN 1 END) AS failed_pipes,
    AVG(success_rate_percent) AS avg_success_rate
  FROM merchant_growth.dq.v_pipe_status
),
stream_summary AS (
  SELECT 
    COUNT(*) AS total_streams,
    COUNT(CASE WHEN IS_STALE = FALSE THEN 1 END) AS current_streams,
    COUNT(CASE WHEN lag_severity = 'CRITICAL_LAG' THEN 1 END) AS critical_lag_streams,
    MAX(staleness_hours) AS max_staleness_hours
  FROM merchant_growth.dq.v_stream_lag
),
task_summary AS (
  SELECT 
    COUNT(*) AS total_tasks,
    COUNT(CASE WHEN status_flag = 'SUCCESS' THEN 1 END) AS successful_tasks,
    COUNT(CASE WHEN status_flag IN ('FAILED', 'STUCK') THEN 1 END) AS failed_tasks,
    AVG(execution_duration_seconds) AS avg_execution_duration
  FROM merchant_growth.dq.v_task_lag
)
SELECT 
  'PIPELINE_HEALTH' AS metric_type,
  CURRENT_TIMESTAMP() AS snapshot_time,
  -- Pipe metrics
  p.total_pipes,
  p.successful_pipes,
  p.failed_pipes,
  p.avg_success_rate,
  -- Stream metrics
  s.total_streams,
  s.current_streams,
  s.critical_lag_streams,
  s.max_staleness_hours,
  -- Task metrics
  t.total_tasks,
  t.successful_tasks,
  t.failed_tasks,
  t.avg_execution_duration,
  -- Overall health score (0-100)
  CASE 
    WHEN p.total_pipes = 0 AND s.total_streams = 0 AND t.total_tasks = 0 THEN 0
    ELSE (
      (p.successful_pipes::FLOAT / NULLIF(p.total_pipes, 0) * 40) +
      (s.current_streams::FLOAT / NULLIF(s.total_streams, 0) * 30) +
      (t.successful_tasks::FLOAT / NULLIF(t.total_tasks, 0) * 30)
    )
  END AS overall_health_score,
  -- Health status
  CASE 
    WHEN (
      (p.successful_pipes::FLOAT / NULLIF(p.total_pipes, 0) * 40) +
      (s.current_streams::FLOAT / NULLIF(s.total_streams, 0) * 30) +
      (t.successful_tasks::FLOAT / NULLIF(t.total_tasks, 0) * 30)
    ) >= 95 THEN 'EXCELLENT'
    WHEN (
      (p.successful_pipes::FLOAT / NULLIF(p.total_pipes, 0) * 40) +
      (s.current_streams::FLOAT / NULLIF(s.total_streams, 0) * 30) +
      (t.successful_tasks::FLOAT / NULLIF(t.total_tasks, 0) * 30)
    ) >= 80 THEN 'GOOD'
    WHEN (
      (p.successful_pipes::FLOAT / NULLIF(p.total_pipes, 0) * 40) +
      (s.current_streams::FLOAT / NULLIF(s.total_streams, 0) * 30) +
      (t.successful_tasks::FLOAT / NULLIF(t.total_tasks, 0) * 30)
    ) >= 60 THEN 'FAIR'
    ELSE 'POOR'
  END AS health_status
FROM pipe_summary p
CROSS JOIN stream_summary s
CROSS JOIN task_summary t;

-- =====================================================
-- 5. ALERTING VIEW (Critical Issues)
-- =====================================================
-- Identifies critical issues that require immediate attention
-- Can be used for automated alerting
CREATE OR REPLACE VIEW merchant_growth.dq.v_critical_alerts AS
SELECT 
  'PIPE_FAILURE' AS alert_type,
  pipe_name AS component_name,
  'Pipe has errors or failed to load data' AS alert_message,
  status_flag AS issue_type,
  CURRENT_TIMESTAMP() AS alert_time
FROM merchant_growth.dq.v_pipe_status
WHERE status_flag IN ('ERRORS', 'NO_ROWS_LOADED', 'INCOMPLETE')

UNION ALL

SELECT 
  'STREAM_LAG' AS alert_type,
  STREAM_NAME AS component_name,
  'Stream is stale and lagging behind' AS alert_message,
  lag_severity AS issue_type,
  CURRENT_TIMESTAMP() AS alert_time
FROM merchant_growth.dq.v_stream_lag
WHERE lag_severity IN ('CRITICAL_LAG', 'HIGH_LAG')

UNION ALL

SELECT 
  'TASK_FAILURE' AS alert_type,
  task_name AS component_name,
  'Task failed or is stuck' AS alert_message,
  status_flag AS issue_type,
  CURRENT_TIMESTAMP() AS alert_time
FROM merchant_growth.dq.v_task_lag
WHERE status_flag IN ('FAILED', 'STUCK');
