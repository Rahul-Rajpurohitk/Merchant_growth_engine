-- =====================================================
-- MERCHANT DATA QUALITY INSIGHTS
-- =====================================================
-- Data quality analytics for merchant data reliability
-- Data freshness, completeness, and quality monitoring

CREATE OR REPLACE VIEW MERCHANT_GROWTH.ANALYTICS.V_MERCHANT_DATA_QUALITY_INSIGHTS AS
WITH data_quality_metrics AS (
  SELECT
    m.merchant_id,
    m.merchant_name,
    m.cuisine_type,
    m.city,
    m.state,
    m.rating as merchant_rating,
    m.is_active,
    
    -- Data Freshness Metrics
    MAX(o.order_ts) as latest_order_timestamp,
    DATEDIFF('hour', MAX(o.order_ts), CURRENT_TIMESTAMP()) as hours_since_last_order,
    MAX(r.rating_date) as latest_rating_timestamp,
    DATEDIFF('hour', MAX(r.rating_date), CURRENT_TIMESTAMP()) as hours_since_last_rating,
    MAX(de.event_timestamp) as latest_delivery_event,
    DATEDIFF('hour', MAX(de.event_timestamp), CURRENT_TIMESTAMP()) as hours_since_last_delivery_event,
    
    -- Data Completeness Metrics
    COUNT(DISTINCT o.order_id) as total_orders,
    COUNT(CASE WHEN o.order_id IS NOT NULL AND o.merchant_id IS NOT NULL AND o.user_id IS NOT NULL THEN 1 END) as complete_orders,
    COUNT(CASE WHEN o.total IS NOT NULL AND o.total > 0 THEN 1 END) as orders_with_valid_amounts,
    COUNT(CASE WHEN o.order_ts IS NOT NULL THEN 1 END) as orders_with_timestamps,
    
    -- Rating Data Quality
    COUNT(DISTINCT r.rating_id) as total_ratings,
    COUNT(CASE WHEN r.rating_score IS NOT NULL AND r.rating_score BETWEEN 1 AND 5 THEN 1 END) as valid_ratings,
    COUNT(CASE WHEN r.review_text IS NOT NULL AND LENGTH(r.review_text) > 0 THEN 1 END) as ratings_with_text,
    
    -- Menu Data Quality
    COUNT(DISTINCT mi.item_id) as total_menu_items,
    COUNT(CASE WHEN mi.item_name IS NOT NULL AND LENGTH(mi.item_name) > 0 THEN 1 END) as menu_items_with_names,
    COUNT(CASE WHEN mi.price IS NOT NULL AND mi.price > 0 THEN 1 END) as menu_items_with_prices,
    COUNT(CASE WHEN ma.asset_id IS NOT NULL THEN 1 END) as menu_items_with_photos,
    
    -- Delivery Data Quality
    COUNT(DISTINCT de.event_id) as total_delivery_events,
    COUNT(CASE WHEN de.delivery_time_minutes IS NOT NULL AND de.delivery_time_minutes > 0 THEN 1 END) as events_with_delivery_times,
    COUNT(CASE WHEN de.distance_miles IS NOT NULL AND de.distance_miles > 0 THEN 1 END) as events_with_distances,
    
    -- Customer Data Quality
    COUNT(DISTINCT u.user_id) as total_customers,
    COUNT(CASE WHEN u.email IS NOT NULL AND LENGTH(u.email) > 0 THEN 1 END) as customers_with_emails,
    COUNT(CASE WHEN u.phone IS NOT NULL AND LENGTH(u.phone) > 0 THEN 1 END) as customers_with_phones,
    
    -- Business Hours Data Quality
    COUNT(DISTINCT bh.business_hours_id) as total_business_hours,
    COUNT(CASE WHEN bh.open_time IS NOT NULL AND bh.close_time IS NOT NULL THEN 1 END) as complete_business_hours,
    
    -- Current date for analysis
    CURRENT_DATE() as analysis_date
    
  FROM MERCHANT_GROWTH.CORE.MERCHANTS m
  LEFT JOIN MERCHANT_GROWTH.CORE.ORDERS o ON m.merchant_id = o.merchant_id
  LEFT JOIN MERCHANT_GROWTH.CORE.RATINGS r ON m.merchant_id = r.merchant_id
  LEFT JOIN MERCHANT_GROWTH.CORE.DRIVER_EVENTS de ON m.merchant_id = de.merchant_id
  LEFT JOIN MERCHANT_GROWTH.CORE.MENU_ITEMS mi ON m.merchant_id = mi.merchant_id
  LEFT JOIN MERCHANT_GROWTH.CORE.MENU_ASSETS ma ON mi.item_id = ma.item_id
  LEFT JOIN MERCHANT_GROWTH.CORE.USERS u ON o.user_id = u.user_id
  LEFT JOIN MERCHANT_GROWTH.CORE.BUSINESS_HOURS bh ON m.merchant_id = bh.merchant_id
  
  WHERE m.is_active = TRUE
  GROUP BY 1,2,3,4,5,6,7
),

