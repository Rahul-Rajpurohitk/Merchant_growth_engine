-- =====================================================
-- DATA QUALITY REGISTRY AND OPERATIONAL MONITORING
-- =====================================================
-- This script creates a centralized registry for tracking all data pipelines
-- and operational views for monitoring pipeline health and performance

-- Central registry table for all data ingestion pipelines
-- Tracks metadata about each dataset including S3 locations, table names, and pipeline status
-- Enables centralized management and monitoring of all data pipelines
CREATE OR REPLACE TABLE merchant_growth.dq.ingest_registry (
  dataset_name STRING PRIMARY KEY,        -- Unique name for the dataset (e.g., 'orders', 'order_items')
  s3_prefix STRING,                       -- S3 bucket path where source files are stored
  stage_name STRING,                      -- Snowflake stage name for the dataset
  stg_table STRING,                       -- Staging table name where data is initially loaded
  core_table STRING,                      -- Core table name where final processed data is stored
  pipe_name STRING,                       -- Snowpipe name for automated ingestion
  file_format STRING,                     -- File format used for data parsing
  notification_channel STRING,            -- SQS queue ARN for pipeline notifications (optional)
  is_active BOOLEAN,                      -- Whether the pipeline is currently active
  created_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP  -- Timestamp when pipeline was registered
);

-- Insert configuration for orders dataset
-- Defines the complete pipeline configuration for orders data ingestion
INSERT INTO merchant_growth.dq.ingest_registry VALUES
('orders',
 's3://grubhub-merchant-datalake-prod/raw/orders/',
 'merchant_growth.core.stage_orders',
 'merchant_growth.stg.orders',
 'merchant_growth.core.orders',
 'merchant_growth.core.pipe_orders',
 'merchant_growth.core.ff_parquet',
 NULL,  -- No notification channel configured
 TRUE,  -- Pipeline is active
 DEFAULT);

-- Insert configuration for order items dataset
-- Defines the complete pipeline configuration for order items data ingestion
INSERT INTO merchant_growth.dq.ingest_registry VALUES
('order_items',
 's3://grubhub-merchant-datalake-prod/raw/order_items/',
 'merchant_growth.core.stage_order_items',
 'merchant_growth.stg.order_items',
 'merchant_growth.core.order_items',
 'merchant_growth.core.pipe_order_items',
 'merchant_growth.core.ff_parquet',
 NULL,  -- No notification channel configured
 TRUE,  -- Pipeline is active
 DEFAULT);

-- Insert configuration for merchants dataset
-- Defines the complete pipeline configuration for merchants data ingestion
INSERT INTO merchant_growth.dq.ingest_registry VALUES
('merchants',
 's3://grubhub-merchant-datalake-prod/raw/merchants/',
 'merchant_growth.core.stage_merchants',
 'merchant_growth.stg.merchants',
 'merchant_growth.core.merchants',
 'merchant_growth.core.pipe_merchants',
 'merchant_growth.core.ff_parquet',
 NULL,  -- No notification channel configured
 TRUE,  -- Pipeline is active
 DEFAULT);

-- Insert configuration for users dataset
-- Defines the complete pipeline configuration for users data ingestion
INSERT INTO merchant_growth.dq.ingest_registry VALUES
('users',
 's3://grubhub-merchant-datalake-prod/raw/users/',
 'merchant_growth.core.stage_users',
 'merchant_growth.stg.users',
 'merchant_growth.core.users',
 'merchant_growth.core.pipe_users',
 'merchant_growth.core.ff_parquet',
 NULL,  -- No notification channel configured
 TRUE,  -- Pipeline is active
 DEFAULT);

-- Insert configuration for menu items dataset
-- Defines the complete pipeline configuration for menu items data ingestion
INSERT INTO merchant_growth.dq.ingest_registry VALUES
('menu_items',
 's3://grubhub-merchant-datalake-prod/raw/menu_items/',
 'merchant_growth.core.stage_menu_items',
 'merchant_growth.stg.menu_items',
 'merchant_growth.core.menu_items',
 'merchant_growth.core.pipe_menu_items',
 'merchant_growth.core.ff_parquet',
 NULL,  -- No notification channel configured
 TRUE,  -- Pipeline is active
 DEFAULT);

-- Insert configuration for menu assets dataset
-- Defines the complete pipeline configuration for menu assets data ingestion
INSERT INTO merchant_growth.dq.ingest_registry VALUES
('menu_assets',
 's3://grubhub-merchant-datalake-prod/raw/menu_assets/',
 'merchant_growth.core.stage_menu_assets',
 'merchant_growth.stg.menu_assets',
 'merchant_growth.core.menu_assets',
 'merchant_growth.core.pipe_menu_assets',
 'merchant_growth.core.ff_parquet',
 NULL,  -- No notification channel configured
 TRUE,  -- Pipeline is active
 DEFAULT);

