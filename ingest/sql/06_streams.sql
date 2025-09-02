-- =====================================================
-- CHANGE DATA CAPTURE STREAMS
-- =====================================================
-- This script creates streams that track changes to raw tables
-- Streams enable incremental processing by only processing new or changed records
-- CONSOLIDATED VERSION: Includes all tables in single file

-- =====================================================
-- ORDER DATA STREAMS
-- =====================================================

-- Stream for orders raw table
CREATE OR REPLACE STREAM merchant_growth.raw.stream_orders 
  ON TABLE merchant_growth.raw.orders;

-- Stream for order items raw table
CREATE OR REPLACE STREAM merchant_growth.raw.stream_order_items 
  ON TABLE merchant_growth.raw.order_items;

-- Stream for driver events raw table
CREATE OR REPLACE STREAM merchant_growth.raw.stream_driver_events 
  ON TABLE merchant_growth.raw.driver_events;

-- Stream for ratings raw table
CREATE OR REPLACE STREAM merchant_growth.raw.stream_ratings 
  ON TABLE merchant_growth.raw.ratings;

-- Stream for refunds raw table
CREATE OR REPLACE STREAM merchant_growth.raw.stream_refunds 
  ON TABLE merchant_growth.raw.refunds;

-- =====================================================
-- REFERENCE DATA STREAMS
-- =====================================================

-- Stream for merchants raw table
CREATE OR REPLACE STREAM merchant_growth.raw.stream_merchants 
  ON TABLE merchant_growth.raw.merchants;

-- Stream for menu items raw table
CREATE OR REPLACE STREAM merchant_growth.raw.stream_menu_items 
  ON TABLE merchant_growth.raw.menu_items;

-- Stream for menu assets raw table
CREATE OR REPLACE STREAM merchant_growth.raw.stream_menu_assets 
  ON TABLE merchant_growth.raw.menu_assets;

-- Stream for business hours raw table
CREATE OR REPLACE STREAM merchant_growth.raw.stream_business_hours 
  ON TABLE merchant_growth.raw.business_hours;

-- Stream for delivery zones raw table
CREATE OR REPLACE STREAM merchant_growth.raw.stream_delivery_zones 
  ON TABLE merchant_growth.raw.delivery_zones;

-- =====================================================
-- OPERATIONAL DATA STREAMS
-- =====================================================

-- Stream for promotions raw table
CREATE OR REPLACE STREAM merchant_growth.raw.stream_promotions 
  ON TABLE merchant_growth.raw.promotions;

-- Stream for pricing events raw table
CREATE OR REPLACE STREAM merchant_growth.raw.stream_pricing_events 
  ON TABLE merchant_growth.raw.pricing_events;

-- Stream for merchant action log raw table
CREATE OR REPLACE STREAM merchant_growth.raw.stream_merchant_action_log 
  ON TABLE merchant_growth.raw.merchant_action_log;

-- =====================================================
-- USER DATA STREAMS
-- =====================================================

-- Stream for users raw table
CREATE OR REPLACE STREAM merchant_growth.raw.stream_users 
  ON TABLE merchant_growth.raw.users;
