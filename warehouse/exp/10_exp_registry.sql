-- =====================================================
-- EXPERIMENT REGISTRY AND TABLES
-- =====================================================
-- Comprehensive experiment management tables
-- CONSOLIDATED VERSION: Includes all experiment tables in single file

-- =====================================================
-- CORE EXPERIMENT TABLES
-- =====================================================

-- Main experiments registry
CREATE OR REPLACE TABLE merchant_growth.exp.experiments (
  experiment_id STRING PRIMARY KEY,
  name STRING,
  unit STRING,                -- item|merchant|geo
  primary_kpi STRING,
  start_ts TIMESTAMP_NTZ,
  end_ts TIMESTAMP_NTZ,
  status STRING,              -- planned|running|paused|completed
  seed NUMBER,
  notes STRING,
  pre_reg_json VARIANT
);

-- Experiment assignments
CREATE OR REPLACE TABLE merchant_growth.exp.assignments (
  experiment_id STRING,
  entity_id STRING,
  arm STRING,                 -- control|treatment
  stratum STRING,
  assigned_ts TIMESTAMP_NTZ,
  PRIMARY KEY (experiment_id, entity_id)
);

-- Assignment candidates (filled by a SELECT per experiment to keep SQL simple)
CREATE OR REPLACE TABLE merchant_growth.exp.assignment_candidates (
  experiment_id STRING,
  entity_id STRING,
  stratum STRING
);

-- Experiment exposures
CREATE OR REPLACE TABLE merchant_growth.exp.exposures (
  exposure_id STRING,
  experiment_id STRING,
  user_id STRING,
  entity_id STRING,
  arm STRING,
  ts TIMESTAMP_NTZ
);

-- Daily KPI store for experiment analysis
CREATE OR REPLACE TABLE merchant_growth.exp.daily_kpi_store (
  experiment_id STRING,
  entity_id STRING,
  dt DATE,
  arm STRING,
  kpi_primary FLOAT,
  pre_covariate FLOAT,
  kpi_secondary VARIANT,
  PRIMARY KEY (experiment_id, entity_id, dt)
);

-- =====================================================
-- EXPERIMENT SUPPORT TABLES
-- =====================================================

-- Guardrail events for experiment monitoring
CREATE OR REPLACE TABLE merchant_growth.exp.guardrail_events (
  event_id STRING PRIMARY KEY,
  experiment_id STRING,
  guardrail_name STRING,
  metric_value FLOAT,
  threshold_value FLOAT,
  event_type STRING,          -- warning|violation|pause
  event_ts TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
  resolved_ts TIMESTAMP_NTZ,
  resolution_notes STRING
);

-- Feature flags for experiment rollout
CREATE OR REPLACE TABLE merchant_growth.exp.feature_flags (
  flag_id STRING PRIMARY KEY,
  flag_name STRING,
  experiment_id STRING,
  is_enabled BOOLEAN DEFAULT FALSE,
  rollout_percentage FLOAT DEFAULT 0.0,
  target_audience STRING,     -- JSON criteria
  created_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
  updated_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

-- Hours adoption pilot table for DiD analysis
CREATE OR REPLACE TABLE merchant_growth.exp.hours_adoption (
  merchant_id STRING,
  start_week DATE,
  treated INT
);

-- Add sample data for testing
INSERT INTO merchant_growth.exp.hours_adoption (merchant_id, start_week, treated)
VALUES
  ('M001', '2025-01-06', 1),  -- Monday start
  ('M002', '2025-01-13', 1),  -- Next Monday start
  ('M003', '2025-01-20', 1),  -- Following Monday start
  ('M004', '2025-01-27', 0),  -- Control group
  ('M005', '2025-02-03', 0);  -- Control group
-- End of experiment registry setup
