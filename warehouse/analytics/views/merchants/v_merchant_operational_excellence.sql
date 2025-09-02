-- =====================================================
-- MERCHANT OPERATIONAL EXCELLENCE
-- =====================================================
-- Operational analytics for merchant efficiency optimization
-- Delivery performance, business hours, and operational insights

CREATE OR REPLACE VIEW MERCHANT_GROWTH.ANALYTICS.V_MERCHANT_OPERATIONAL_EXCELLENCE AS
WITH operational_metrics AS (
  SELECT
    m.merchant_id,
    m.merchant_name,
    m.cuisine_type,
    m.city,
    m.state,
    m.rating as merchant_rating,
    m.is_active,
    
    -- Order Volume Analysis
    COUNT(DISTINCT o.order_id) as total_orders,
    COUNT(DISTINCT CASE WHEN o.canceled = FALSE THEN o.order_id END) as completed_orders,
    COUNT(DISTINCT CASE WHEN o.canceled = TRUE THEN o.order_id END) as canceled_orders,
    
    -- Revenue Analysis
    SUM(CASE WHEN o.canceled = FALSE THEN o.total ELSE 0 END) as total_revenue,
    AVG(CASE WHEN o.canceled = FALSE THEN o.total ELSE NULL END) as avg_order_value,
    
    -- Customer Analysis
    COUNT(DISTINCT o.user_id) as unique_customers,
    COUNT(DISTINCT o.order_id) / NULLIF(COUNT(DISTINCT o.user_id), 0) as orders_per_customer,
    
    -- Delivery Performance
    AVG(de.delivery_time_minutes) as avg_delivery_time,
    COUNT(CASE WHEN de.delivery_time_minutes > 45 THEN 1 END) as late_deliveries,
    COUNT(CASE WHEN rf.reason = 'late_delivery' THEN 1 END) as sla_violations,
    AVG(de.distance_miles) as avg_delivery_distance,
    
    -- Business Hours Analysis
    COUNT(DISTINCT bh.day_of_week) as days_open_per_week,
    AVG(CASE WHEN bh.is_open = TRUE THEN 1 ELSE 0 END) as avg_open_days_ratio,
    
    -- Time-based Performance
    AVG(HOUR(o.order_ts)) as avg_order_hour,
    MODE(DAYOFWEEK(o.order_ts)) as most_common_order_day,
    MODE(HOUR(o.order_ts)) as most_common_order_hour,
    
    -- Quality Metrics
    COUNT(CASE WHEN r.is_positive = TRUE THEN 1 END) as positive_orders,
    AVG(r.rating_score) as avg_customer_rating,
    COUNT(r.rating_id) as total_ratings,
    
    -- Zone Performance
    COUNT(DISTINCT o.zone_id) as delivery_zones_served,
    AVG(o.delivery_fee) as avg_delivery_fee,
    
    -- Prep Time Analysis
    NULL as avg_prep_time,  -- Not available in current schema
    COUNT(DISTINCT mi.item_id) as total_menu_items,
    
    -- Current date for analysis
    CURRENT_DATE() as analysis_date
    
  FROM MERCHANT_GROWTH.CORE.MERCHANTS m
  LEFT JOIN MERCHANT_GROWTH.CORE.ORDERS o ON m.merchant_id = o.merchant_id
  LEFT JOIN MERCHANT_GROWTH.CORE.DRIVER_EVENTS de ON o.order_id = de.order_id AND de.event_type = 'delivery'
  LEFT JOIN MERCHANT_GROWTH.CORE.BUSINESS_HOURS bh ON m.merchant_id = bh.merchant_id
  LEFT JOIN MERCHANT_GROWTH.CORE.RATINGS r ON o.order_id = r.order_id
      LEFT JOIN MERCHANT_GROWTH.CORE.MENU_ITEMS mi ON m.merchant_id = mi.merchant_id AND mi.is_available = TRUE
  LEFT JOIN MERCHANT_GROWTH.CORE.REFUNDS rf ON o.order_id = rf.order_id

 
    
    WHERE m.is_active = TRUE
  GROUP BY 1,2,3,4,5,6,7
),

