-- =====================================================
-- STAGING TABLE DEFINITIONS
-- =====================================================
-- This script creates staging tables that serve as the landing zone for data
-- ingested via Snowpipe before it is processed into the core tables
-- Staging tables include metadata columns for tracking data lineage and processing status

-- Staging table for orders data
-- Contains order-level information including customer details, pricing, and delivery information
-- Metadata columns (_filename, _file_row_number, _loaded_at) track data lineage and ingestion timing
CREATE OR REPLACE TABLE merchant_growth.stg.orders (
  order_id STRING,           -- Unique identifier for each order
  merchant_id STRING,        -- Identifier for the restaurant/merchant
  user_id STRING,           -- Customer identifier
  order_ts TIMESTAMP_NTZ,   -- Timestamp when order was placed
  subtotal NUMBER(10,2),    -- Order subtotal before discounts and fees
  discount NUMBER(10,2),    -- Discount amount applied to order
  delivery_fee NUMBER(10,2), -- Delivery service fee
  tax NUMBER(10,2),         -- Tax amount
  total NUMBER(10,2),       -- Final order total
  cm_value NUMBER(10,2),    -- Contribution margin value
  zone_id STRING,           -- Delivery zone identifier
  canceled BOOLEAN,         -- Whether the order was canceled
  _filename STRING,         -- Source file name for data lineage
  _file_row_number NUMBER,  -- Row number in source file for debugging
  _loaded_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP  -- Timestamp when record was loaded
);

-- Staging table for order items data
-- Contains line-item details for each order including products, quantities, and prices
-- Links to orders table via order_id
CREATE OR REPLACE TABLE merchant_growth.stg.order_items (
  order_id STRING,          -- Links to orders table
  item_seq INT,             -- Sequence number for items within an order
  item_id STRING,           -- Product/item identifier
  qty INT,                  -- Quantity ordered
  price NUMBER(10,2),       -- Unit price of the item
  _filename STRING,         -- Source file name for data lineage
  _file_row_number NUMBER,  -- Row number in source file for debugging
  _loaded_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP  -- Timestamp when record was loaded
);

-- Staging table for merchants data
-- Contains restaurant/merchant information including business details and operational data
CREATE OR REPLACE TABLE merchant_growth.stg.merchants (
  merchant_id STRING,       -- Unique identifier for the merchant
  merchant_name STRING,     -- Business name of the restaurant
  cuisine_type STRING,      -- Type of cuisine served
  address STRING,           -- Physical address of the restaurant
  city STRING,              -- City where restaurant is located
  state STRING,             -- State where restaurant is located
  zip_code STRING,          -- ZIP code of the restaurant
  phone STRING,             -- Contact phone number
  email STRING,             -- Contact email address
  is_active BOOLEAN,        -- Whether the merchant is currently active
  rating NUMBER(3,2),       -- Average customer rating (0.00-5.00)
  delivery_radius_miles NUMBER(5,2), -- Delivery service radius in miles
  created_at TIMESTAMP_NTZ, -- When the merchant was added to the platform
  updated_at TIMESTAMP_NTZ, -- When the merchant record was last updated
  _filename STRING,         -- Source file name for data lineage
  _file_row_number NUMBER,  -- Row number in source file for debugging
  _loaded_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP  -- Timestamp when record was loaded
);

-- Staging table for users data
-- Contains customer information including demographics and preferences
CREATE OR REPLACE TABLE merchant_growth.stg.users (
  user_id STRING,           -- Unique identifier for the customer
  email STRING,             -- Customer's email address
  first_name STRING,        -- Customer's first name
  last_name STRING,         -- Customer's last name
  phone STRING,             -- Customer's phone number
  address STRING,           -- Customer's delivery address
  city STRING,              -- Customer's city
  state STRING,             -- Customer's state
  zip_code STRING,          -- Customer's ZIP code
  date_of_birth DATE,       -- Customer's date of birth
  gender STRING,            -- Customer's gender
  is_active BOOLEAN,        -- Whether the customer account is active
  created_at TIMESTAMP_NTZ, -- When the customer account was created
  updated_at TIMESTAMP_NTZ, -- When the customer record was last updated
  _filename STRING,         -- Source file name for data lineage
  _file_row_number NUMBER,  -- Row number in source file for debugging
  _loaded_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP  -- Timestamp when record was loaded
);

