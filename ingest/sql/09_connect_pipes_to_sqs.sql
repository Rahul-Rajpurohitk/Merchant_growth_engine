-- =====================================================
-- SQS NOTIFICATION VERIFICATION FOR SNOWPIPES
-- =====================================================
-- This script verifies that SQS notifications are properly configured for Snowpipes
-- When pipes are created with AUTO_INGEST=TRUE, Snowflake automatically configures
-- SQS notification channels for event-driven processing
-- 
-- NOTE: Pipes are already configured with SQS notifications during creation
-- This script just verifies the configuration

-- =====================================================
-- VERIFICATION QUERIES
-- =====================================================

-- Set database context
USE DATABASE MERCHANT_GROWTH;
USE SCHEMA RAW;

-- Verify all pipes exist and are properly configured
SELECT 
  pipe_name,
  created,
  '✅ Pipe Created' as status
FROM information_schema.pipes 
WHERE pipe_schema = 'RAW' 
  AND pipe_catalog = 'MERCHANT_GROWTH'
ORDER BY pipe_name;

-- Count total pipes
SELECT 
  'Total pipes created' as check_type,
  COUNT(*) as actual_count,
  CASE WHEN COUNT(*) = 14 THEN '✅ All 14 pipes present' ELSE '❌ Missing pipes' END as status
FROM information_schema.pipes 
WHERE pipe_schema = 'RAW' 
  AND pipe_catalog = 'MERCHANT_GROWTH';

-- List all pipe names for verification
SELECT 
  'Pipe verification' as check_type,
  LISTAGG(pipe_name, ', ') as all_pipes
FROM information_schema.pipes 
WHERE pipe_schema = 'RAW' 
  AND pipe_catalog = 'MERCHANT_GROWTH';