data_quality_analysis AS (
  SELECT
    *,
    -- Data Freshness Categories
    CASE 
      WHEN hours_since_last_order <= 1 THEN 'Real-time'
      WHEN hours_since_last_order <= 24 THEN 'Daily'
      WHEN hours_since_last_order <= 168 THEN 'Weekly'
      ELSE 'Stale'
    END as order_data_freshness,
    
    CASE 
      WHEN hours_since_last_rating <= 24 THEN 'Recent'
      WHEN hours_since_last_rating <= 168 THEN 'Weekly'
      ELSE 'Stale'
    END as rating_data_freshness,
    
    CASE 
      WHEN hours_since_last_delivery_event <= 1 THEN 'Real-time'
      WHEN hours_since_last_delivery_event <= 24 THEN 'Daily'
      ELSE 'Stale'
    END as delivery_data_freshness,
    
    -- Data Completeness Scores
    ROUND(complete_orders * 100.0 / NULLIF(total_orders, 0), 2) as order_completeness_pct,
    ROUND(orders_with_valid_amounts * 100.0 / NULLIF(total_orders, 0), 2) as order_amount_completeness_pct,
    ROUND(orders_with_timestamps * 100.0 / NULLIF(total_orders, 0), 2) as order_timestamp_completeness_pct,
    
    ROUND(valid_ratings * 100.0 / NULLIF(total_ratings, 0), 2) as rating_completeness_pct,
    ROUND(ratings_with_text * 100.0 / NULLIF(total_ratings, 0), 2) as rating_text_completeness_pct,
    
    ROUND(menu_items_with_names * 100.0 / NULLIF(total_menu_items, 0), 2) as menu_name_completeness_pct,
    ROUND(menu_items_with_prices * 100.0 / NULLIF(total_menu_items, 0), 2) as menu_price_completeness_pct,
    ROUND(menu_items_with_photos * 100.0 / NULLIF(total_menu_items, 0), 2) as menu_photo_completeness_pct,
    
    ROUND(events_with_delivery_times * 100.0 / NULLIF(total_delivery_events, 0), 2) as delivery_time_completeness_pct,
    ROUND(events_with_distances * 100.0 / NULLIF(total_delivery_events, 0), 2) as delivery_distance_completeness_pct,
    
    ROUND(customers_with_emails * 100.0 / NULLIF(total_customers, 0), 2) as customer_email_completeness_pct,
    ROUND(customers_with_phones * 100.0 / NULLIF(total_customers, 0), 2) as customer_phone_completeness_pct,
    
    ROUND(complete_business_hours * 100.0 / NULLIF(total_business_hours, 0), 2) as business_hours_completeness_pct,
    
    -- Overall Data Quality Score (0-100)
    CASE 
      WHEN total_orders = 0 THEN 0
      ELSE 
        -- Data Freshness (25 points)
        CASE 
          WHEN order_data_freshness = 'Real-time' THEN 25
          WHEN order_data_freshness = 'Daily' THEN 20
          WHEN order_data_freshness = 'Weekly' THEN 15
          ELSE 10
        END +
        -- Order Data Completeness (25 points)
        CASE 
          WHEN order_completeness_pct >= 95 THEN 25
          WHEN order_completeness_pct >= 90 THEN 20
          WHEN order_completeness_pct >= 80 THEN 15
          ELSE 10
        END +
        -- Rating Data Quality (20 points)
        CASE 
          WHEN rating_completeness_pct >= 90 THEN 20
          WHEN rating_completeness_pct >= 80 THEN 15
          WHEN rating_completeness_pct >= 70 THEN 10
          ELSE 5
        END +
        -- Menu Data Quality (15 points)
        CASE 
          WHEN menu_name_completeness_pct >= 95 AND menu_price_completeness_pct >= 95 THEN 15
          WHEN menu_name_completeness_pct >= 90 AND menu_price_completeness_pct >= 90 THEN 12
          WHEN menu_name_completeness_pct >= 80 AND menu_price_completeness_pct >= 80 THEN 8
          ELSE 5
        END +
        -- Customer Data Quality (15 points)
        CASE 
          WHEN customer_email_completeness_pct >= 90 THEN 15
          WHEN customer_email_completeness_pct >= 80 THEN 12
          WHEN customer_email_completeness_pct >= 70 THEN 8
          ELSE 5
        END
    END as data_quality_score,
    
    -- Data Quality Categories
    CASE 
      WHEN data_quality_score >= 90 THEN 'Excellent'
      WHEN data_quality_score >= 80 THEN 'Good'
      WHEN data_quality_score >= 70 THEN 'Fair'
      WHEN data_quality_score >= 60 THEN 'Poor'
      ELSE 'Critical'
    END as data_quality_category,
    
    -- Data Quality Issues
    CASE 
      WHEN order_data_freshness = 'Stale' THEN 'Order data is stale'
      WHEN order_completeness_pct < 90 THEN 'Incomplete order data'
      WHEN rating_completeness_pct < 80 THEN 'Missing rating data'
      WHEN menu_name_completeness_pct < 90 THEN 'Incomplete menu data'
      WHEN customer_email_completeness_pct < 80 THEN 'Missing customer contact info'
      ELSE 'No critical data quality issues'
    END as primary_data_issue,
    
    -- Data Reliability Score
    CASE 
      WHEN order_completeness_pct >= 95 AND order_amount_completeness_pct >= 95 THEN 'Highly Reliable'
      WHEN order_completeness_pct >= 90 AND order_amount_completeness_pct >= 90 THEN 'Reliable'
      WHEN order_completeness_pct >= 80 AND order_amount_completeness_pct >= 80 THEN 'Moderately Reliable'
      ELSE 'Unreliable'
    END as data_reliability_level,
    
    -- Performance Rankings
    RANK() OVER (ORDER BY data_quality_score DESC) as data_quality_rank,
    RANK() OVER (ORDER BY order_completeness_pct DESC) as completeness_rank,
    RANK() OVER (ORDER BY hours_since_last_order ASC) as freshness_rank,
    
    -- Data Quality Status
    CASE 
      WHEN data_quality_score >= 80 THEN 'Healthy'
      WHEN data_quality_score >= 60 THEN 'Warning'
      ELSE 'Critical'
    END as data_quality_status,
    
    -- Data Quality Recommendations
    CASE 
      WHEN order_data_freshness = 'Stale' THEN 'Implement real-time data ingestion'
      WHEN order_completeness_pct < 90 THEN 'Improve order data validation'
      WHEN rating_completeness_pct < 80 THEN 'Enhance rating collection process'
      WHEN menu_name_completeness_pct < 90 THEN 'Complete menu item information'
      WHEN customer_email_completeness_pct < 80 THEN 'Improve customer data collection'
      ELSE 'Maintain current data quality standards'
    END as data_quality_recommendation,
    
    -- Data Coverage Analysis
    CASE 
      WHEN total_orders > 0 AND total_ratings > 0 AND total_menu_items > 0 THEN 'Complete Coverage'
      WHEN total_orders > 0 AND total_ratings > 0 THEN 'Partial Coverage'
      WHEN total_orders > 0 THEN 'Basic Coverage'
      ELSE 'No Coverage'
    END as data_coverage_level,
    
    -- Data Consistency Check
    CASE 
      WHEN order_completeness_pct >= 95 AND rating_completeness_pct >= 90 AND menu_name_completeness_pct >= 95 THEN 'Highly Consistent'
      WHEN order_completeness_pct >= 90 AND rating_completeness_pct >= 80 AND menu_name_completeness_pct >= 90 THEN 'Consistent'
      WHEN order_completeness_pct >= 80 AND rating_completeness_pct >= 70 AND menu_name_completeness_pct >= 80 THEN 'Moderately Consistent'
      ELSE 'Inconsistent'
    END as data_consistency_level,
    
    -- Data Health Trends
    CASE 
      WHEN hours_since_last_order <= 1 AND order_completeness_pct >= 95 THEN 'Excellent Health'
      WHEN hours_since_last_order <= 24 AND order_completeness_pct >= 90 THEN 'Good Health'
      WHEN hours_since_last_order <= 168 AND order_completeness_pct >= 80 THEN 'Fair Health'
      ELSE 'Poor Health'
    END as data_health_status
    
  FROM data_quality_metrics
)

