-- =====================================================
-- MERCHANT MENU OPTIMIZATION
-- =====================================================
-- Menu performance analytics for merchant optimization
-- Item popularity, pricing analysis, and menu engineering insights

CREATE OR REPLACE VIEW MERCHANT_GROWTH.ANALYTICS.V_MERCHANT_MENU_OPTIMIZATION AS
WITH menu_performance AS (
  SELECT
    m.merchant_id,
    m.merchant_name,
    m.cuisine_type,
    mi.item_id,
    mi.item_name,
    mi.description,
    mi.category,
    mi.price,
    mi.is_available,
    mi.is_popular,
    mi.calories,
    mi.allergens,
    CASE WHEN ma.asset_id IS NOT NULL THEN TRUE ELSE FALSE END as has_photo,
    ptm.avg_delivery_time as prep_time_minutes,  -- Using delivery time as proxy
    mi.created_at as item_created_at,
    
    -- Order Performance
    COUNT(DISTINCT oi.order_id) as times_ordered,
    SUM(oi.qty) as total_quantity_sold,
    AVG(oi.qty) as avg_quantity_per_order,
    SUM(oi.qty * oi.price) as total_revenue_generated,
    AVG(oi.price) as avg_price_paid,
    
    -- Customer Engagement
    COUNT(DISTINCT o.user_id) as unique_customers_ordered,
    COUNT(DISTINCT o.order_id) as total_orders_with_item,
    
    -- Rating Performance
    COUNT(r.rating_id) as total_ratings,
    AVG(r.rating_score) as avg_rating,
    COUNT(CASE WHEN r.is_positive = TRUE THEN 1 END) as positive_ratings,
    
    -- Photo Performance
    COUNT(DISTINCT ma.asset_id) as total_assets,
    COUNT(DISTINCT CASE WHEN ma.is_primary = TRUE THEN ma.asset_id END) as primary_photos,
    
    -- Time Analysis
    MIN(o.order_ts) as first_ordered_date,
    MAX(o.order_ts) as last_ordered_date,
    DATEDIFF('day', MIN(o.order_ts), MAX(o.order_ts)) as item_lifetime_days,
    
    -- Recent Performance
    COUNT(DISTINCT CASE WHEN o.order_ts >= DATEADD('day', -7, CURRENT_DATE()) THEN oi.order_id END) as orders_7d,
    COUNT(DISTINCT CASE WHEN o.order_ts >= DATEADD('day', -30, CURRENT_DATE()) THEN oi.order_id END) as orders_30d,
    COUNT(DISTINCT CASE WHEN o.order_ts >= DATEADD('day', -90, CURRENT_DATE()) THEN oi.order_id END) as orders_90d,
    
    -- Current date for analysis
    CURRENT_DATE() as analysis_date
    
  FROM MERCHANT_GROWTH.CORE.MERCHANTS m
  INNER JOIN MERCHANT_GROWTH.CORE.MENU_ITEMS mi ON m.merchant_id = mi.merchant_id
  LEFT JOIN MERCHANT_GROWTH.CORE.ORDER_ITEMS oi ON mi.item_id = oi.item_id
  LEFT JOIN MERCHANT_GROWTH.CORE.ORDERS o ON oi.order_id = o.order_id AND o.canceled = FALSE
  LEFT JOIN MERCHANT_GROWTH.CORE.RATINGS r ON o.order_id = r.order_id
  LEFT JOIN MERCHANT_GROWTH.CORE.MENU_ASSETS ma ON mi.item_id = ma.item_id AND ma.is_active = TRUE
  LEFT JOIN MERCHANT_GROWTH.ANALYTICS.V_PREP_TIME_METRICS ptm ON m.merchant_id = ptm.merchant_id AND DATE_TRUNC('day', o.order_ts) = ptm.dt
  
  WHERE m.is_active = TRUE AND mi.is_available = TRUE
  GROUP BY 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
),

