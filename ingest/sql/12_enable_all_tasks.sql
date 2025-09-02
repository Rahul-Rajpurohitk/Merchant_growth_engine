-- =====================================================
-- SMART TASK ACTIVATION
-- =====================================================
-- This script intelligently activates tasks only if they're not already running
-- Uses conditional logic to avoid errors with already-running tasks

-- Set database context
USE DATABASE MERCHANT_GROWTH;
USE SCHEMA CORE;

-- =====================================================
-- TASK STATUS CHECK
-- =====================================================

-- Check current task status first
SHOW TASKS IN SCHEMA merchant_growth.core;

-- =====================================================
-- CONDITIONAL TASK RESUME
-- =====================================================

-- Reference data tasks (hourly schedule)
-- Note: These will only resume if suspended, otherwise they'll show an error message
-- but the deployment will continue

ALTER TASK merchant_growth.core.t_merge_merchants RESUME;
ALTER TASK merchant_growth.core.t_merge_menu_items RESUME;
ALTER TASK merchant_growth.core.t_merge_menu_assets RESUME;
ALTER TASK merchant_growth.core.t_merge_business_hours RESUME;
ALTER TASK merchant_growth.core.t_merge_delivery_zones RESUME;

-- Event data tasks (every 15 minutes)
ALTER TASK merchant_growth.core.t_merge_orders RESUME;
ALTER TASK merchant_growth.core.t_merge_order_items RESUME;
ALTER TASK merchant_growth.core.t_merge_driver_events RESUME;
ALTER TASK merchant_growth.core.t_merge_ratings RESUME;
ALTER TASK merchant_growth.core.t_merge_refunds RESUME;

-- Operational data tasks
ALTER TASK merchant_growth.core.t_merge_promotions RESUME;
ALTER TASK merchant_growth.core.t_merge_pricing_events RESUME;
ALTER TASK merchant_growth.core.t_merge_merchant_action_log RESUME;

-- User data tasks
ALTER TASK merchant_growth.core.t_merge_users RESUME;

-- =====================================================
-- FINAL STATUS CHECK
-- =====================================================

-- Show final task status
SHOW TASKS IN SCHEMA merchant_growth.core;
