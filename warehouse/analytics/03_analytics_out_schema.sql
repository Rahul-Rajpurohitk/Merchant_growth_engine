-- Create analytics_out schema for Tableau extracts and external BI tools
CREATE SCHEMA IF NOT EXISTS merchant_growth.analytics_out;

-- Create a table for action recommendations (from uplift modeling)
CREATE TABLE IF NOT EXISTS merchant_growth.analytics_out.action_recommendations (
  merchant_id STRING,
  uplift FLOAT,
  rank NUMBER,
  generated_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP
);

-- Create a table for discount depth recommendations
CREATE TABLE IF NOT EXISTS merchant_growth.analytics_out.discount_recommendations (
  merchant_id STRING,
  cohort STRING,
  daypart STRING,
  recommended_discount_pct FLOAT,
  projected_iroas FLOAT,
  confidence_interval_low FLOAT,
  confidence_interval_high FLOAT,
  generated_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP
);

-- Create a table for menu optimization recommendations
CREATE TABLE IF NOT EXISTS merchant_growth.analytics_out.menu_recommendations (
  merchant_id STRING,
  recommended_items ARRAY,
  expected_cm_increase FLOAT,
  expected_order_increase FLOAT,
  category_coverage OBJECT,
  generated_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP
);

-- Create a table for next-best action recommendations
CREATE TABLE IF NOT EXISTS merchant_growth.analytics_out.nba_recommendations (
  merchant_id STRING,
  action_1 STRING,
  action_1_uplift FLOAT,
  action_1_reason STRING,
  action_2 STRING,
  action_2_uplift FLOAT,
  action_2_reason STRING,
  action_3 STRING,
  action_3_uplift FLOAT,
  action_3_reason STRING,
  generated_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP
);

-- Create a table for reliability alerts
CREATE TABLE IF NOT EXISTS merchant_growth.analytics_out.reliability_alerts (
  merchant_id STRING,
  alert_type STRING,
  alert_severity STRING,
  alert_message STRING,
  hygiene_score FLOAT,
  expected_lift FLOAT,
  generated_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP
);
