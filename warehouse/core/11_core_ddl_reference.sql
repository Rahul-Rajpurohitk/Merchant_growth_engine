-- =====================================================
-- CORE TABLE DEFINITIONS - SOURCE OF TRUTH
-- =====================================================
-- This script defines the core tables that serve as the authoritative source
-- for business data in the GrubHub merchant growth platform
-- These tables contain the final, cleaned, and validated data

-- Core orders table - Source of Truth for order data
-- Contains the definitive order information including customer details, pricing, and delivery data
-- Primary key ensures data uniqueness and referential integrity
CREATE OR REPLACE TABLE merchant_growth.core.orders(
  order_id STRING PRIMARY KEY,            -- Unique identifier for each order (Primary Key)
  merchant_id STRING,                     -- Identifier for the restaurant/merchant
  user_id STRING,                         -- Customer identifier
  order_ts TIMESTAMP_NTZ,                 -- Timestamp when order was placed
  subtotal NUMBER(10,2),                  -- Order subtotal before discounts and fees
  discount NUMBER(10,2),                  -- Discount amount applied to order
  delivery_fee NUMBER(10,2),              -- Delivery service fee
  tax NUMBER(10,2),                       -- Tax amount
  total NUMBER(10,2),                     -- Final order total
  cm_value NUMBER(10,2),                  -- Contribution margin value
  zone_id STRING,                         -- Delivery zone identifier
  canceled BOOLEAN                        -- Whether the order was canceled
);

-- Core order items table - Source of Truth for line item data
-- Contains the definitive line-item details for each order
-- Composite primary key ensures uniqueness of items within orders
CREATE OR REPLACE TABLE merchant_growth.core.order_items(
  order_id STRING,                        -- Links to orders table (Foreign Key)
  item_seq INT,                           -- Sequence number for items within an order
  item_id STRING,                         -- Product/item identifier
  qty INT,                                -- Quantity ordered
  price NUMBER(10,2),                     -- Unit price of the item
  PRIMARY KEY(order_id, item_seq)         -- Composite Primary Key: order_id + item_seq
);

-- Core merchants table - Source of Truth for merchant data
-- Contains the definitive restaurant/merchant information and business details
-- Primary key ensures data uniqueness and referential integrity
CREATE OR REPLACE TABLE merchant_growth.core.merchants(
  merchant_id STRING PRIMARY KEY,         -- Unique identifier for the merchant (Primary Key)
  merchant_name STRING,                   -- Business name of the restaurant
  cuisine_type STRING,                    -- Type of cuisine served
  address STRING,                         -- Physical address of the restaurant
  city STRING,                            -- City where restaurant is located
  state STRING,                           -- State where restaurant is located
  zip_code STRING,                        -- ZIP code of the restaurant
  phone STRING,                           -- Contact phone number
  email STRING,                           -- Contact email address
  is_active BOOLEAN,                      -- Whether the merchant is currently active
  rating NUMBER(3,2),                     -- Average customer rating (0.00-5.00)
  delivery_radius_miles NUMBER(5,2),      -- Delivery service radius in miles
  created_at TIMESTAMP_NTZ,               -- When the merchant was added to the platform
  updated_at TIMESTAMP_NTZ                -- When the merchant record was last updated
);

-- Core users table - Source of Truth for customer data
-- Contains the definitive customer information and demographics
-- Primary key ensures data uniqueness and referential integrity
CREATE OR REPLACE TABLE merchant_growth.core.users(
  user_id STRING PRIMARY KEY,             -- Unique identifier for the customer (Primary Key)
  email STRING,                           -- Customer's email address
  first_name STRING,                      -- Customer's first name
  last_name STRING,                       -- Customer's last name
  phone STRING,                           -- Customer's phone number
  address STRING,                         -- Customer's delivery address
  city STRING,                            -- Customer's city
  state STRING,                           -- Customer's state
  zip_code STRING,                        -- Customer's ZIP code
  date_of_birth DATE,                     -- Customer's date of birth
  gender STRING,                          -- Customer's gender
  is_active BOOLEAN,                      -- Whether the customer account is active
  created_at TIMESTAMP_NTZ,               -- When the customer account was created
  updated_at TIMESTAMP_NTZ                -- When the customer record was last updated
);