-- Staging table for menu items data
-- Contains product catalog information including prices and availability
CREATE OR REPLACE TABLE merchant_growth.stg.menu_items (
  item_id STRING,           -- Unique identifier for the menu item
  merchant_id STRING,       -- Links to merchants table
  item_name STRING,         -- Name of the menu item
  description STRING,       -- Description of the menu item
  category STRING,          -- Menu category (appetizer, entree, dessert, etc.)
  price NUMBER(10,2),       -- Price of the menu item
  is_available BOOLEAN,     -- Whether the item is currently available
  is_popular BOOLEAN,       -- Whether the item is marked as popular
  calories INT,             -- Caloric content of the item
  allergens STRING,         -- Allergen information (JSON format)
  created_at TIMESTAMP_NTZ, -- When the menu item was added
  updated_at TIMESTAMP_NTZ, -- When the menu item was last updated
  _filename STRING,         -- Source file name for data lineage
  _file_row_number NUMBER,  -- Row number in source file for debugging
  _loaded_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP  -- Timestamp when record was loaded
);

-- Staging table for menu assets data
-- Contains photos and media files for menu items (images, videos, etc.)
CREATE OR REPLACE TABLE merchant_growth.stg.menu_assets (
  asset_id STRING,          -- Unique identifier for the asset
  item_id STRING,           -- Links to menu_items table
  merchant_id STRING,       -- Links to merchants table
  asset_type STRING,        -- Type of asset (image, video, etc.)
  asset_url STRING,         -- URL to the asset file
  asset_filename STRING,    -- Original filename of the asset
  asset_size_bytes INT,     -- Size of the asset file in bytes
  asset_dimensions STRING,  -- Image/video dimensions (e.g., "1920x1080")
  is_primary BOOLEAN,       -- Whether this is the primary asset for the item
  is_active BOOLEAN,        -- Whether the asset is currently active
  created_at TIMESTAMP_NTZ, -- When the asset was uploaded
  updated_at TIMESTAMP_NTZ, -- When the asset was last updated
  _filename STRING,         -- Source file name for data lineage
  _file_row_number NUMBER,  -- Row number in source file for debugging
  _loaded_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP  -- Timestamp when record was loaded
);

-- Staging table for business hours data
-- Contains operating hours by day of week for each merchant
CREATE OR REPLACE TABLE merchant_growth.stg.business_hours (
  business_hours_id STRING, -- Unique identifier for the business hours record
  merchant_id STRING,       -- Links to merchants table
  day_of_week INT,          -- Day of week (1=Monday, 7=Sunday)
  day_name STRING,          -- Name of the day (Monday, Tuesday, etc.)
  open_time TIME,           -- Opening time
  close_time TIME,          -- Closing time
  is_open BOOLEAN,          -- Whether the merchant is open on this day
  break_start_time TIME,    -- Break start time (if applicable)
  break_end_time TIME,      -- Break end time (if applicable)
  created_at TIMESTAMP_NTZ, -- When the business hours were created
  updated_at TIMESTAMP_NTZ, -- When the business hours were last updated
  _filename STRING,         -- Source file name for data lineage
  _file_row_number NUMBER,  -- Row number in source file for debugging
  _loaded_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP  -- Timestamp when record was loaded
);

-- Staging table for delivery zones data
-- Contains geographic delivery zone information and associated fees
CREATE OR REPLACE TABLE merchant_growth.stg.delivery_zones (
  zone_id STRING,           -- Unique identifier for the delivery zone
  zone_name STRING,         -- Name of the delivery zone
  city STRING,              -- City covered by this zone
  state STRING,             -- State covered by this zone
  base_delivery_fee NUMBER(10,2), -- Base delivery fee for this zone
  peak_delivery_fee NUMBER(10,2), -- Peak hours delivery fee
  estimated_delivery_time_minutes INT, -- Estimated delivery time in minutes
  is_active BOOLEAN,        -- Whether the zone is currently active
  created_at TIMESTAMP_NTZ, -- When the zone was created
  updated_at TIMESTAMP_NTZ, -- When the zone was last updated
  _filename STRING,         -- Source file name for data lineage
  _file_row_number NUMBER,  -- Row number in source file for debugging
  _loaded_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP  -- Timestamp when record was loaded
);

