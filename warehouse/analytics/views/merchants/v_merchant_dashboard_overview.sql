-- =====================================================
-- MERCHANT DASHBOARD OVERVIEW
-- =====================================================
-- Comprehensive merchant performance dashboard with key KPIs
-- Designed for merchant decision-making and growth optimization

CREATE OR REPLACE VIEW MERCHANT_GROWTH.ANALYTICS.V_MERCHANT_DASHBOARD_OVERVIEW AS
WITH merchant_performance AS (
  SELECT
    m.merchant_id,
    m.merchant_name,
    m.cuisine_type,
    m.city,
    m.state,
    m.rating as merchant_rating,
    m.is_active,
    m.created_at as merchant_since,
    
    -- Current Period Metrics (Last 30 Days)
    COUNT(DISTINCT CASE WHEN o.order_ts >= DATEADD('day', -30, CURRENT_DATE()) THEN o.order_id END) as orders_30d,
    SUM(CASE WHEN o.order_ts >= DATEADD('day', -30, CURRENT_DATE()) AND o.canceled = FALSE THEN o.total ELSE 0 END) as revenue_30d,
    AVG(CASE WHEN o.order_ts >= DATEADD('day', -30, CURRENT_DATE()) AND o.canceled = FALSE THEN o.total ELSE NULL END) as avg_order_value_30d,
    COUNT(DISTINCT CASE WHEN o.order_ts >= DATEADD('day', -30, CURRENT_DATE()) THEN o.user_id END) as unique_customers_30d,
    
    -- Previous Period Metrics (30-60 Days Ago) for Growth Calculation
    COUNT(DISTINCT CASE WHEN o.order_ts BETWEEN DATEADD('day', -60, CURRENT_DATE()) AND DATEADD('day', -31, CURRENT_DATE()) THEN o.order_id END) as orders_prev_30d,
    SUM(CASE WHEN o.order_ts BETWEEN DATEADD('day', -60, CURRENT_DATE()) AND DATEADD('day', -31, CURRENT_DATE()) AND o.canceled = FALSE THEN o.total ELSE 0 END) as revenue_prev_30d,
    AVG(CASE WHEN o.order_ts BETWEEN DATEADD('day', -60, CURRENT_DATE()) AND DATEADD('day', -31, CURRENT_DATE()) AND o.canceled = FALSE THEN o.total ELSE NULL END) as avg_order_value_prev_30d,
    COUNT(DISTINCT CASE WHEN o.order_ts BETWEEN DATEADD('day', -60, CURRENT_DATE()) AND DATEADD('day', -31, CURRENT_DATE()) THEN o.user_id END) as unique_customers_prev_30d,
    
    -- All Time Metrics
    COUNT(DISTINCT o.order_id) as total_orders_all_time,
    SUM(CASE WHEN o.canceled = FALSE THEN o.total ELSE 0 END) as total_revenue_all_time,
    AVG(CASE WHEN o.canceled = FALSE THEN o.total ELSE NULL END) as avg_order_value_all_time,
    COUNT(DISTINCT o.user_id) as total_unique_customers,
    
    -- Quality Metrics
    COUNT(CASE WHEN o.canceled = TRUE THEN 1 END) as total_cancellations,
    COUNT(CASE WHEN r.is_positive = TRUE THEN 1 END) as positive_orders,
    COUNT(CASE WHEN rf.reason = 'late_delivery' THEN 1 END) as sla_violations,
    
    -- Menu Metrics
    COUNT(DISTINCT mi.item_id) as total_menu_items,
    COUNT(DISTINCT CASE WHEN mi.is_popular = TRUE THEN mi.item_id END) as popular_items,
    COUNT(DISTINCT ma.asset_id) as total_photos,
    
    -- Rating Metrics
    AVG(r.rating_score) as avg_customer_rating,
    COUNT(r.rating_id) as total_ratings,
    COUNT(CASE WHEN r.is_positive = TRUE THEN 1 END) as positive_ratings,
    
    -- Business Hours
    COUNT(DISTINCT bh.day_of_week) as days_open_per_week,
    
    -- Current date for analysis
    CURRENT_DATE() as analysis_date
    
  FROM MERCHANT_GROWTH.CORE.MERCHANTS m
  LEFT JOIN MERCHANT_GROWTH.CORE.ORDERS o ON m.merchant_id = o.merchant_id
  LEFT JOIN MERCHANT_GROWTH.CORE.MENU_ITEMS mi ON m.merchant_id = mi.merchant_id AND mi.is_available = TRUE
  LEFT JOIN MERCHANT_GROWTH.CORE.MENU_ASSETS ma ON mi.item_id = ma.item_id AND ma.is_active = TRUE
  LEFT JOIN MERCHANT_GROWTH.CORE.RATINGS r ON m.merchant_id = r.merchant_id
  LEFT JOIN MERCHANT_GROWTH.CORE.BUSINESS_HOURS bh ON m.merchant_id = bh.merchant_id AND bh.is_open = TRUE
  LEFT JOIN MERCHANT_GROWTH.CORE.REFUNDS rf ON o.order_id = rf.order_id
  
  GROUP BY 1,2,3,4,5,6,7,8
),