operational_analysis AS (
  SELECT
    *,
    -- Quality Metrics
    ROUND(canceled_orders * 100.0 / NULLIF(total_orders, 0), 2) as cancellation_rate_pct,
    ROUND(positive_orders * 100.0 / NULLIF(total_orders, 0), 2) as satisfaction_rate_pct,
    ROUND(late_deliveries * 100.0 / NULLIF(completed_orders, 0), 2) as late_delivery_rate_pct,
    ROUND(sla_violations * 100.0 / NULLIF(completed_orders, 0), 2) as sla_violation_rate_pct,
    
    -- Efficiency Metrics
    ROUND(avg_delivery_time / NULLIF(avg_delivery_distance, 0), 2) as delivery_efficiency_min_per_mile,
    ROUND(avg_prep_time / NULLIF(avg_order_value, 0), 2) as prep_efficiency_min_per_dollar,
    
    -- Operational Categories
    CASE 
      WHEN avg_delivery_time <= 30 THEN 'Excellent'
      WHEN avg_delivery_time <= 45 THEN 'Good'
      WHEN avg_delivery_time <= 60 THEN 'Acceptable'
      ELSE 'Poor'
    END as delivery_performance,
    
    CASE 
      WHEN cancellation_rate_pct <= 5 THEN 'Excellent'
      WHEN cancellation_rate_pct <= 10 THEN 'Good'
      WHEN cancellation_rate_pct <= 15 THEN 'Acceptable'
      ELSE 'Poor'
    END as cancellation_performance,
    
    CASE 
      WHEN satisfaction_rate_pct >= 90 THEN 'Excellent'
      WHEN satisfaction_rate_pct >= 80 THEN 'Good'
      WHEN satisfaction_rate_pct >= 70 THEN 'Acceptable'
      ELSE 'Poor'
    END as satisfaction_performance,
    
    -- Business Hours Optimization
    CASE 
      WHEN days_open_per_week >= 7 THEN 'Full Week'
      WHEN days_open_per_week >= 5 THEN 'Weekdays + Weekend'
      WHEN days_open_per_week >= 3 THEN 'Limited Days'
      ELSE 'Very Limited'
    END as business_hours_category,
    
    -- Peak Hours Analysis
    CASE 
      WHEN most_common_order_hour BETWEEN 11 AND 14 THEN 'Lunch Peak'
      WHEN most_common_order_hour BETWEEN 17 AND 20 THEN 'Dinner Peak'
      WHEN most_common_order_hour BETWEEN 6 AND 10 THEN 'Breakfast Peak'
      ELSE 'Late Night'
    END as peak_hours_category,
    
    -- Operational Health Score (0-100)
    CASE 
      WHEN total_orders = 0 THEN 0
      ELSE 
        -- Delivery Performance (30 points)
        CASE 
          WHEN avg_delivery_time <= 30 THEN 30
          WHEN avg_delivery_time <= 45 THEN 25
          WHEN avg_delivery_time <= 60 THEN 20
          ELSE 15
        END +
        -- Quality Performance (30 points)
        CASE 
          WHEN cancellation_rate_pct <= 5 AND satisfaction_rate_pct >= 90 THEN 30
          WHEN cancellation_rate_pct <= 10 AND satisfaction_rate_pct >= 80 THEN 25
          WHEN cancellation_rate_pct <= 15 AND satisfaction_rate_pct >= 70 THEN 20
          ELSE 15
        END +
        -- Business Hours (20 points)
        CASE 
          WHEN days_open_per_week >= 7 THEN 20
          WHEN days_open_per_week >= 5 THEN 17
          WHEN days_open_per_week >= 3 THEN 14
          ELSE 10
        END +
        -- Customer Satisfaction (20 points)
        CASE 
          WHEN avg_customer_rating >= 4.5 THEN 20
          WHEN avg_customer_rating >= 4.0 THEN 17
          WHEN avg_customer_rating >= 3.5 THEN 14
          WHEN avg_customer_rating >= 3.0 THEN 11
          ELSE 8
        END
    END as operational_health_score,
    
    -- Performance Rankings
    RANK() OVER (ORDER BY avg_delivery_time ASC) as delivery_speed_rank,
    RANK() OVER (ORDER BY cancellation_rate_pct ASC) as cancellation_rank,
    RANK() OVER (ORDER BY satisfaction_rate_pct DESC) as satisfaction_rank,
    RANK() OVER (ORDER BY operational_health_score DESC) as operational_rank,
    
    -- Operational Status
    CASE 
      WHEN operational_health_score >= 80 THEN 'Excellent'
      WHEN operational_health_score >= 60 THEN 'Good'
      WHEN operational_health_score >= 40 THEN 'Fair'
      ELSE 'Needs Improvement'
    END as operational_status,
    
    -- Optimization Opportunities
    CASE 
      WHEN avg_delivery_time > 45 THEN 'Optimize delivery routes and prep times'
      WHEN cancellation_rate_pct > 10 THEN 'Improve order accuracy and communication'
      WHEN satisfaction_rate_pct < 80 THEN 'Enhance food quality and service'
      WHEN days_open_per_week < 5 THEN 'Consider extending business hours'
      WHEN avg_customer_rating < 4.0 THEN 'Focus on customer experience'
      ELSE 'Maintain current operational excellence'
    END as primary_optimization_opportunity,
    
    -- Capacity Analysis
    CASE 
      WHEN orders_per_customer >= 3 THEN 'High Customer Loyalty'
      WHEN orders_per_customer >= 2 THEN 'Moderate Customer Loyalty'
      ELSE 'Low Customer Loyalty'
    END as customer_loyalty_level,
    
    -- Efficiency Insights
    CASE 
      WHEN delivery_efficiency_min_per_mile <= 2 THEN 'Highly Efficient Delivery'
      WHEN delivery_efficiency_min_per_mile <= 3 THEN 'Efficient Delivery'
      WHEN delivery_efficiency_min_per_mile <= 4 THEN 'Moderate Efficiency'
      ELSE 'Low Delivery Efficiency'
    END as delivery_efficiency_level,
    
    -- Business Hours Insights
    CASE 
      WHEN most_common_order_day = 1 OR most_common_order_day = 7 THEN 'Weekend Focused'
      WHEN most_common_order_day BETWEEN 2 AND 6 THEN 'Weekday Focused'
      ELSE 'Balanced'
    END as business_day_preference,
    
    -- Revenue Efficiency
    CASE 
      WHEN avg_order_value >= 25 THEN 'High Value Orders'
      WHEN avg_order_value >= 15 THEN 'Medium Value Orders'
      ELSE 'Low Value Orders'
    END as order_value_category,
    
    -- Zone Coverage
    CASE 
      WHEN delivery_zones_served >= 5 THEN 'Wide Coverage'
      WHEN delivery_zones_served >= 3 THEN 'Moderate Coverage'
      ELSE 'Limited Coverage'
    END as zone_coverage_level
    
  FROM operational_metrics
)

