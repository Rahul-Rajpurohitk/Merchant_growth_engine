-- =====================================================
-- EXTERNAL STAGE CONFIGURATIONS
-- =====================================================
-- This script creates external stages that point to specific S3 locations
-- where data files are stored for ingestion via Snowpipe
-- CONSOLIDATED VERSION: Includes all tables in single file

-- =====================================================
-- ORDER DATA STAGES
-- =====================================================

-- External stage for orders data
CREATE OR REPLACE STAGE merchant_growth.raw.stage_orders
  URL='s3://grubhub-merchant-datalake-prod/raw/orders/' 
  STORAGE_INTEGRATION=s3_int 
  FILE_FORMAT=merchant_growth.raw.ff_parquet 
  DIRECTORY=(ENABLE=TRUE);

-- External stage for order items data
CREATE OR REPLACE STAGE merchant_growth.raw.stage_order_items
  URL='s3://grubhub-merchant-datalake-prod/raw/order_items/' 
  STORAGE_INTEGRATION=s3_int 
  FILE_FORMAT=merchant_growth.raw.ff_parquet 
  DIRECTORY=(ENABLE=TRUE);

-- External stage for driver events data
CREATE OR REPLACE STAGE merchant_growth.raw.stage_driver_events
  URL='s3://grubhub-merchant-datalake-prod/raw/driver_events/' 
  STORAGE_INTEGRATION=s3_int 
  FILE_FORMAT=merchant_growth.raw.ff_parquet 
  DIRECTORY=(ENABLE=TRUE);

-- External stage for ratings data
CREATE OR REPLACE STAGE merchant_growth.raw.stage_ratings
  URL='s3://grubhub-merchant-datalake-prod/raw/ratings/' 
  STORAGE_INTEGRATION=s3_int 
  FILE_FORMAT=merchant_growth.raw.ff_parquet 
  DIRECTORY=(ENABLE=TRUE);

-- External stage for refunds data
CREATE OR REPLACE STAGE merchant_growth.raw.stage_refunds
  URL='s3://grubhub-merchant-datalake-prod/raw/refunds/' 
  STORAGE_INTEGRATION=s3_int 
  FILE_FORMAT=merchant_growth.raw.ff_parquet 
  DIRECTORY=(ENABLE=TRUE);

-- =====================================================
-- REFERENCE DATA STAGES
-- =====================================================

-- External stage for merchants data
CREATE OR REPLACE STAGE merchant_growth.raw.stage_merchants
  URL='s3://grubhub-merchant-datalake-prod/raw/merchants/' 
  STORAGE_INTEGRATION=s3_int 
  FILE_FORMAT=merchant_growth.raw.ff_parquet 
  DIRECTORY=(ENABLE=TRUE);

-- External stage for menu items data
CREATE OR REPLACE STAGE merchant_growth.raw.stage_menu_items
  URL='s3://grubhub-merchant-datalake-prod/raw/menu_items/' 
  STORAGE_INTEGRATION=s3_int 
  FILE_FORMAT=merchant_growth.raw.ff_parquet 
  DIRECTORY=(ENABLE=TRUE);

-- External stage for menu assets data
CREATE OR REPLACE STAGE merchant_growth.raw.stage_menu_assets
  URL='s3://grubhub-merchant-datalake-prod/raw/menu_assets/' 
  STORAGE_INTEGRATION=s3_int 
  FILE_FORMAT=merchant_growth.raw.ff_parquet 
  DIRECTORY=(ENABLE=TRUE);

-- External stage for business hours data
CREATE OR REPLACE STAGE merchant_growth.raw.stage_business_hours
  URL='s3://grubhub-merchant-datalake-prod/raw/business_hours/' 
  STORAGE_INTEGRATION=s3_int 
  FILE_FORMAT=merchant_growth.raw.ff_parquet 
  DIRECTORY=(ENABLE=TRUE);

-- External stage for delivery zones data
CREATE OR REPLACE STAGE merchant_growth.raw.stage_delivery_zones
  URL='s3://grubhub-merchant-datalake-prod/raw/delivery_zones/' 
  STORAGE_INTEGRATION=s3_int 
  FILE_FORMAT=merchant_growth.raw.ff_parquet 
  DIRECTORY=(ENABLE=TRUE);

-- =====================================================
-- OPERATIONAL DATA STAGES
-- =====================================================

-- External stage for promotions data
CREATE OR REPLACE STAGE merchant_growth.raw.stage_promotions
  URL='s3://grubhub-merchant-datalake-prod/raw/promotions/' 
  STORAGE_INTEGRATION=s3_int 
  FILE_FORMAT=merchant_growth.raw.ff_parquet 
  DIRECTORY=(ENABLE=TRUE);

-- External stage for pricing events data
CREATE OR REPLACE STAGE merchant_growth.raw.stage_pricing_events
  URL='s3://grubhub-merchant-datalake-prod/raw/pricing_events/' 
  STORAGE_INTEGRATION=s3_int 
  FILE_FORMAT=merchant_growth.raw.ff_parquet 
  DIRECTORY=(ENABLE=TRUE);

-- External stage for merchant action log data
CREATE OR REPLACE STAGE merchant_growth.raw.stage_merchant_action_log
  URL='s3://grubhub-merchant-datalake-prod/raw/merchant_action_log/' 
  STORAGE_INTEGRATION=s3_int 
  FILE_FORMAT=merchant_growth.raw.ff_parquet 
  DIRECTORY=(ENABLE=TRUE);

-- External stage for users data
CREATE OR REPLACE STAGE merchant_growth.raw.stage_users
  URL='s3://grubhub-merchant-datalake-prod/raw/users/' 
  STORAGE_INTEGRATION=s3_int 
  FILE_FORMAT=merchant_growth.raw.ff_parquet 
  DIRECTORY=(ENABLE=TRUE);