menu_analytics AS (
  SELECT
    *,
    -- Conversion Rate
    ROUND(times_ordered * 100.0 / NULLIF(total_orders_with_item, 0), 2) as conversion_rate_pct,
    
    -- Revenue Performance
    ROUND(total_revenue_generated / NULLIF(times_ordered, 0), 2) as revenue_per_order,
    ROUND(total_revenue_generated / NULLIF(total_quantity_sold, 0), 2) as revenue_per_unit,
    
    -- Popularity Metrics
    CASE 
      WHEN times_ordered >= 100 THEN 'Very Popular'
      WHEN times_ordered >= 50 THEN 'Popular'
      WHEN times_ordered >= 20 THEN 'Moderately Popular'
      WHEN times_ordered >= 5 THEN 'Less Popular'
      ELSE 'Unpopular'
    END as popularity_level,
    
    -- Profitability Analysis
    CASE 
      WHEN total_revenue_generated >= 1000 THEN 'High Revenue'
      WHEN total_revenue_generated >= 500 THEN 'Medium Revenue'
      WHEN total_revenue_generated >= 100 THEN 'Low Revenue'
      ELSE 'Minimal Revenue'
    END as revenue_category,
    
    -- Rating Performance
    CASE 
      WHEN avg_rating >= 4.5 THEN 'Excellent'
      WHEN avg_rating >= 4.0 THEN 'Good'
      WHEN avg_rating >= 3.5 THEN 'Average'
      WHEN avg_rating >= 3.0 THEN 'Below Average'
      ELSE 'Poor'
    END as rating_performance,
    
    -- Photo Quality
    CASE 
      WHEN has_photo = TRUE AND total_assets >= 3 THEN 'Excellent'
      WHEN has_photo = TRUE AND total_assets >= 1 THEN 'Good'
      WHEN has_photo = TRUE THEN 'Basic'
      ELSE 'No Photos'
    END as photo_quality,
    
    -- Menu Engineering Categories
    CASE 
      WHEN times_ordered >= 50 AND total_revenue_generated >= 500 THEN 'Star'
      WHEN times_ordered >= 20 AND total_revenue_generated >= 200 THEN 'Cash Cow'
      WHEN times_ordered < 10 AND total_revenue_generated < 100 THEN 'Dog'
      ELSE 'Question Mark'
    END as menu_engineering_category,
    
    -- Performance Score (0-100)
    CASE 
      WHEN times_ordered = 0 THEN 0
      ELSE 
        -- Popularity (30 points)
        CASE 
          WHEN times_ordered >= 100 THEN 30
          WHEN times_ordered >= 50 THEN 25
          WHEN times_ordered >= 20 THEN 20
          WHEN times_ordered >= 5 THEN 15
          ELSE 10
        END +
        -- Revenue (30 points)
        CASE 
          WHEN total_revenue_generated >= 1000 THEN 30
          WHEN total_revenue_generated >= 500 THEN 25
          WHEN total_revenue_generated >= 200 THEN 20
          WHEN total_revenue_generated >= 100 THEN 15
          ELSE 10
        END +
        -- Rating (20 points)
        CASE 
          WHEN avg_rating >= 4.5 THEN 20
          WHEN avg_rating >= 4.0 THEN 17
          WHEN avg_rating >= 3.5 THEN 14
          WHEN avg_rating >= 3.0 THEN 11
          ELSE 8
        END +
        -- Photo Quality (20 points)
        CASE 
          WHEN photo_quality = 'Excellent' THEN 20
          WHEN photo_quality = 'Good' THEN 15
          WHEN photo_quality = 'Basic' THEN 10
          ELSE 5
        END
    END as performance_score,
    
    -- Trend Analysis
    CASE 
      WHEN orders_7d > 0 AND orders_30d > 0 THEN ROUND((orders_7d * 4.0 / orders_30d) * 100, 2)
      ELSE NULL 
    END as weekly_trend_pct,
    
    -- Optimization Recommendations
    CASE 
      WHEN menu_engineering_category = 'Star' THEN 'Maintain, consider premium pricing'
      WHEN menu_engineering_category = 'Cash Cow' THEN 'Optimize pricing, increase visibility'
      WHEN menu_engineering_category = 'Dog' THEN 'Consider removal or major revamp'
      WHEN menu_engineering_category = 'Question Mark' THEN 'Test different strategies'
      ELSE 'Monitor performance'
    END as optimization_recommendation,
    
    -- Pricing Analysis
    CASE 
      WHEN avg_price_paid > price * 1.1 THEN 'Underpriced - Consider price increase'
      WHEN avg_price_paid < price * 0.9 THEN 'Overpriced - Consider price decrease'
      ELSE 'Priced appropriately'
    END as pricing_analysis,
    
    -- Inventory Insights
    CASE 
      WHEN total_quantity_sold > 0 THEN ROUND(total_quantity_sold / NULLIF(item_lifetime_days, 0), 2)
      ELSE 0 
    END as avg_daily_demand,
    
    -- Customer Appeal
    CASE 
      WHEN unique_customers_ordered >= 50 THEN 'Broad Appeal'
      WHEN unique_customers_ordered >= 20 THEN 'Moderate Appeal'
      WHEN unique_customers_ordered >= 5 THEN 'Limited Appeal'
      ELSE 'Niche Item'
    END as customer_appeal,
    
    -- Seasonal Performance
    CASE 
      WHEN orders_7d > orders_30d / 4 * 1.2 THEN 'Trending Up'
      WHEN orders_7d < orders_30d / 4 * 0.8 THEN 'Trending Down'
      ELSE 'Stable'
    END as trend_direction
    
  FROM menu_performance
),