merchant_rankings AS (
  SELECT
    *,
    -- Growth Calculations
    CASE 
      WHEN orders_prev_30d > 0 THEN ROUND((orders_30d - orders_prev_30d) * 100.0 / orders_prev_30d, 2)
      ELSE NULL 
    END as order_growth_pct,
    
    CASE 
      WHEN revenue_prev_30d > 0 THEN ROUND((revenue_30d - revenue_prev_30d) * 100.0 / revenue_prev_30d, 2)
      ELSE NULL 
    END as revenue_growth_pct,
    
    CASE 
      WHEN unique_customers_prev_30d > 0 THEN ROUND((unique_customers_30d - unique_customers_prev_30d) * 100.0 / unique_customers_prev_30d, 2)
      ELSE NULL 
    END as customer_growth_pct,
    
    -- Quality Metrics
    ROUND(total_cancellations * 100.0 / NULLIF(total_orders_all_time, 0), 2) as cancellation_rate_pct,
    ROUND(positive_orders * 100.0 / NULLIF(total_orders_all_time, 0), 2) as satisfaction_rate_pct,
    ROUND(sla_violations * 100.0 / NULLIF(total_orders_all_time, 0), 2) as sla_violation_rate_pct,
    ROUND(positive_ratings * 100.0 / NULLIF(total_ratings, 0), 2) as rating_satisfaction_pct,
    
    -- Menu Quality
    ROUND(total_photos * 100.0 / NULLIF(total_menu_items, 0), 2) as photo_coverage_pct,
    ROUND(popular_items * 100.0 / NULLIF(total_menu_items, 0), 2) as popular_item_ratio_pct,
    
    -- Performance Rankings
    RANK() OVER (ORDER BY revenue_30d DESC) as revenue_rank,
    RANK() OVER (ORDER BY orders_30d DESC) as order_volume_rank,
    RANK() OVER (ORDER BY avg_order_value_30d DESC) as aov_rank,
    RANK() OVER (ORDER BY avg_customer_rating DESC) as rating_rank,
    RANK() OVER (ORDER BY unique_customers_30d DESC) as customer_rank,
    
    -- Performance Categories
    CASE 
      WHEN revenue_30d >= 10000 THEN 'High Performer'
      WHEN revenue_30d >= 5000 THEN 'Medium Performer'
      WHEN revenue_30d >= 1000 THEN 'Low Performer'
      ELSE 'Struggling'
    END as performance_category,
    
    -- Growth Status
    CASE 
      WHEN order_growth_pct > 20 AND revenue_growth_pct > 20 THEN 'High Growth'
      WHEN order_growth_pct > 10 AND revenue_growth_pct > 10 THEN 'Growing'
      WHEN order_growth_pct > 0 AND revenue_growth_pct > 0 THEN 'Stable'
      WHEN order_growth_pct < -10 OR revenue_growth_pct < -10 THEN 'Declining'
      ELSE 'Stagnant'
    END as growth_status,
    
    -- Business Health Score (0-100)
    CASE 
      WHEN total_orders_all_time = 0 THEN 0
      ELSE 
        -- Revenue Performance (30 points)
        CASE 
          WHEN revenue_30d >= 10000 THEN 30
          WHEN revenue_30d >= 5000 THEN 25
          WHEN revenue_30d >= 1000 THEN 20
          ELSE 10
        END +
        -- Customer Satisfaction (25 points)
        CASE 
          WHEN satisfaction_rate_pct >= 90 THEN 25
          WHEN satisfaction_rate_pct >= 80 THEN 20
          WHEN satisfaction_rate_pct >= 70 THEN 15
          ELSE 10
        END +
        -- Operational Quality (25 points)
        CASE 
          WHEN cancellation_rate_pct <= 5 AND sla_violation_rate_pct <= 5 THEN 25
          WHEN cancellation_rate_pct <= 10 AND sla_violation_rate_pct <= 10 THEN 20
          WHEN cancellation_rate_pct <= 15 AND sla_violation_rate_pct <= 15 THEN 15
          ELSE 10
        END +
        -- Menu Quality (20 points)
        CASE 
          WHEN photo_coverage_pct >= 80 AND popular_item_ratio_pct >= 30 THEN 20
          WHEN photo_coverage_pct >= 60 AND popular_item_ratio_pct >= 20 THEN 15
          WHEN photo_coverage_pct >= 40 AND popular_item_ratio_pct >= 10 THEN 10
          ELSE 5
        END
    END as business_health_score,
    
    -- Action Items
    CASE 
      WHEN photo_coverage_pct < 50 THEN 'Improve menu photos'
      WHEN cancellation_rate_pct > 10 THEN 'Reduce cancellations'
      WHEN sla_violation_rate_pct > 10 THEN 'Improve delivery times'
      WHEN satisfaction_rate_pct < 80 THEN 'Enhance customer satisfaction'
      WHEN revenue_30d < 1000 THEN 'Increase marketing efforts'
      WHEN popular_item_ratio_pct < 20 THEN 'Optimize menu items'
      ELSE 'Maintain current performance'
    END as primary_action_item,
    
    -- Growth Opportunities
    CASE 
      WHEN avg_order_value_30d < 15 THEN 'Increase order value'
      WHEN unique_customers_30d < 50 THEN 'Acquire new customers'
      WHEN days_open_per_week < 7 THEN 'Extend business hours'
      WHEN total_menu_items < 20 THEN 'Expand menu offerings'
      WHEN avg_customer_rating < 4.0 THEN 'Improve service quality'
      ELSE 'Optimize existing operations'
    END as growth_opportunity
    
  FROM merchant_performance
)

