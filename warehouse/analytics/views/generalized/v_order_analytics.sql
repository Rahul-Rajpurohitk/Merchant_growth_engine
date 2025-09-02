CREATE OR REPLACE VIEW merchant_growth.analytics.v_order_analytics AS
WITH order_metrics AS (
  SELECT
    o.order_id,
    o.merchant_id,
    o.user_id,
    o.order_ts,
    o.subtotal,
    o.discount,
    o.delivery_fee,
    o.tax,
    o.total,
    o.cm_value,
    o.zone_id,
    o.canceled,
    
    -- Order details
    COUNT(oi.item_id) AS total_items,
    SUM(oi.qty) AS total_quantity,
    AVG(oi.price) AS avg_item_price,
    
    -- Time analysis
    HOUR(o.order_ts) AS order_hour,
    DAYOFWEEK(o.order_ts) AS order_day_of_week,
    DATE_TRUNC('week', o.order_ts) AS order_week,
    DATE_TRUNC('month', o.order_ts) AS order_month,
    
    -- Delivery metrics
    d.delivery_time_minutes,
    d.distance_miles,
    d.status AS delivery_status,
    
    -- Merchant info
    m.merchant_name,
    m.cuisine_type,
    m.city AS merchant_city,
    
    -- Customer info
    u.city AS customer_city,
    u.state AS customer_state,
    
    -- Zone info
    dz.zone_name,
    dz.base_delivery_fee,
    
    -- Rating info
    r.rating_score,
    r.is_positive,
    
    -- Promotions
    p.promotion_name,
    p.promotion_type,
    p.discount_percentage
    
  FROM merchant_growth.core.orders o
  LEFT JOIN merchant_growth.core.order_items oi ON o.order_id = oi.order_id
  LEFT JOIN merchant_growth.core.driver_events d ON o.order_id = d.order_id AND d.event_type = 'delivery'
  LEFT JOIN merchant_growth.core.merchants m ON o.merchant_id = m.merchant_id
  LEFT JOIN merchant_growth.core.users u ON o.user_id = u.user_id
  LEFT JOIN merchant_growth.core.delivery_zones dz ON o.zone_id = dz.zone_id
  LEFT JOIN merchant_growth.core.ratings r ON o.order_id = r.order_id
  LEFT JOIN merchant_growth.core.promotions p ON o.order_id = p.promotion_id
  
  GROUP BY 1,2,3,4,5,6,7,8,9,10,11,12,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34
),

order_insights AS (
  SELECT
    *,
    -- Order efficiency
    CASE 
      WHEN total_items >= 5 THEN 'Large Order'
      WHEN total_items >= 3 THEN 'Medium Order'
      ELSE 'Small Order'
    END AS order_size_category,
    
    -- Time-based categories
    CASE 
      WHEN order_hour BETWEEN 6 AND 11 THEN 'Breakfast'
      WHEN order_hour BETWEEN 11 AND 16 THEN 'Lunch'
      WHEN order_hour BETWEEN 16 AND 21 THEN 'Dinner'
      ELSE 'Late Night'
    END AS meal_period,
    
    -- Delivery performance
    CASE 
      WHEN delivery_time_minutes <= 30 THEN 'Excellent'
      WHEN delivery_time_minutes <= 45 THEN 'Good'
      WHEN delivery_time_minutes <= 60 THEN 'Acceptable'
      ELSE 'Poor'
    END AS delivery_performance,
    
    -- Revenue analysis
    ROUND((discount / NULLIF(subtotal, 0)) * 100, 2) AS discount_rate_pct,
    ROUND((cm_value / NULLIF(total, 0)) * 100, 2) AS cm_margin_pct,
    
    -- Customer behavior
    CASE 
      WHEN total >= 50 THEN 'High Value'
      WHEN total >= 25 THEN 'Medium Value'
      ELSE 'Low Value'
    END AS order_value_category
    
  FROM order_metrics
)

SELECT
  *,
  -- Business insights
  CASE 
    WHEN order_size_category = 'Large Order' AND order_value_category = 'High Value' THEN 'Premium Customer'
    WHEN order_size_category = 'Large Order' AND order_value_category = 'Medium Value' THEN 'Volume Customer'
    WHEN order_size_category = 'Small Order' AND order_value_category = 'High Value' THEN 'High AOV Customer'
    WHEN order_size_category = 'Small Order' AND order_value_category = 'Low Value' THEN 'Standard Customer'
    ELSE 'Mixed Profile'
  END AS customer_profile,
  
  -- Operational insights
  CASE 
    WHEN delivery_performance = 'Excellent' AND cm_margin_pct >= 20 THEN 'Optimal'
    WHEN delivery_performance IN ('Good', 'Excellent') AND cm_margin_pct >= 15 THEN 'Good'
    WHEN delivery_performance = 'Poor' OR cm_margin_pct < 10 THEN 'Needs Attention'
    ELSE 'Standard'
  END AS operational_status
  
FROM order_insights;