category_performance AS (
  SELECT
    merchant_id,
    merchant_name,
    category,
    COUNT(DISTINCT item_id) as total_items_in_category,
    COUNT(DISTINCT CASE WHEN is_popular = TRUE THEN item_id END) as popular_items_in_category,
    SUM(times_ordered) as total_category_orders,
    SUM(total_revenue_generated) as total_category_revenue,
    AVG(avg_rating) as avg_category_rating,
    AVG(performance_score) as avg_category_performance,
    ROUND(popular_items_in_category * 100.0 / total_items_in_category, 2) as category_popularity_ratio
    
  FROM menu_analytics
  GROUP BY 1,2,3
)

SELECT
  ma.merchant_id,
  ma.merchant_name,
  ma.cuisine_type,
  ma.item_id,
  ma.item_name,
  ma.description,
  ma.category,
  ma.price,
  ma.is_available,
  ma.is_popular,
  ma.calories,
  ma.allergens,
  ma.has_photo,
  ma.prep_time_minutes,
  ma.item_created_at,
  
  -- Performance Metrics
  ma.times_ordered,
  ma.total_quantity_sold,
  ma.avg_quantity_per_order,
  ma.total_revenue_generated,
  ma.avg_price_paid,
  ma.revenue_per_order,
  ma.revenue_per_unit,
  
  -- Customer Metrics
  ma.unique_customers_ordered,
  ma.total_orders_with_item,
  ma.conversion_rate_pct,
  
  -- Rating Metrics
  ma.total_ratings,
  ma.avg_rating,
  ma.positive_ratings,
  
  -- Photo Metrics
  ma.total_assets,
  ma.primary_photos,
  ma.photo_quality,
  
  -- Time Metrics
  ma.first_ordered_date,
  ma.last_ordered_date,
  ma.item_lifetime_days,
  ma.avg_daily_demand,
  
  -- Recent Performance
  ma.orders_7d,
  ma.orders_30d,
  ma.orders_90d,
  ma.weekly_trend_pct,
  ma.trend_direction,
  
  -- Categories
  ma.popularity_level,
  ma.revenue_category,
  ma.rating_performance,
  ma.menu_engineering_category,
  ma.customer_appeal,
  
  -- Scores
  ma.performance_score,
  
  -- Category Context
  cp.total_items_in_category,
  cp.popular_items_in_category,
  cp.total_category_orders,
  cp.total_category_revenue,
  cp.avg_category_rating,
  cp.avg_category_performance,
  cp.category_popularity_ratio,
  
  -- Analysis
  ma.pricing_analysis,
  ma.optimization_recommendation,
  
  -- Analysis Date
  ma.analysis_date
  
FROM menu_analytics ma
LEFT JOIN category_performance cp ON ma.merchant_id = cp.merchant_id AND ma.category = cp.category
ORDER BY ma.merchant_id, ma.performance_score DESC, ma.total_revenue_generated DESC;
