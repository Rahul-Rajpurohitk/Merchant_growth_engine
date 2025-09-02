-- =====================================================
-- AUTOMATED MERGE TASKS FOR CORE TABLE PROCESSING
-- =====================================================
-- This script creates scheduled tasks that automatically merge data from raw tables
-- into core tables using change data capture streams for efficient incremental processing
-- CONSOLIDATED VERSION: Includes all tables in single file

-- =====================================================
-- WAREHOUSE SETUP
-- =====================================================

-- Warehouse used by tasks
CREATE WAREHOUSE IF NOT EXISTS TRANSFORM_WH
  WITH WAREHOUSE_SIZE='XSMALL'
  AUTO_SUSPEND=60
  AUTO_RESUME=TRUE;

-- =====================================================
-- REFERENCE DATA MERGE TASKS (Hourly)
-- =====================================================

-- Task to merge merchants data from raw to core
CREATE OR REPLACE TASK merchant_growth.core.t_merge_merchants
  WAREHOUSE = TRANSFORM_WH
  SCHEDULE = 'USING CRON 5 * * * * UTC'
AS
MERGE INTO merchant_growth.core.merchants t
USING (SELECT * FROM merchant_growth.raw.stream_merchants) s
ON t.merchant_id = s.merchant_id
WHEN MATCHED THEN UPDATE SET
  merchant_name=s.merchant_name, cuisine_type=s.cuisine_type, address=s.address, city=s.city, state=s.state, zip_code=s.zip_code, phone=s.phone, email=s.email, is_active=s.is_active, rating=s.rating, delivery_radius_miles=s.delivery_radius_miles, created_at=s.created_at, updated_at=s.updated_at
WHEN NOT MATCHED THEN
  INSERT (merchant_id, merchant_name, cuisine_type, address, city, state, zip_code, phone, email, is_active, rating, delivery_radius_miles, created_at, updated_at)
  VALUES (s.merchant_id, s.merchant_name, s.cuisine_type, s.address, s.city, s.state, s.zip_code, s.phone, s.email, s.is_active, s.rating, s.delivery_radius_miles, s.created_at, s.updated_at);

-- Task to merge menu items data from raw to core
CREATE OR REPLACE TASK merchant_growth.core.t_merge_menu_items
  WAREHOUSE = TRANSFORM_WH
  AFTER merchant_growth.core.t_merge_merchants
AS
MERGE INTO merchant_growth.core.menu_items t
USING (SELECT * FROM merchant_growth.raw.stream_menu_items) s
ON t.item_id=s.item_id
WHEN MATCHED THEN UPDATE SET
  merchant_id=s.merchant_id, item_name=s.item_name, description=s.description, category=s.category, price=s.price, is_available=s.is_available, is_popular=s.is_popular, calories=s.calories, allergens=s.allergens, created_at=s.created_at, updated_at=s.updated_at
WHEN NOT MATCHED THEN
  INSERT (item_id, merchant_id, item_name, description, category, price, is_available, is_popular, calories, allergens, created_at, updated_at)
  VALUES (s.item_id, s.merchant_id, s.item_name, s.description, s.category, s.price, s.is_available, s.is_popular, s.calories, s.allergens, s.created_at, s.updated_at);

-- Task to merge menu assets data from raw to core
CREATE OR REPLACE TASK merchant_growth.core.t_merge_menu_assets
  WAREHOUSE = TRANSFORM_WH
  AFTER merchant_growth.core.t_merge_menu_items
AS
MERGE INTO merchant_growth.core.menu_assets t
USING (SELECT * FROM merchant_growth.raw.stream_menu_assets) s
ON t.asset_id=s.asset_id
WHEN MATCHED THEN UPDATE SET
  item_id=s.item_id, merchant_id=s.merchant_id, asset_type=s.asset_type, asset_url=s.asset_url, asset_filename=s.asset_filename, asset_size_bytes=s.asset_size_bytes, asset_dimensions=s.asset_dimensions, is_primary=s.is_primary, is_active=s.is_active, created_at=s.created_at, updated_at=s.updated_at