SELECT
  merchant_id,
  merchant_name,
  cuisine_type,
  city,
  state,
  merchant_rating,
  is_active,
  merchant_since,
  
  -- Current Performance
  orders_30d,
  revenue_30d,
  avg_order_value_30d,
  unique_customers_30d,
  
  -- Growth Metrics
  order_growth_pct,
  revenue_growth_pct,
  customer_growth_pct,
  
  -- All Time Metrics
  total_orders_all_time,
  total_revenue_all_time,
  avg_order_value_all_time,
  total_unique_customers,
  
  -- Quality Metrics
  cancellation_rate_pct,
  satisfaction_rate_pct,
  sla_violation_rate_pct,
  avg_customer_rating,
  rating_satisfaction_pct,
  
  -- Menu Metrics
  total_menu_items,
  popular_items,
  total_photos,
  photo_coverage_pct,
  popular_item_ratio_pct,
  
  -- Operational Metrics
  days_open_per_week,
  
  -- Rankings
  revenue_rank,
  order_volume_rank,
  aov_rank,
  rating_rank,
  customer_rank,
  
  -- Categories
  performance_category,
  growth_status,
  business_health_score,
  
  -- Action Items
  primary_action_item,
  growth_opportunity,
  
  -- Analysis Date
  analysis_date
  
FROM merchant_rankings
WHERE is_active = TRUE
ORDER BY business_health_score DESC, revenue_30d DESC;
