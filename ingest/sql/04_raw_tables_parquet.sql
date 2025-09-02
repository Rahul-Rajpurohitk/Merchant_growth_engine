-- =====================================================
-- RAW TABLE DEFINITIONS FOR PARQUET INGESTION
-- =====================================================
-- These tables serve as landing zones for data ingested via Snowpipe
-- Optimized for Parquet file ingestion with proper data types
-- ALIGNED WITH CORE TABLE SCHEMAS

-- =====================================================
-- ORDER DATA TABLES
-- =====================================================

CREATE OR REPLACE TABLE merchant_growth.raw.orders (
  order_id STRING,
  merchant_id STRING,
  user_id STRING,                    -- Added to match core schema
  order_ts TIMESTAMP_NTZ,
  subtotal NUMBER(10,2),
  discount NUMBER(10,2),
  delivery_fee NUMBER(10,2),
  tax NUMBER(10,2),                  -- Added to match core schema
  total NUMBER(10,2),
  cm_value NUMBER(10,2),
  zone_id STRING,                    -- Added to match core schema
  canceled BOOLEAN
);

CREATE OR REPLACE TABLE merchant_growth.raw.order_items (
  order_id STRING,
  item_seq INT,                      -- Added to match core schema
  item_id STRING,
  qty INT,                           -- Changed from NUMBER(6,0) to INT
  price NUMBER(10,2)
);

CREATE OR REPLACE TABLE merchant_growth.raw.driver_events (
  event_id STRING,                   -- Added to match core schema
  driver_id STRING,                  -- Added to match core schema
  order_id STRING,
  merchant_id STRING,
  event_type STRING,
  event_timestamp TIMESTAMP_NTZ,     -- Changed from event_ts to event_timestamp
  location_lat NUMBER(10,6),         -- Added to match core schema
  location_lng NUMBER(10,6),         -- Added to match core schema
  delivery_time_minutes INT,         -- Added to match core schema
  distance_miles NUMBER(5,2),        -- Added to match core schema
  status STRING,                     -- Added to match core schema
  notes STRING,                      -- Added to match core schema
  created_at TIMESTAMP_NTZ           -- Added to match core schema
);

CREATE OR REPLACE TABLE merchant_growth.raw.ratings (
  rating_id STRING,
  order_id STRING,
  merchant_id STRING,
  user_id STRING,                    -- Added to match core schema
  rating_score NUMBER(3,1),          -- Changed from rating to rating_score
  rating_category STRING,            -- Added to match core schema
  review_text STRING,                -- Added to match core schema
  is_positive BOOLEAN,
  rating_date TIMESTAMP_NTZ,         -- Added to match core schema
  created_at TIMESTAMP_NTZ           -- Added to match core schema
);

CREATE OR REPLACE TABLE merchant_growth.raw.refunds (
  order_id STRING,
  merchant_id STRING,
  refund_ts TIMESTAMP_NTZ,
  amount NUMBER(10,2),
  reason STRING
);

-- =====================================================
-- REFERENCE DATA TABLES
-- =====================================================

CREATE OR REPLACE TABLE merchant_growth.raw.merchants (
  merchant_id STRING,
  merchant_name STRING,              -- Changed from name to merchant_name
  cuisine_type STRING,               -- Changed from cuisine to cuisine_type
  address STRING,                    -- Added to match core schema
  city STRING,                       -- Added to match core schema
  state STRING,                      -- Added to match core schema
  zip_code STRING,                   -- Added to match core schema
  phone STRING,                      -- Added to match core schema
  email STRING,                      -- Added to match core schema
  is_active BOOLEAN,                 -- Added to match core schema
  rating NUMBER(3,2),                -- Added to match core schema
  delivery_radius_miles NUMBER(5,2), -- Added to match core schema
  created_at TIMESTAMP_NTZ,          -- Changed from created_ts to created_at
  updated_at TIMESTAMP_NTZ           -- Added to match core schema
);

CREATE OR REPLACE TABLE merchant_growth.raw.menu_items (
  item_id STRING,                    -- Changed order to match core schema
  merchant_id STRING,
  item_name STRING,                  -- Changed from title to item_name
  description STRING,                -- Added to match core schema
  category STRING,
  price NUMBER(10,2),
  is_available BOOLEAN,              -- Added to match core schema
  is_popular BOOLEAN,                -- Changed from is_hero to is_popular
  calories INT,                      -- Added to match core schema
  allergens STRING,                  -- Added to match core schema
  created_at TIMESTAMP_NTZ,          -- Added to match core schema
  updated_at TIMESTAMP_NTZ           -- Added to match core schema
);