WHEN NOT MATCHED THEN
  INSERT (asset_id, item_id, merchant_id, asset_type, asset_url, asset_filename, asset_size_bytes, asset_dimensions, is_primary, is_active, created_at, updated_at)
  VALUES (s.asset_id, s.item_id, s.merchant_id, s.asset_type, s.asset_url, s.asset_filename, s.asset_size_bytes, s.asset_dimensions, s.is_primary, s.is_active, s.created_at, s.updated_at);

-- Task to merge business hours data from raw to core
CREATE OR REPLACE TASK merchant_growth.core.t_merge_business_hours
  WAREHOUSE = TRANSFORM_WH
  AFTER merchant_growth.core.t_merge_menu_assets
AS
MERGE INTO merchant_growth.core.business_hours t
USING (SELECT * FROM merchant_growth.raw.stream_business_hours) s
ON t.business_hours_id=s.business_hours_id
WHEN MATCHED THEN UPDATE SET merchant_id=s.merchant_id, day_of_week=s.day_of_week, day_name=s.day_name, open_time=s.open_time, close_time=s.close_time, is_open=s.is_open, break_start_time=s.break_start_time, break_end_time=s.break_end_time, created_at=s.created_at, updated_at=s.updated_at
WHEN NOT MATCHED THEN
  INSERT (business_hours_id, merchant_id, day_of_week, day_name, open_time, close_time, is_open, break_start_time, break_end_time, created_at, updated_at)
  VALUES (s.business_hours_id, s.merchant_id, s.day_of_week, s.day_name, s.open_time, s.close_time, s.is_open, s.break_start_time, s.break_end_time, s.created_at, s.updated_at);

-- Task to merge delivery zones data from raw to core
CREATE OR REPLACE TASK merchant_growth.core.t_merge_delivery_zones
  WAREHOUSE = TRANSFORM_WH
  AFTER merchant_growth.core.t_merge_business_hours
AS
MERGE INTO merchant_growth.core.delivery_zones t
USING (SELECT * FROM merchant_growth.raw.stream_delivery_zones) s
ON t.zone_id=s.zone_id
WHEN MATCHED THEN UPDATE SET zone_name=s.zone_name, city=s.city, state=s.state, base_delivery_fee=s.base_delivery_fee, peak_delivery_fee=s.peak_delivery_fee, estimated_delivery_time_minutes=s.estimated_delivery_time_minutes, is_active=s.is_active, created_at=s.created_at, updated_at=s.updated_at
WHEN NOT MATCHED THEN
  INSERT (zone_id, zone_name, city, state, base_delivery_fee, peak_delivery_fee, estimated_delivery_time_minutes, is_active, created_at, updated_at)
  VALUES (s.zone_id, s.zone_name, s.city, s.state, s.base_delivery_fee, s.peak_delivery_fee, s.estimated_delivery_time_minutes, s.is_active, s.created_at, s.updated_at);

-- =====================================================
-- EVENT DATA MERGE TASKS (Every 15 minutes)
-- =====================================================

-- Task to merge orders data from raw to core
CREATE OR REPLACE TASK merchant_growth.core.t_merge_orders
  WAREHOUSE = TRANSFORM_WH
  SCHEDULE = 'USING CRON */15 * * * * UTC'
AS
MERGE INTO merchant_growth.core.orders t
USING (SELECT * FROM merchant_growth.raw.stream_orders) s
ON t.order_id=s.order_id
WHEN MATCHED THEN UPDATE SET
  merchant_id=s.merchant_id, user_id=s.user_id, order_ts=s.order_ts, subtotal=s.subtotal, discount=s.discount, delivery_fee=s.delivery_fee, tax=s.tax, total=s.total, cm_value=s.cm_value, zone_id=s.zone_id, canceled=s.canceled
WHEN NOT MATCHED THEN
  INSERT (order_id,merchant_id,user_id,order_ts,subtotal,discount,delivery_fee,tax,total,cm_value,zone_id,canceled)
  VALUES (s.order_id,s.merchant_id,s.user_id,s.order_ts,s.subtotal,s.discount,s.delivery_fee,s.tax,s.total,s.cm_value,s.zone_id,s.canceled);