-- Core menu items table - Source of Truth for product catalog data
-- Contains the definitive menu item information and pricing
-- Primary key ensures data uniqueness and referential integrity
CREATE OR REPLACE TABLE merchant_growth.core.menu_items(
  item_id STRING PRIMARY KEY,             -- Unique identifier for the menu item (Primary Key)
  merchant_id STRING,                     -- Links to merchants table (Foreign Key)
  item_name STRING,                       -- Name of the menu item
  description STRING,                     -- Description of the menu item
  category STRING,                        -- Menu category (appetizer, entree, dessert, etc.)
  price NUMBER(10,2),                     -- Price of the menu item
  is_available BOOLEAN,                   -- Whether the item is currently available
  is_popular BOOLEAN,                     -- Whether the item is marked as popular
  calories INT,                           -- Caloric content of the item
  allergens STRING,                       -- Allergen information (JSON format)
  created_at TIMESTAMP_NTZ,               -- When the menu item was added
  updated_at TIMESTAMP_NTZ                -- When the menu item was last updated
);

-- Core menu assets table - Source of Truth for menu media data
-- Contains photos and media files for menu items (images, videos, etc.)
-- Primary key ensures data uniqueness and referential integrity
CREATE OR REPLACE TABLE merchant_growth.core.menu_assets(
  asset_id STRING PRIMARY KEY,            -- Unique identifier for the asset (Primary Key)
  item_id STRING,                         -- Links to menu_items table (Foreign Key)
  merchant_id STRING,                     -- Links to merchants table (Foreign Key)
  asset_type STRING,                      -- Type of asset (image, video, etc.)
  asset_url STRING,                       -- URL to the asset file
  asset_filename STRING,                  -- Original filename of the asset
  asset_size_bytes INT,                   -- Size of the asset file in bytes
  asset_dimensions STRING,                -- Image/video dimensions (e.g., "1920x1080")
  is_primary BOOLEAN,                     -- Whether this is the primary asset for the item
  is_active BOOLEAN,                      -- Whether the asset is currently active
  created_at TIMESTAMP_NTZ,               -- When the asset was uploaded
  updated_at TIMESTAMP_NTZ                -- When the asset was last updated
);

-- Core business hours table - Source of Truth for operating hours data
-- Contains operating hours by day of week for each merchant
-- Primary key ensures data uniqueness and referential integrity
CREATE OR REPLACE TABLE merchant_growth.core.business_hours(
  business_hours_id STRING PRIMARY KEY,   -- Unique identifier for the business hours record (Primary Key)
  merchant_id STRING,                     -- Links to merchants table (Foreign Key)
  day_of_week INT,                        -- Day of week (1=Monday, 7=Sunday)
  day_name STRING,                        -- Name of the day (Monday, Tuesday, etc.)
  open_time TIME,                         -- Opening time
  close_time TIME,                        -- Closing time
  is_open BOOLEAN,                        -- Whether the merchant is open on this day
  break_start_time TIME,                  -- Break start time (if applicable)
  break_end_time TIME,                    -- Break end time (if applicable)
  created_at TIMESTAMP_NTZ,               -- When the business hours were created
  updated_at TIMESTAMP_NTZ                -- When the business hours were last updated
);

-- Core delivery zones table - Source of Truth for geographic delivery data
-- Contains the definitive delivery zone information and associated fees
-- Primary key ensures data uniqueness and referential integrity
CREATE OR REPLACE TABLE merchant_growth.core.delivery_zones(
  zone_id STRING PRIMARY KEY,             -- Unique identifier for the delivery zone (Primary Key)
  zone_name STRING,                       -- Name of the delivery zone
  city STRING,                            -- City covered by this zone
  state STRING,                           -- State covered by this zone
  base_delivery_fee NUMBER(10,2),         -- Base delivery fee for this zone
  peak_delivery_fee NUMBER(10,2),         -- Peak hours delivery fee
  estimated_delivery_time_minutes INT,    -- Estimated delivery time in minutes
  is_active BOOLEAN,                      -- Whether the zone is currently active
  created_at TIMESTAMP_NTZ,               -- When the zone was created
  updated_at TIMESTAMP_NTZ                -- When the zone was last updated
);