-- Staging table for driver events data
-- Contains delivery performance metrics and driver activity tracking
CREATE OR REPLACE TABLE merchant_growth.stg.driver_events (
  event_id STRING,          -- Unique identifier for the driver event
  driver_id STRING,         -- Identifier for the driver
  order_id STRING,          -- Links to orders table
  merchant_id STRING,       -- Links to merchants table
  event_type STRING,        -- Type of event (pickup, delivery, etc.)
  event_timestamp TIMESTAMP_NTZ, -- When the event occurred
  location_lat NUMBER(10,6), -- Latitude of the event location
  location_lng NUMBER(10,6), -- Longitude of the event location
  delivery_time_minutes INT, -- Time taken for delivery in minutes
  distance_miles NUMBER(5,2), -- Distance traveled in miles
  status STRING,            -- Status of the delivery
  notes STRING,             -- Additional notes about the event
  created_at TIMESTAMP_NTZ, -- When the event record was created
  _filename STRING,         -- Source file name for data lineage
  _file_row_number NUMBER,  -- Row number in source file for debugging
  _loaded_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP  -- Timestamp when record was loaded
);

-- Staging table for promotions data
-- Contains discount and promotional campaign information
CREATE OR REPLACE TABLE merchant_growth.stg.promotions (
  promotion_id STRING,      -- Unique identifier for the promotion
  promotion_name STRING,    -- Name of the promotional campaign
  promotion_type STRING,    -- Type of promotion (discount, free delivery, etc.)
  discount_percentage NUMBER(5,2), -- Discount percentage (0-100)
  discount_amount NUMBER(10,2),    -- Fixed discount amount
  minimum_order_amount NUMBER(10,2), -- Minimum order amount to qualify
  maximum_discount NUMBER(10,2),   -- Maximum discount amount allowed
  start_date DATE,          -- Promotion start date
  end_date DATE,            -- Promotion end date
  is_active BOOLEAN,        -- Whether the promotion is currently active
  applicable_merchants STRING, -- JSON array of merchant IDs where promotion applies
  created_at TIMESTAMP_NTZ, -- When the promotion was created
  updated_at TIMESTAMP_NTZ, -- When the promotion was last updated
  _filename STRING,         -- Source file name for data lineage
  _file_row_number NUMBER,  -- Row number in source file for debugging
  _loaded_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP  -- Timestamp when record was loaded
);

-- Staging table for ratings data
-- Contains customer ratings and feedback scores
CREATE OR REPLACE TABLE merchant_growth.stg.ratings (
  rating_id STRING,         -- Unique identifier for the rating
  order_id STRING,          -- Links to orders table
  merchant_id STRING,       -- Links to merchants table
  user_id STRING,           -- Customer identifier
  rating_score NUMBER(3,1), -- Rating score (1.0-5.0)
  rating_category STRING,   -- Category of rating (food, service, delivery, overall)
  review_text STRING,       -- Customer review text
  is_positive BOOLEAN,      -- Whether the rating is positive
  rating_date TIMESTAMP_NTZ, -- When the rating was submitted
  created_at TIMESTAMP_NTZ, -- When the rating record was created
  _filename STRING,         -- Source file name for data lineage
  _file_row_number NUMBER,  -- Row number in source file for debugging
  _loaded_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP  -- Timestamp when record was loaded
);

-- Staging table for merchant action log data
-- Contains audit trail of merchant activities and system interactions
CREATE OR REPLACE TABLE merchant_growth.stg.merchant_action_log (
  log_id STRING,            -- Unique identifier for the log entry
  merchant_id STRING,       -- Links to merchants table
  action_type STRING,       -- Type of action performed
  action_category STRING,   -- Category of action (menu_update, hours_update, etc.)
  action_description STRING, -- Description of the action performed
  action_data STRING,       -- Additional action data in JSON format
  user_id STRING,           -- User who performed the action (if applicable)
  ip_address STRING,        -- IP address of the user
  user_agent STRING,        -- User agent string
  action_timestamp TIMESTAMP_NTZ, -- When the action was performed
  created_at TIMESTAMP_NTZ, -- When the log entry was created
  _filename STRING,         -- Source file name for data lineage
  _file_row_number NUMBER,  -- Row number in source file for debugging
  _loaded_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP  -- Timestamp when record was loaded
);