-- Task to merge order items data from raw to core
CREATE OR REPLACE TASK merchant_growth.core.t_merge_order_items
  WAREHOUSE = TRANSFORM_WH
  AFTER merchant_growth.core.t_merge_orders
AS
MERGE INTO merchant_growth.core.order_items t
USING (SELECT * FROM merchant_growth.raw.stream_order_items) s
ON t.order_id=s.order_id AND t.item_seq=s.item_seq
WHEN MATCHED THEN UPDATE SET item_id=s.item_id, qty=s.qty, price=s.price
WHEN NOT MATCHED THEN
  INSERT (order_id,item_seq,item_id,qty,price)
  VALUES (s.order_id,s.item_seq,s.item_id,s.qty,s.price);

-- Task to merge driver events data from raw to core
CREATE OR REPLACE TASK merchant_growth.core.t_merge_driver_events
  WAREHOUSE = TRANSFORM_WH
  AFTER merchant_growth.core.t_merge_order_items
AS
MERGE INTO merchant_growth.core.driver_events t
USING (SELECT * FROM merchant_growth.raw.stream_driver_events) s
ON t.event_id=s.event_id
WHEN MATCHED THEN UPDATE SET
  driver_id=s.driver_id, order_id=s.order_id, merchant_id=s.merchant_id, event_type=s.event_type, event_timestamp=s.event_timestamp, location_lat=s.location_lat, location_lng=s.location_lng, delivery_time_minutes=s.delivery_time_minutes, distance_miles=s.distance_miles, status=s.status, notes=s.notes, created_at=s.created_at
WHEN NOT MATCHED THEN
  INSERT (event_id,driver_id,order_id,merchant_id,event_type,event_timestamp,location_lat,location_lng,delivery_time_minutes,distance_miles,status,notes,created_at)
  VALUES (s.event_id,s.driver_id,s.order_id,s.merchant_id,s.event_type,s.event_timestamp,s.location_lat,s.location_lng,s.delivery_time_minutes,s.distance_miles,s.status,s.notes,s.created_at);

-- Task to merge ratings data from raw to core
CREATE OR REPLACE TASK merchant_growth.core.t_merge_ratings
  WAREHOUSE = TRANSFORM_WH
  AFTER merchant_growth.core.t_merge_driver_events
AS
MERGE INTO merchant_growth.core.ratings t
USING (SELECT * FROM merchant_growth.raw.stream_ratings) s
ON t.rating_id=s.rating_id
WHEN MATCHED THEN UPDATE SET
  order_id=s.order_id, merchant_id=s.merchant_id, user_id=s.user_id, rating_score=s.rating_score, rating_category=s.rating_category, review_text=s.review_text, is_positive=s.is_positive, rating_date=s.rating_date, created_at=s.created_at
WHEN NOT MATCHED THEN
  INSERT (rating_id,order_id,merchant_id,user_id,rating_score,rating_category,review_text,is_positive,rating_date,created_at)
  VALUES (s.rating_id,s.order_id,s.merchant_id,s.user_id,s.rating_score,s.rating_category,s.review_text,s.is_positive,s.rating_date,s.created_at);

-- Task to merge refunds data from raw to core
CREATE OR REPLACE TASK merchant_growth.core.t_merge_refunds
  WAREHOUSE = TRANSFORM_WH
  AFTER merchant_growth.core.t_merge_ratings
AS
INSERT INTO merchant_growth.core.refunds
SELECT order_id, merchant_id, refund_ts, amount, reason
FROM merchant_growth.raw.stream_refunds;

-- =====================================================
-- OPERATIONAL DATA MERGE TASKS (Optional)
-- =====================================================

-- Task to merge promotions data from raw to core
CREATE OR REPLACE TASK merchant_growth.core.t_merge_promotions
  WAREHOUSE = TRANSFORM_WH
  AFTER merchant_growth.core.t_merge_refunds
