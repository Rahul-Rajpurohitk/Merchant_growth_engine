CREATE OR REPLACE VIEW merchant_growth.analytics.v_merchant_performance AS
WITH merchant_metrics AS (
  SELECT
    m.merchant_id,
    m.merchant_name,
    m.cuisine_type,
    m.city,
    m.state,
    m.rating,
    m.is_active,
    m.created_at,
    
    -- Order metrics (last 30 days)
    COUNT(DISTINCT o.order_id) AS total_orders_30d,
    COUNT(DISTINCT CASE WHEN o.canceled = FALSE THEN o.order_id END) AS completed_orders_30d,
    COUNT(DISTINCT CASE WHEN o.canceled = TRUE THEN o.order_id END) AS canceled_orders_30d,
    
    -- Revenue metrics
    SUM(CASE WHEN o.canceled = FALSE THEN o.total ELSE 0 END) AS total_revenue_30d,
    SUM(CASE WHEN o.canceled = FALSE THEN o.cm_value ELSE 0 END) AS total_cm_30d,
    AVG(CASE WHEN o.canceled = FALSE THEN o.total ELSE NULL END) AS avg_order_value_30d,
    
    -- Customer metrics
    COUNT(DISTINCT o.user_id) AS unique_customers_30d,
    COUNT(DISTINCT o.order_id) / NULLIF(COUNT(DISTINCT o.user_id), 0) AS orders_per_customer_30d,
    
    -- Delivery performance
    AVG(d.delivery_time_minutes) AS avg_delivery_time_30d,
    COUNT(CASE WHEN d.delivery_time_minutes > 45 THEN 1 END) AS late_deliveries_30d,
    
    -- Menu performance
    COUNT(DISTINCT mi.item_id) AS total_menu_items,
    COUNT(DISTINCT CASE WHEN mi.is_popular = TRUE THEN mi.item_id END) AS popular_items,
    COUNT(DISTINCT ma.asset_id) AS total_photos,
    
    -- Rating performance
    AVG(r.rating_score) AS avg_customer_rating_30d,
    COUNT(r.rating_id) AS total_ratings_30d,
    COUNT(CASE WHEN r.is_positive = TRUE THEN 1 END) AS positive_ratings_30d,
    
    -- Business hours
    COUNT(DISTINCT bh.day_of_week) AS days_open_per_week,
    
    -- Time-based metrics
    DATE_TRUNC('day', CURRENT_DATE()) AS metric_date
    
  FROM merchant_growth.core.merchants m
  LEFT JOIN merchant_growth.core.orders o 
    ON m.merchant_id = o.merchant_id 
    AND o.order_ts >= DATEADD('day', -30, CURRENT_DATE())
  LEFT JOIN merchant_growth.core.driver_events d 
    ON o.order_id = d.order_id 
    AND d.event_type = 'delivery'
  LEFT JOIN merchant_growth.core.menu_items mi 
    ON m.merchant_id = mi.merchant_id 
    AND mi.is_available = TRUE
  LEFT JOIN merchant_growth.core.menu_assets ma 
    ON mi.item_id = ma.item_id 
    AND ma.is_active = TRUE
  LEFT JOIN merchant_growth.core.ratings r 
    ON m.merchant_id = r.merchant_id 
    AND r.rating_date >= DATEADD('day', -30, CURRENT_DATE())
  LEFT JOIN merchant_growth.core.business_hours bh 
    ON m.merchant_id = bh.merchant_id 
    AND bh.is_open = TRUE
  
  GROUP BY 1,2,3,4,5,6,7,8
),

merchant_rankings AS (
  SELECT
    *,
    -- Performance rankings
    RANK() OVER (ORDER BY total_revenue_30d DESC) AS revenue_rank,
    RANK() OVER (ORDER BY total_orders_30d DESC) AS order_volume_rank,
    RANK() OVER (ORDER BY avg_order_value_30d DESC) AS aov_rank,
    RANK() OVER (ORDER BY avg_customer_rating_30d DESC) AS rating_rank,
    RANK() OVER (ORDER BY avg_delivery_time_30d ASC) AS delivery_speed_rank,
    
    -- Performance categories
    CASE 
      WHEN total_revenue_30d >= 10000 THEN 'High Performer'
      WHEN total_revenue_30d >= 5000 THEN 'Medium Performer'
      WHEN total_revenue_30d >= 1000 THEN 'Low Performer'
      ELSE 'Struggling'
    END AS performance_category,
    
    -- Growth indicators
    CASE 
      WHEN total_orders_30d > 100 AND avg_customer_rating_30d >= 4.0 THEN 'Growth Ready'
      WHEN total_orders_30d > 50 AND avg_customer_rating_30d >= 3.5 THEN 'Stable'
      WHEN total_orders_30d > 20 THEN 'Needs Support'
      ELSE 'At Risk'
    END AS growth_status
    
  FROM merchant_metrics
)

SELECT
  *,
  -- Calculated metrics
  ROUND(canceled_orders_30d / NULLIF(total_orders_30d, 0) * 100, 2) AS cancellation_rate_pct,
  ROUND(late_deliveries_30d / NULLIF(completed_orders_30d, 0) * 100, 2) AS late_delivery_rate_pct,
  ROUND(positive_ratings_30d / NULLIF(total_ratings_30d, 0) * 100, 2) AS satisfaction_rate_pct,
  ROUND(total_cm_30d / NULLIF(total_revenue_30d, 0) * 100, 2) AS cm_margin_pct,
  ROUND(total_photos / NULLIF(total_menu_items, 0), 2) AS photo_coverage_ratio,
  
  -- Business health score (0-100)
  ROUND(
    (CASE WHEN total_orders_30d >= 100 THEN 25 ELSE total_orders_30d / 4 END) +
    (CASE WHEN avg_customer_rating_30d >= 4.0 THEN 25 ELSE avg_customer_rating_30d * 6.25 END) +
    (CASE WHEN avg_delivery_time_30d <= 30 THEN 25 ELSE GREATEST(0, 25 - (avg_delivery_time_30d - 30) * 0.5) END) +
    (CASE WHEN cm_margin_pct >= 20 THEN 25 ELSE cm_margin_pct * 1.25 END)
  , 0) AS business_health_score
  
FROM merchant_rankings
WHERE is_active = TRUE;
