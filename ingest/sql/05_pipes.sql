-- =====================================================
-- SNOWPIPE CONFIGURATIONS FOR AUTOMATED DATA INGESTION
-- =====================================================
-- This script creates Snowpipes that automatically ingest data from S3 into raw tables
-- when new files are detected in the specified S3 locations
-- CONSOLIDATED VERSION: Includes all tables in single file

-- =====================================================
-- ORDER DATA PIPES
-- =====================================================

-- Snowpipe for orders data ingestion
CREATE OR REPLACE PIPE merchant_growth.raw.pipe_orders AUTO_INGEST=TRUE AS
COPY INTO merchant_growth.raw.orders
FROM @merchant_growth.raw.stage_orders
FILE_FORMAT = (FORMAT_NAME = merchant_growth.raw.ff_parquet)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE;

-- Snowpipe for order items data ingestion
CREATE OR REPLACE PIPE merchant_growth.raw.pipe_order_items AUTO_INGEST=TRUE AS
COPY INTO merchant_growth.raw.order_items
FROM @merchant_growth.raw.stage_order_items
FILE_FORMAT = (FORMAT_NAME = merchant_growth.raw.ff_parquet)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE;

-- Snowpipe for driver events data ingestion
CREATE OR REPLACE PIPE merchant_growth.raw.pipe_driver_events AUTO_INGEST=TRUE AS
COPY INTO merchant_growth.raw.driver_events
FROM @merchant_growth.raw.stage_driver_events
FILE_FORMAT = (FORMAT_NAME = merchant_growth.raw.ff_parquet)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE;

-- Snowpipe for ratings data ingestion
CREATE OR REPLACE PIPE merchant_growth.raw.pipe_ratings AUTO_INGEST=TRUE AS
COPY INTO merchant_growth.raw.ratings
FROM @merchant_growth.raw.stage_ratings
FILE_FORMAT = (FORMAT_NAME = merchant_growth.raw.ff_parquet)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE;

-- Snowpipe for refunds data ingestion
CREATE OR REPLACE PIPE merchant_growth.raw.pipe_refunds AUTO_INGEST=TRUE AS
COPY INTO merchant_growth.raw.refunds
FROM @merchant_growth.raw.stage_refunds
FILE_FORMAT = (FORMAT_NAME = merchant_growth.raw.ff_parquet)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE;

-- =====================================================
-- REFERENCE DATA PIPES
-- =====================================================

-- Snowpipe for merchants data ingestion
CREATE OR REPLACE PIPE merchant_growth.raw.pipe_merchants AUTO_INGEST=TRUE AS
COPY INTO merchant_growth.raw.merchants
FROM @merchant_growth.raw.stage_merchants
FILE_FORMAT = (FORMAT_NAME = merchant_growth.raw.ff_parquet)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE;

-- Snowpipe for menu items data ingestion
CREATE OR REPLACE PIPE merchant_growth.raw.pipe_menu_items AUTO_INGEST=TRUE AS
COPY INTO merchant_growth.raw.menu_items
FROM @merchant_growth.raw.stage_menu_items
FILE_FORMAT = (FORMAT_NAME = merchant_growth.raw.ff_parquet)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE;

-- Snowpipe for menu assets data ingestion
CREATE OR REPLACE PIPE merchant_growth.raw.pipe_menu_assets AUTO_INGEST=TRUE AS
COPY INTO merchant_growth.raw.menu_assets
FROM @merchant_growth.raw.stage_menu_assets
FILE_FORMAT = (FORMAT_NAME = merchant_growth.raw.ff_parquet)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE;

-- Snowpipe for business hours data ingestion
CREATE OR REPLACE PIPE merchant_growth.raw.pipe_business_hours AUTO_INGEST=TRUE AS
COPY INTO merchant_growth.raw.business_hours
FROM @merchant_growth.raw.stage_business_hours
FILE_FORMAT = (FORMAT_NAME = merchant_growth.raw.ff_parquet)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE;

-- Snowpipe for delivery zones data ingestion
CREATE OR REPLACE PIPE merchant_growth.raw.pipe_delivery_zones AUTO_INGEST=TRUE AS
COPY INTO merchant_growth.raw.delivery_zones
FROM @merchant_growth.raw.stage_delivery_zones
FILE_FORMAT = (FORMAT_NAME = merchant_growth.raw.ff_parquet)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE;

-- =====================================================
-- OPERATIONAL DATA PIPES
-- =====================================================

-- Snowpipe for promotions data ingestion
CREATE OR REPLACE PIPE merchant_growth.raw.pipe_promotions AUTO_INGEST=TRUE AS
COPY INTO merchant_growth.raw.promotions
FROM @merchant_growth.raw.stage_promotions
FILE_FORMAT = (FORMAT_NAME = merchant_growth.raw.ff_parquet)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE;

-- Snowpipe for pricing events data ingestion
CREATE OR REPLACE PIPE merchant_growth.raw.pipe_pricing_events AUTO_INGEST=TRUE AS
COPY INTO merchant_growth.raw.pricing_events
FROM @merchant_growth.raw.stage_pricing_events
FILE_FORMAT = (FORMAT_NAME = merchant_growth.raw.ff_parquet)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE;

-- Snowpipe for merchant action log data ingestion
CREATE OR REPLACE PIPE merchant_growth.raw.pipe_merchant_action_log AUTO_INGEST=TRUE AS
COPY INTO merchant_growth.raw.merchant_action_log
FROM @merchant_growth.raw.stage_merchant_action_log
FILE_FORMAT = (FORMAT_NAME = merchant_growth.raw.ff_parquet)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE;

-- =====================================================
-- USER DATA PIPES
-- =====================================================

-- Snowpipe for users data ingestion
CREATE OR REPLACE PIPE merchant_growth.raw.pipe_users AUTO_INGEST=TRUE AS
COPY INTO merchant_growth.raw.users
FROM @merchant_growth.raw.stage_users
FILE_FORMAT = (FORMAT_NAME = merchant_growth.raw.ff_parquet)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE;