AS
MERGE INTO merchant_growth.core.promotions t
USING (SELECT * FROM merchant_growth.raw.stream_promotions) s
ON t.promotion_id=s.promotion_id
WHEN MATCHED THEN UPDATE SET
  promotion_name=s.promotion_name, promotion_type=s.promotion_type, merchant_id=s.merchant_id, discount_percentage=s.discount_percentage, discount_amount=s.discount_amount, minimum_order_amount=s.minimum_order_amount, maximum_discount=s.maximum_discount, start_date=s.start_date, end_date=s.end_date, is_active=s.is_active, applicable_merchants=s.applicable_merchants, created_at=s.created_at, updated_at=s.updated_at
WHEN NOT MATCHED THEN
  INSERT (promotion_id,promotion_name,promotion_type,merchant_id,discount_percentage,discount_amount,minimum_order_amount,maximum_discount,start_date,end_date,is_active,applicable_merchants,created_at,updated_at)
  VALUES (s.promotion_id,s.promotion_name,s.promotion_type,s.merchant_id,s.discount_percentage,s.discount_amount,s.minimum_order_amount,s.maximum_discount,s.start_date,s.end_date,s.is_active,s.applicable_merchants,s.created_at,s.updated_at);

-- Task to merge pricing events data from raw to core
CREATE OR REPLACE TASK merchant_growth.core.t_merge_pricing_events
  WAREHOUSE = TRANSFORM_WH
  AFTER merchant_growth.core.t_merge_promotions
AS
INSERT INTO merchant_growth.core.pricing_events
SELECT merchant_id, event_ts, pct_change, reason
FROM merchant_growth.raw.stream_pricing_events;

-- Task to merge merchant action log data from raw to core
CREATE OR REPLACE TASK merchant_growth.core.t_merge_merchant_action_log
  WAREHOUSE = TRANSFORM_WH
  AFTER merchant_growth.core.t_merge_pricing_events
AS
MERGE INTO merchant_growth.core.merchant_action_log t
USING (SELECT * FROM merchant_growth.raw.stream_merchant_action_log) s
ON t.log_id=s.log_id
WHEN MATCHED THEN UPDATE SET
  merchant_id=s.merchant_id, action_type=s.action_type, action_category=s.action_category, action_description=s.action_description, action_data=s.action_data, user_id=s.user_id, ip_address=s.ip_address, user_agent=s.user_agent, action_timestamp=s.action_timestamp, created_at=s.created_at
WHEN NOT MATCHED THEN
  INSERT (log_id,merchant_id,action_type,action_category,action_description,action_data,user_id,ip_address,user_agent,action_timestamp,created_at)
  VALUES (s.log_id,s.merchant_id,s.action_type,s.action_category,s.action_description,s.action_data,s.user_id,s.ip_address,s.user_agent,s.action_timestamp,s.created_at);

-- =====================================================
-- USER DATA MERGE TASKS
-- =====================================================

-- Task to merge users data from raw to core
CREATE OR REPLACE TASK merchant_growth.core.t_merge_users
  WAREHOUSE = TRANSFORM_WH
  AFTER merchant_growth.core.t_merge_merchant_action_log
AS
MERGE INTO merchant_growth.core.users t
USING (SELECT * FROM merchant_growth.raw.stream_users) s
ON t.user_id=s.user_id
WHEN MATCHED THEN UPDATE SET
  email=s.email, phone=s.phone, first_name=s.first_name, last_name=s.last_name, address_line1=s.address_line1, address_line2=s.address_line2, city=s.city, state=s.state, zip_code=s.zip_code, country=s.country, created_at=s.created_at, updated_at=s.updated_at, is_active=s.is_active, preferences=s.preferences
WHEN NOT MATCHED THEN
  INSERT (user_id,email,phone,first_name,last_name,address_line1,address_line2,city,state,zip_code,country,created_at,updated_at,is_active,preferences)
  VALUES (s.user_id,s.email,s.phone,s.first_name,s.last_name,s.address_line1,s.address_line2,s.city,s.state,s.zip_code,s.country,s.created_at,s.updated_at,s.is_active,s.preferences);