SELECT
  merchant_id,
  merchant_name,
  cuisine_type,
  city,
  state,
  merchant_rating,
  is_active,
  
  -- Data Freshness
  latest_order_timestamp,
  hours_since_last_order,
  order_data_freshness,
  latest_rating_timestamp,
  hours_since_last_rating,
  rating_data_freshness,
  latest_delivery_event,
  hours_since_last_delivery_event,
  delivery_data_freshness,
  
  -- Data Completeness
  total_orders,
  complete_orders,
  order_completeness_pct,
  orders_with_valid_amounts,
  order_amount_completeness_pct,
  orders_with_timestamps,
  order_timestamp_completeness_pct,
  
  -- Rating Data Quality
  total_ratings,
  valid_ratings,
  rating_completeness_pct,
  ratings_with_text,
  rating_text_completeness_pct,
  
  -- Menu Data Quality
  total_menu_items,
  menu_items_with_names,
  menu_name_completeness_pct,
  menu_items_with_prices,
  menu_price_completeness_pct,
  menu_items_with_photos,
  menu_photo_completeness_pct,
  
  -- Delivery Data Quality
  total_delivery_events,
  events_with_delivery_times,
  delivery_time_completeness_pct,
  events_with_distances,
  delivery_distance_completeness_pct,
  
  -- Customer Data Quality
  total_customers,
  customers_with_emails,
  customer_email_completeness_pct,
  customers_with_phones,
  customer_phone_completeness_pct,
  
  -- Business Hours Data Quality
  total_business_hours,
  complete_business_hours,
  business_hours_completeness_pct,
  
  -- Quality Scores and Categories
  data_quality_score,
  data_quality_category,
  data_reliability_level,
  data_quality_status,
  data_coverage_level,
  data_consistency_level,
  data_health_status,
  
  -- Rankings
  data_quality_rank,
  completeness_rank,
  freshness_rank,
  
  -- Issues and Recommendations
  primary_data_issue,
  data_quality_recommendation,
  
  -- Analysis Date
  analysis_date
  
FROM data_quality_analysis
ORDER BY data_quality_score DESC, hours_since_last_order ASC;