SELECT
  merchant_id,
  merchant_name,
  cuisine_type,
  city,
  state,
  merchant_rating,
  is_active,
  
  -- Volume Metrics
  total_orders,
  completed_orders,
  canceled_orders,
  cancellation_rate_pct,
  
  -- Revenue Metrics
  total_revenue,
  avg_order_value,
  order_value_category,
  
  -- Customer Metrics
  unique_customers,
  orders_per_customer,
  customer_loyalty_level,
  
  -- Delivery Performance
  avg_delivery_time,
  late_deliveries,
  late_delivery_rate_pct,
  sla_violations,
  sla_violation_rate_pct,
  avg_delivery_distance,
  delivery_efficiency_min_per_mile,
  delivery_performance,
  delivery_efficiency_level,
  
  -- Business Hours
  days_open_per_week,
  business_hours_category,
  business_day_preference,
  
  -- Time Analysis
  avg_order_hour,
  most_common_order_day,
  most_common_order_hour,
  peak_hours_category,
  
  -- Quality Metrics
  positive_orders,
  satisfaction_rate_pct,
  avg_customer_rating,
  total_ratings,
  satisfaction_performance,
  
  -- Zone Analysis
  delivery_zones_served,
  avg_delivery_fee,
  zone_coverage_level,
  
  -- Prep Analysis
  avg_prep_time,
  total_menu_items,
  prep_efficiency_min_per_dollar,
  
  -- Performance Rankings
  delivery_speed_rank,
  cancellation_rank,
  satisfaction_rank,
  operational_rank,
  
  -- Categories
  cancellation_performance,
  operational_status,
  
  -- Scores
  operational_health_score,
  
  -- Insights
  primary_optimization_opportunity,
  
  -- Analysis Date
  analysis_date
  
FROM operational_analysis
ORDER BY operational_health_score DESC, total_revenue DESC;
