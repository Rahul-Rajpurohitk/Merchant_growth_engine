-- Setup scripts for analysis layer
-- Run these once to create required tables/schemas

-- 1. Create output schema for analysis results
CREATE SCHEMA IF NOT EXISTS merchant_growth.analytics_out;

-- 2. Create readouts table for A/B test results
CREATE TABLE IF NOT EXISTS merchant_growth.exp.readouts (
  experiment_id STRING,
  readout_ts TIMESTAMP_NTZ,
  p_control FLOAT,
  p_treat FLOAT,
  lift_abs FLOAT,
  lift_rel FLOAT,
  z FLOAT,
  p FLOAT,
  ci_low FLOAT,
  ci_high FLOAT
);

-- 3. Create action recommendations table for uplift modeling
CREATE TABLE IF NOT EXISTS merchant_growth.analytics_out.action_recommendations (
  merchant_id STRING,
  uplift FLOAT,
  rank NUMBER,
  generated_at TIMESTAMP_NTZ
);

-- 4. Create hours adoption table for DiD analysis (populate with your pilot data)
CREATE TABLE IF NOT EXISTS merchant_growth.exp.hours_adoption (
  merchant_id STRING,
  start_week DATE,
  treated INT
);

-- Example data for hours_adoption (replace with your actual pilot data):
-- INSERT INTO merchant_growth.exp.hours_adoption VALUES
--   ('merchant_001', '2025-01-01', 1),
--   ('merchant_002', '2025-01-08', 1),
--   ('merchant_003', '2025-01-15', 0);

-- 5. Create indexes for performance
CREATE INDEX IF NOT EXISTS idx_readouts_experiment 
ON merchant_growth.exp.readouts(experiment_id, readout_ts);

CREATE INDEX IF NOT EXISTS idx_action_recs_rank 
ON merchant_growth.analytics_out.action_recommendations(rank, generated_at);

CREATE INDEX IF NOT EXISTS idx_hours_adoption_merchant 
ON merchant_growth.exp.hours_adoption(merchant_id, start_week);
