-- =====================================================
-- ENABLE AND REFRESH PARQUET PIPES
-- =====================================================
-- Optional backfill if files already present in S3
-- Run this after setting up SQS notification channels

-- =====================================================
-- ORDER DATA PIPES
-- =====================================================

ALTER PIPE merchant_growth.raw.pipe_orders REFRESH;
ALTER PIPE merchant_growth.raw.pipe_order_items REFRESH;
ALTER PIPE merchant_growth.raw.pipe_driver_events REFRESH;
ALTER PIPE merchant_growth.raw.pipe_ratings REFRESH;
ALTER PIPE merchant_growth.raw.pipe_refunds REFRESH;

-- =====================================================
-- REFERENCE DATA PIPES
-- =====================================================

ALTER PIPE merchant_growth.raw.pipe_merchants REFRESH;
ALTER PIPE merchant_growth.raw.pipe_menu_items REFRESH;
ALTER PIPE merchant_growth.raw.pipe_menu_assets REFRESH;
ALTER PIPE merchant_growth.raw.pipe_business_hours REFRESH;
ALTER PIPE merchant_growth.raw.pipe_delivery_zones REFRESH;

-- =====================================================
-- OPERATIONAL DATA PIPES (Optional)
-- =====================================================

ALTER PIPE merchant_growth.raw.pipe_promotions REFRESH;
ALTER PIPE merchant_growth.raw.pipe_pricing_events REFRESH;
ALTER PIPE merchant_growth.raw.pipe_merchant_action_log REFRESH;
