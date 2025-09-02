CREATE OR REPLACE VIEW merchant_growth.analytics.v_revenue_analytics AS
WITH revenue_metrics AS (
  SELECT
    -- Time dimensions
    DATE_TRUNC('day', o.order_ts) AS order_date,
    DATE_TRUNC('week', o.order_ts) AS order_week,
    DATE_TRUNC('month', o.order_ts) AS order_month,
    HOUR(o.order_ts) AS order_hour,
    DAYOFWEEK(o.order_ts) AS order_day_of_week,
    
    -- Business dimensions
    o.merchant_id,
    m.merchant_name,
    m.cuisine_type,
    m.city AS merchant_city,
    o.zone_id,
    dz.zone_name,
    
    -- Revenue metrics
    COUNT(DISTINCT o.order_id) AS total_orders,
    COUNT(DISTINCT CASE WHEN o.canceled = FALSE THEN o.order_id END) AS completed_orders,
    COUNT(DISTINCT CASE WHEN o.canceled = TRUE THEN o.order_id END) AS canceled_orders,
    
    -- Financial metrics
    SUM(CASE WHEN o.canceled = FALSE THEN o.subtotal ELSE 0 END) AS gross_revenue,
    SUM(CASE WHEN o.canceled = FALSE THEN o.discount ELSE 0 END) AS total_discounts,
    SUM(CASE WHEN o.canceled = FALSE THEN o.delivery_fee ELSE 0 END) AS total_delivery_fees,
    SUM(CASE WHEN o.canceled = FALSE THEN o.tax ELSE 0 END) AS total_taxes,
    SUM(CASE WHEN o.canceled = FALSE THEN o.total ELSE 0 END) AS net_revenue,
    SUM(CASE WHEN o.canceled = FALSE THEN o.cm_value ELSE 0 END) AS total_cm,
    
    -- Customer metrics
    COUNT(DISTINCT o.user_id) AS unique_customers,
    
    -- Average metrics
    AVG(CASE WHEN o.canceled = FALSE THEN o.total ELSE NULL END) AS avg_order_value,
    AVG(CASE WHEN o.canceled = FALSE THEN o.cm_value ELSE NULL END) AS avg_cm_per_order,
    
    -- Current date for analysis
    CURRENT_DATE() AS analysis_date
    
  FROM merchant_growth.core.orders o
  LEFT JOIN merchant_growth.core.merchants m ON o.merchant_id = m.merchant_id
  LEFT JOIN merchant_growth.core.delivery_zones dz ON o.zone_id = dz.zone_id
  
  GROUP BY 1,2,3,4,5,6,7,8,9,10,11
),

revenue_insights AS (
  SELECT
    *,
    -- Calculated metrics
    ROUND(canceled_orders / NULLIF(total_orders, 0) * 100, 2) AS cancellation_rate_pct,
    ROUND(total_discounts / NULLIF(gross_revenue, 0) * 100, 2) AS discount_rate_pct,
    ROUND(total_cm / NULLIF(net_revenue, 0) * 100, 2) AS cm_margin_pct,
    ROUND(total_delivery_fees / NULLIF(completed_orders, 0), 2) AS avg_delivery_fee,
    
    -- Revenue categories
    CASE 
      WHEN net_revenue >= 10000 THEN 'High Revenue'
      WHEN net_revenue >= 5000 THEN 'Medium Revenue'
      WHEN net_revenue >= 1000 THEN 'Low Revenue'
      ELSE 'Minimal Revenue'
    END AS revenue_category,
    
    -- Performance indicators
    CASE 
      WHEN cm_margin_pct >= 25 THEN 'Excellent Margin'
      WHEN cm_margin_pct >= 20 THEN 'Good Margin'
      WHEN cm_margin_pct >= 15 THEN 'Acceptable Margin'
      ELSE 'Low Margin'
    END AS margin_performance,
    
    -- Time-based insights
    CASE 
      WHEN order_hour BETWEEN 6 AND 11 THEN 'Breakfast'
      WHEN order_hour BETWEEN 11 AND 16 THEN 'Lunch'
      WHEN order_hour BETWEEN 16 AND 21 THEN 'Dinner'
      ELSE 'Late Night'
    END AS meal_period,
    
    -- Day performance
    CASE 
      WHEN order_day_of_week IN (6,7) THEN 'Weekend'
      ELSE 'Weekday'
    END AS day_type
    
  FROM revenue_metrics
)

SELECT
  *,
  -- Business health score (0-100)
  ROUND(
    (CASE WHEN cm_margin_pct >= 20 THEN 25 ELSE cm_margin_pct * 1.25 END) +
    (CASE WHEN cancellation_rate_pct <= 5 THEN 25 ELSE GREATEST(0, 25 - (cancellation_rate_pct - 5) * 2.5) END) +
    (CASE WHEN avg_order_value >= 30 THEN 25 ELSE avg_order_value * 0.83 END) +
    (CASE WHEN unique_customers >= 100 THEN 25 ELSE unique_customers * 0.25 END)
  , 0) AS business_health_score,
  
  -- Growth indicators
  CASE 
    WHEN cm_margin_pct >= 20 AND cancellation_rate_pct <= 5 THEN 'High Growth Potential'
    WHEN cm_margin_pct >= 15 AND cancellation_rate_pct <= 10 THEN 'Growth Potential'
    WHEN cm_margin_pct < 10 OR cancellation_rate_pct > 15 THEN 'Needs Optimization'
    ELSE 'Stable'
  END AS growth_indicator,
  
  -- Revenue efficiency
  CASE 
    WHEN cm_margin_pct >= 20 AND avg_order_value >= 25 THEN 'Highly Efficient'
    WHEN cm_margin_pct >= 15 AND avg_order_value >= 20 THEN 'Efficient'
    WHEN cm_margin_pct >= 10 AND avg_order_value >= 15 THEN 'Moderately Efficient'
    ELSE 'Inefficient'
  END AS revenue_efficiency
  
FROM revenue_insights;
