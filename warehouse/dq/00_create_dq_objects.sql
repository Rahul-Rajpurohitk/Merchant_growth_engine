-- =====================================================
-- DATA QUALITY OBJECTS FOR AIRFLOW DAG INTEGRATION
-- =====================================================
-- Creates the data quality schema and tables referenced by the Airflow DAG
-- These objects enable automated data quality monitoring and freshness tracking

CREATE SCHEMA IF NOT EXISTS merchant_growth.dq;

-- Data freshness monitoring table
CREATE OR REPLACE TABLE merchant_growth.dq.data_freshness (
  table_name STRING PRIMARY KEY,
  last_update_timestamp TIMESTAMP_NTZ
);

-- Seed for known tables (optional convenience)
INSERT INTO merchant_growth.dq.data_freshness (table_name, last_update_timestamp)
SELECT column1, CURRENT_TIMESTAMP() FROM VALUES
  ('merchant_growth.core.orders'),
  ('merchant_growth.core.merchants'),
  ('merchant_growth.core.menu_items'),
  ('merchant_growth.core.order_items'),
  ('merchant_growth.core.driver_events'),
  ('merchant_growth.core.ratings'),
  ('merchant_growth.core.refunds'),
  ('merchant_growth.core.menu_assets'),
  ('merchant_growth.core.business_hours'),
  ('merchant_growth.core.delivery_zones'),
  ('merchant_growth.core.promotions'),
  ('merchant_growth.core.pricing_events'),
  ('merchant_growth.core.merchant_action_log')
ON CONFLICT DO NOTHING;

-- Data quality violations log
CREATE OR REPLACE TABLE merchant_growth.dq.violations (
  check_name STRING,
  severity STRING,           -- INFO/WARN/ERROR
  table_name STRING,
  details STRING,
  detected_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);