-- Insert configuration for business hours dataset
-- Defines the complete pipeline configuration for business hours data ingestion
INSERT INTO merchant_growth.dq.ingest_registry VALUES
('business_hours',
 's3://grubhub-merchant-datalake-prod/raw/business_hours/',
 'merchant_growth.core.stage_business_hours',
 'merchant_growth.stg.business_hours',
 'merchant_growth.core.business_hours',
 'merchant_growth.core.pipe_business_hours',
 'merchant_growth.core.ff_parquet',
 NULL,  -- No notification channel configured
 TRUE,  -- Pipeline is active
 DEFAULT);

-- Insert configuration for delivery zones dataset
-- Defines the complete pipeline configuration for delivery zones data ingestion
INSERT INTO merchant_growth.dq.ingest_registry VALUES
('delivery_zones',
 's3://grubhub-merchant-datalake-prod/raw/delivery_zones/',
 'merchant_growth.core.stage_delivery_zones',
 'merchant_growth.stg.delivery_zones',
 'merchant_growth.core.delivery_zones',
 'merchant_growth.core.pipe_delivery_zones',
 'merchant_growth.core.ff_parquet',
 NULL,  -- No notification channel configured
 TRUE,  -- Pipeline is active
 DEFAULT);

-- Insert configuration for driver events dataset
-- Defines the complete pipeline configuration for driver events data ingestion
INSERT INTO merchant_growth.dq.ingest_registry VALUES
('driver_events',
 's3://grubhub-merchant-datalake-prod/raw/driver_events/',
 'merchant_growth.core.stage_driver_events',
 'merchant_growth.stg.driver_events',
 'merchant_growth.core.driver_events',
 'merchant_growth.core.pipe_driver_events',
 'merchant_growth.core.ff_parquet',
 NULL,  -- No notification channel configured
 TRUE,  -- Pipeline is active
 DEFAULT);

-- Insert configuration for promotions dataset
-- Defines the complete pipeline configuration for promotions data ingestion
INSERT INTO merchant_growth.dq.ingest_registry VALUES
('promotions',
 's3://grubhub-merchant-datalake-prod/raw/promotions/',
 'merchant_growth.core.stage_promotions',
 'merchant_growth.stg.promotions',
 'merchant_growth.core.promotions',
 'merchant_growth.core.pipe_promotions',
 'merchant_growth.core.ff_parquet',
 NULL,  -- No notification channel configured
 TRUE,  -- Pipeline is active
 DEFAULT);

-- Insert configuration for ratings dataset
-- Defines the complete pipeline configuration for ratings data ingestion
INSERT INTO merchant_growth.dq.ingest_registry VALUES
('ratings',
 's3://grubhub-merchant-datalake-prod/raw/ratings/',
 'merchant_growth.core.stage_ratings',
 'merchant_growth.stg.ratings',
 'merchant_growth.core.ratings',
 'merchant_growth.core.pipe_ratings',
 'merchant_growth.core.ff_parquet',
 NULL,  -- No notification channel configured
 TRUE,  -- Pipeline is active
 DEFAULT);

-- Insert configuration for merchant action log dataset
-- Defines the complete pipeline configuration for merchant action log data ingestion
INSERT INTO merchant_growth.dq.ingest_registry VALUES
('merchant_action_log',
 's3://grubhub-merchant-datalake-prod/raw/merchant_action_log/',
 'merchant_growth.core.stage_merchant_action_log',
 'merchant_growth.stg.merchant_action_log',
 'merchant_growth.core.merchant_action_log',
 'merchant_growth.core.pipe_merchant_action_log',
 'merchant_growth.core.ff_parquet',
 NULL,  -- No notification channel configured
 TRUE,  -- Pipeline is active
 DEFAULT);

-- Operational view for monitoring pipeline status
-- Provides real-time status of all Snowpipes for operational monitoring
-- SYSTEM$PIPE_STATUS returns detailed information about pipe health and performance
CREATE OR REPLACE VIEW merchant_growth.dq.v_pipe_status AS
SELECT 
  dataset_name,                           -- Dataset identifier
  pipe_name,                              -- Snowpipe name
  SYSTEM$PIPE_STATUS(pipe_name) AS status -- Detailed pipe status information
FROM merchant_growth.dq.ingest_registry;