CREATE OR REPLACE TABLE merchant_growth.raw.menu_assets (
  asset_id STRING,                   -- Added to match core schema
  item_id STRING,
  merchant_id STRING,
  asset_type STRING,                 -- Added to match core schema
  asset_url STRING,                  -- Changed from photo_url to asset_url
  asset_filename STRING,             -- Added to match core schema
  asset_size_bytes INT,              -- Added to match core schema
  asset_dimensions STRING,           -- Added to match core schema
  is_primary BOOLEAN,                -- Added to match core schema
  is_active BOOLEAN,                 -- Changed from photo_compliant to is_active
  created_at TIMESTAMP_NTZ,          -- Changed from updated_ts to created_at
  updated_at TIMESTAMP_NTZ           -- Added to match core schema
);

CREATE OR REPLACE TABLE merchant_growth.raw.business_hours (
  business_hours_id STRING,          -- Added to match core schema
  merchant_id STRING,
  day_of_week INT,                   -- Changed from weekday to day_of_week
  day_name STRING,                   -- Added to match core schema
  open_time TIME,                    -- Changed from open_local to open_time
  close_time TIME,                   -- Changed from close_local to close_time
  is_open BOOLEAN,                   -- Added to match core schema
  break_start_time TIME,             -- Added to match core schema
  break_end_time TIME,               -- Added to match core schema
  created_at TIMESTAMP_NTZ,          -- Added to match core schema
  updated_at TIMESTAMP_NTZ           -- Added to match core schema
);

CREATE OR REPLACE TABLE merchant_growth.raw.delivery_zones (
  zone_id STRING,                    -- Changed order to match core schema
  zone_name STRING,                  -- Added to match core schema
  city STRING,                       -- Added to match core schema
  state STRING,                      -- Added to match core schema
  base_delivery_fee NUMBER(10,2),    -- Added to match core schema
  peak_delivery_fee NUMBER(10,2),    -- Added to match core schema
  estimated_delivery_time_minutes INT, -- Added to match core schema
  is_active BOOLEAN,                 -- Added to match core schema
  created_at TIMESTAMP_NTZ,          -- Added to match core schema
  updated_at TIMESTAMP_NTZ           -- Added to match core schema
);

-- =====================================================
-- OPERATIONAL DATA TABLES (Optional)
-- =====================================================

CREATE OR REPLACE TABLE merchant_growth.raw.promotions (
  promotion_id STRING,               -- Added to match core schema
  promotion_name STRING,             -- Added to match core schema
  promotion_type STRING,             -- Added to match core schema
  discount_percentage NUMBER(5,2),   -- Changed from discount_pct to discount_percentage
  discount_amount NUMBER(10,2),      -- Added to match core schema
  minimum_order_amount NUMBER(10,2), -- Added to match core schema
  maximum_discount NUMBER(10,2),     -- Added to match core schema
  start_date DATE,                   -- Changed from start_ts to start_date
  end_date DATE,                     -- Changed from end_ts to end_date
  is_active BOOLEAN,                 -- Added to match core schema
  applicable_merchants STRING,       -- Added to match core schema
  created_at TIMESTAMP_NTZ,          -- Added to match core schema
  updated_at TIMESTAMP_NTZ           -- Added to match core schema
);

CREATE OR REPLACE TABLE merchant_growth.raw.pricing_events (
  merchant_id STRING,
  event_ts TIMESTAMP_NTZ,
  pct_change FLOAT,
  reason STRING
);

CREATE OR REPLACE TABLE merchant_growth.raw.merchant_action_log (
  log_id STRING,                     -- Added to match core schema
  merchant_id STRING,
  action_type STRING,                -- Changed from action to action_type
  action_category STRING,            -- Added to match core schema
  action_description STRING,         -- Added to match core schema
  action_data STRING,                -- Added to match core schema
  user_id STRING,                    -- Added to match core schema
  ip_address STRING,                 -- Added to match core schema
  user_agent STRING,                 -- Added to match core schema
  action_timestamp TIMESTAMP_NTZ,    -- Changed from action_ts to action_timestamp
  created_at TIMESTAMP_NTZ           -- Added to match core schema
);

-- =====================================================
-- USER DATA TABLES
-- =====================================================

CREATE OR REPLACE TABLE merchant_growth.raw.users (
  user_id STRING,
  email STRING,
  phone STRING,
  first_name STRING,
  last_name STRING,
  address_line1 STRING,
  address_line2 STRING,
  city STRING,
  state STRING,
  zip_code STRING,
  country STRING,
  created_at TIMESTAMP_NTZ,
  updated_at TIMESTAMP_NTZ,
  is_active BOOLEAN,
  preferences STRING,
  _file_name STRING,
  _file_row_number NUMBER,
  _loaded_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);