-- Core driver events table - Source of Truth for delivery performance data
-- Contains delivery performance metrics and driver activity tracking
-- Primary key ensures data uniqueness and referential integrity
CREATE OR REPLACE TABLE merchant_growth.core.driver_events(
  event_id STRING PRIMARY KEY,            -- Unique identifier for the driver event (Primary Key)
  driver_id STRING,                       -- Identifier for the driver
  order_id STRING,                        -- Links to orders table (Foreign Key)
  merchant_id STRING,                     -- Links to merchants table (Foreign Key)
  event_type STRING,                      -- Type of event (pickup, delivery, etc.)
  event_timestamp TIMESTAMP_NTZ,          -- When the event occurred
  location_lat NUMBER(10,6),              -- Latitude of the event location
  location_lng NUMBER(10,6),              -- Longitude of the event location
  delivery_time_minutes INT,              -- Time taken for delivery in minutes
  distance_miles NUMBER(5,2),             -- Distance traveled in miles
  status STRING,                          -- Status of the delivery
  notes STRING,                           -- Additional notes about the event
  created_at TIMESTAMP_NTZ                -- When the event record was created
);

-- Core promotions table - Source of Truth for promotional campaign data
-- Contains the definitive promotion information and discount rules
-- Primary key ensures data uniqueness and referential integrity
CREATE OR REPLACE TABLE merchant_growth.core.promotions(
  promotion_id STRING PRIMARY KEY,        -- Unique identifier for the promotion (Primary Key)
  promotion_name STRING,                  -- Name of the promotional campaign
  promotion_type STRING,                  -- Type of promotion (discount, free delivery, etc.)
  discount_percentage NUMBER(5,2),        -- Discount percentage (0-100)
  discount_amount NUMBER(10,2),           -- Fixed discount amount
  minimum_order_amount NUMBER(10,2),      -- Minimum order amount to qualify
  maximum_discount NUMBER(10,2),          -- Maximum discount amount allowed
  start_date DATE,                        -- Promotion start date
  end_date DATE,                          -- Promotion end date
  is_active BOOLEAN,                      -- Whether the promotion is currently active
  applicable_merchants STRING,            -- JSON array of merchant IDs where promotion applies
  created_at TIMESTAMP_NTZ,               -- When the promotion was created
  updated_at TIMESTAMP_NTZ                -- When the promotion was last updated
);

-- Core ratings table - Source of Truth for customer feedback data
-- Contains customer ratings and feedback scores
-- Primary key ensures data uniqueness and referential integrity
CREATE OR REPLACE TABLE merchant_growth.core.ratings(
  rating_id STRING PRIMARY KEY,           -- Unique identifier for the rating (Primary Key)
  order_id STRING,                        -- Links to orders table (Foreign Key)
  merchant_id STRING,                     -- Links to merchants table (Foreign Key)
  user_id STRING,                         -- Customer identifier
  rating_score NUMBER(3,1),               -- Rating score (1.0-5.0)
  rating_category STRING,                 -- Category of rating (food, service, delivery, overall)
  review_text STRING,                     -- Customer review text
  is_positive BOOLEAN,                    -- Whether the rating is positive
  rating_date TIMESTAMP_NTZ,              -- When the rating was submitted
  created_at TIMESTAMP_NTZ                -- When the rating record was created
);

-- Core refunds table - Source of Truth for refund data
-- Contains refund information and reasons for customer refunds
-- Primary key ensures data uniqueness and referential integrity
CREATE OR REPLACE TABLE merchant_growth.core.refunds(
  order_id STRING PRIMARY KEY,            -- Links to orders table (Foreign Key)
  merchant_id STRING,                     -- Links to merchants table (Foreign Key)
  refund_ts TIMESTAMP_NTZ,                -- When the refund was processed
  amount NUMBER(10,2),                    -- Refund amount
  reason STRING                           -- Reason for the refund (late_delivery, item_missing, etc.)
);

-- Core merchant action log table - Source of Truth for audit trail data
-- Contains audit trail of merchant activities and system interactions
-- Primary key ensures data uniqueness and referential integrity
CREATE OR REPLACE TABLE merchant_growth.core.merchant_action_log(
  log_id STRING PRIMARY KEY,              -- Unique identifier for the log entry (Primary Key)
  merchant_id STRING,                     -- Links to merchants table (Foreign Key)
  action_type STRING,                     -- Type of action performed
  action_category STRING,                 -- Category of action (menu_update, hours_update, etc.)
  action_description STRING,              -- Description of the action performed
  action_data STRING,                     -- Additional action data in JSON format
  user_id STRING,                         -- User who performed the action (if applicable)
  ip_address STRING,                      -- IP address of the user
  user_agent STRING,                      -- User agent string
  action_timestamp TIMESTAMP_NTZ,         -- When the action was performed
  created_at TIMESTAMP_NTZ                -- When the log entry was created
);
