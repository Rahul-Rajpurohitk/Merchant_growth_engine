-- =====================================================
-- MERCHANT COMPETITIVE INTELLIGENCE
-- =====================================================
-- Competitive analysis for merchant market positioning
-- Market share, pricing strategy, and competitive insights

CREATE OR REPLACE VIEW MERCHANT_GROWTH.ANALYTICS.V_MERCHANT_COMPETITIVE_INTELLIGENCE AS
WITH market_analysis AS (
  SELECT
    m.merchant_id,
    m.merchant_name,
    m.cuisine_type,
    m.city,
    m.state,
    m.rating as merchant_rating,
    m.is_active,
    
    -- Market Position Metrics
    COUNT(DISTINCT o.order_id) as merchant_orders,
    SUM(CASE WHEN o.canceled = FALSE THEN o.total ELSE 0 END) as merchant_revenue,
    AVG(CASE WHEN o.canceled = FALSE THEN o.total ELSE NULL END) as merchant_avg_order_value,
    COUNT(DISTINCT o.user_id) as merchant_unique_customers,
    
    -- Quality Metrics
    COUNT(CASE WHEN o.canceled = TRUE THEN 1 END) as merchant_cancellations,
    COUNT(CASE WHEN r.is_positive = TRUE THEN 1 END) as merchant_positive_orders,
    AVG(r.rating_score) as merchant_avg_rating,
    COUNT(r.rating_id) as merchant_total_ratings,
    
    -- Menu Metrics
    COUNT(DISTINCT mi.item_id) as merchant_menu_items,
    AVG(mi.price) as merchant_avg_item_price,
    COUNT(DISTINCT CASE WHEN mi.is_popular = TRUE THEN mi.item_id END) as merchant_popular_items,
    
    -- Delivery Metrics
    AVG(de.delivery_time_minutes) as merchant_avg_delivery_time,
    AVG(o.delivery_fee) as merchant_avg_delivery_fee,
    
    -- Current date for analysis
    CURRENT_DATE() as analysis_date
    
  FROM MERCHANT_GROWTH.CORE.MERCHANTS m
  LEFT JOIN MERCHANT_GROWTH.CORE.ORDERS o ON m.merchant_id = o.merchant_id
  LEFT JOIN MERCHANT_GROWTH.CORE.RATINGS r ON o.order_id = r.order_id
  LEFT JOIN MERCHANT_GROWTH.CORE.MENU_ITEMS mi ON m.merchant_id = mi.merchant_id AND mi.is_available = TRUE
  LEFT JOIN MERCHANT_GROWTH.CORE.DRIVER_EVENTS de ON o.order_id = de.order_id AND de.event_type = 'delivery'
  
  WHERE m.is_active = TRUE
  GROUP BY 1,2,3,4,5,6,7
),

market_totals AS (
  SELECT
    cuisine_type,
    city,
    state,
    
    -- Total Market Metrics
    COUNT(DISTINCT m.merchant_id) as total_merchants_in_market,
    COUNT(DISTINCT o.order_id) as total_market_orders,
    SUM(CASE WHEN o.canceled = FALSE THEN o.total ELSE 0 END) as total_market_revenue,
    AVG(CASE WHEN o.canceled = FALSE THEN o.total ELSE NULL END) as market_avg_order_value,
    COUNT(DISTINCT o.user_id) as total_market_customers,
    
    -- Market Quality Metrics
    COUNT(CASE WHEN o.canceled = TRUE THEN 1 END) as total_market_cancellations,
    COUNT(CASE WHEN r.is_positive = TRUE THEN 1 END) as total_market_positive_orders,
    AVG(r.rating_score) as market_avg_rating,
    COUNT(r.rating_id) as total_market_ratings,
    
    -- Market Menu Metrics
    COUNT(DISTINCT mi.item_id) as total_market_menu_items,
    AVG(mi.price) as market_avg_item_price,
    COUNT(DISTINCT CASE WHEN mi.is_popular = TRUE THEN mi.item_id END) as total_market_popular_items,
    
    -- Market Delivery Metrics
    AVG(de.delivery_time_minutes) as market_avg_delivery_time,
    AVG(o.delivery_fee) as market_avg_delivery_fee
    
  FROM MERCHANT_GROWTH.CORE.MERCHANTS m
  LEFT JOIN MERCHANT_GROWTH.CORE.ORDERS o ON m.merchant_id = o.merchant_id
  LEFT JOIN MERCHANT_GROWTH.CORE.RATINGS r ON o.order_id = r.order_id
  LEFT JOIN MERCHANT_GROWTH.CORE.MENU_ITEMS mi ON m.merchant_id = mi.merchant_id AND mi.is_available = TRUE
  LEFT JOIN MERCHANT_GROWTH.CORE.DRIVER_EVENTS de ON o.order_id = de.order_id AND de.event_type = 'delivery'
  
  WHERE m.is_active = TRUE
  GROUP BY 1,2,3
),

cuisine_analysis AS (
  SELECT
    cuisine_type,
    
    -- Cuisine Market Metrics
    COUNT(DISTINCT m.merchant_id) as total_cuisine_merchants,
    COUNT(DISTINCT o.order_id) as total_cuisine_orders,
    SUM(CASE WHEN o.canceled = FALSE THEN o.total ELSE 0 END) as total_cuisine_revenue,
    AVG(CASE WHEN o.canceled = FALSE THEN o.total ELSE NULL END) as cuisine_avg_order_value,
    COUNT(DISTINCT o.user_id) as total_cuisine_customers,
    
    -- Cuisine Quality Metrics
    COUNT(CASE WHEN o.canceled = TRUE THEN 1 END) as total_cuisine_cancellations,
    COUNT(CASE WHEN r.is_positive = TRUE THEN 1 END) as total_cuisine_positive_orders,
    AVG(r.rating_score) as cuisine_avg_rating,
    COUNT(r.rating_id) as total_cuisine_ratings,
    
    -- Cuisine Menu Metrics
    COUNT(DISTINCT mi.item_id) as total_cuisine_menu_items,
    AVG(mi.price) as cuisine_avg_item_price,
    COUNT(DISTINCT CASE WHEN mi.is_popular = TRUE THEN mi.item_id END) as total_cuisine_popular_items,
    
    -- Cuisine Delivery Metrics
    AVG(de.delivery_time_minutes) as cuisine_avg_delivery_time,
    AVG(o.delivery_fee) as cuisine_avg_delivery_fee
    
  FROM MERCHANT_GROWTH.CORE.MERCHANTS m
  LEFT JOIN MERCHANT_GROWTH.CORE.ORDERS o ON m.merchant_id = o.merchant_id
  LEFT JOIN MERCHANT_GROWTH.CORE.RATINGS r ON o.order_id = r.order_id
  LEFT JOIN MERCHANT_GROWTH.CORE.MENU_ITEMS mi ON m.merchant_id = mi.merchant_id AND mi.is_available = TRUE
  LEFT JOIN MERCHANT_GROWTH.CORE.DRIVER_EVENTS de ON o.order_id = de.order_id AND de.event_type = 'delivery'
  
  WHERE m.is_active = TRUE
  GROUP BY 1
),

competitive_analysis AS (
  SELECT
    ma.*,
    mt.total_merchants_in_market,
    mt.total_market_orders,
    mt.total_market_revenue,
    mt.market_avg_order_value,
    mt.total_market_customers,
    mt.total_market_cancellations,
    mt.total_market_positive_orders,
    mt.market_avg_rating,
    mt.total_market_ratings,
    mt.total_market_menu_items,
    mt.market_avg_item_price,
    mt.total_market_popular_items,
    mt.market_avg_delivery_time,
    mt.market_avg_delivery_fee,
    
    ca.total_cuisine_merchants,
    ca.total_cuisine_orders,
    ca.total_cuisine_revenue,
    ca.cuisine_avg_order_value,
    ca.total_cuisine_customers,
    ca.total_cuisine_cancellations,
    ca.total_cuisine_positive_orders,
    ca.cuisine_avg_rating,
    ca.total_cuisine_ratings,
    ca.total_cuisine_menu_items,
    ca.cuisine_avg_item_price,
    ca.total_cuisine_popular_items,
    ca.cuisine_avg_delivery_time,
    ca.cuisine_avg_delivery_fee,
    
    -- Market Share Calculations
    ROUND(merchant_orders * 100.0 / NULLIF(total_market_orders, 0), 2) as market_share_pct,
    ROUND(merchant_revenue * 100.0 / NULLIF(total_market_revenue, 0), 2) as revenue_market_share_pct,
    ROUND(merchant_unique_customers * 100.0 / NULLIF(total_market_customers, 0), 2) as customer_market_share_pct,
    
    -- Cuisine Market Share
    ROUND(merchant_orders * 100.0 / NULLIF(total_cuisine_orders, 0), 2) as cuisine_market_share_pct,
    ROUND(merchant_revenue * 100.0 / NULLIF(total_cuisine_revenue, 0), 2) as cuisine_revenue_share_pct,
    
    -- Competitive Positioning
    CASE 
      WHEN merchant_avg_order_value > market_avg_order_value * 1.1 THEN 'Premium Pricing'
      WHEN merchant_avg_order_value < market_avg_order_value * 0.9 THEN 'Value Pricing'
      ELSE 'Market Rate Pricing'
    END as pricing_strategy,
    
    CASE 
      WHEN merchant_avg_rating > market_avg_rating + 0.5 THEN 'Quality Leader'
      WHEN merchant_avg_rating < market_avg_rating - 0.5 THEN 'Quality Challenger'
      ELSE 'Quality Parity'
    END as quality_position,
    
    CASE 
      WHEN merchant_avg_delivery_time < market_avg_delivery_time - 5 THEN 'Speed Leader'
      WHEN merchant_avg_delivery_time > market_avg_delivery_time + 5 THEN 'Speed Challenger'
      ELSE 'Speed Parity'
    END as delivery_position,
    
    -- Performance vs Market
    ROUND((merchant_avg_order_value - market_avg_order_value) / NULLIF(market_avg_order_value, 0) * 100, 2) as aov_vs_market_pct,
    ROUND((merchant_avg_rating - market_avg_rating) / NULLIF(market_avg_rating, 0) * 100, 2) as rating_vs_market_pct,
    ROUND((merchant_avg_delivery_time - market_avg_delivery_time) / NULLIF(market_avg_delivery_time, 0) * 100, 2) as delivery_vs_market_pct,
    
    -- Performance vs Cuisine
    ROUND((merchant_avg_order_value - cuisine_avg_order_value) / NULLIF(cuisine_avg_order_value, 0) * 100, 2) as aov_vs_cuisine_pct,
    ROUND((merchant_avg_rating - cuisine_avg_rating) / NULLIF(cuisine_avg_rating, 0) * 100, 2) as rating_vs_cuisine_pct,
    ROUND((merchant_avg_delivery_time - cuisine_avg_delivery_time) / NULLIF(cuisine_avg_delivery_time, 0) * 100, 2) as delivery_vs_cuisine_pct,
    
    -- Market Rank
    RANK() OVER (PARTITION BY ma.city, ma.state ORDER BY merchant_revenue DESC) as revenue_rank_in_market,
    RANK() OVER (PARTITION BY ma.city, ma.state ORDER BY merchant_avg_rating DESC) as rating_rank_in_market,
    RANK() OVER (PARTITION BY ma.city, ma.state ORDER BY merchant_avg_delivery_time ASC) as delivery_rank_in_market,
    
    -- Cuisine Rank
    RANK() OVER (PARTITION BY ma.cuisine_type ORDER BY merchant_revenue DESC) as revenue_rank_in_cuisine,
    RANK() OVER (PARTITION BY ma.cuisine_type ORDER BY merchant_avg_rating DESC) as rating_rank_in_cuisine,
    RANK() OVER (PARTITION BY ma.cuisine_type ORDER BY merchant_avg_delivery_time ASC) as delivery_rank_in_cuisine,
    
    -- Competitive Status
    CASE 
      WHEN market_share_pct >= 20 THEN 'Market Leader'
      WHEN market_share_pct >= 10 THEN 'Strong Competitor'
      WHEN market_share_pct >= 5 THEN 'Established Player'
      WHEN market_share_pct >= 1 THEN 'Emerging Player'
      ELSE 'Niche Player'
    END as market_position,
    
    -- Competitive Advantages
    CASE 
      WHEN merchant_avg_rating > market_avg_rating + 0.5 AND merchant_avg_delivery_time < market_avg_delivery_time - 5 THEN 'Quality & Speed Leader'
      WHEN merchant_avg_rating > market_avg_rating + 0.5 THEN 'Quality Leader'
      WHEN merchant_avg_delivery_time < market_avg_delivery_time - 5 THEN 'Speed Leader'
      WHEN merchant_avg_order_value > market_avg_order_value * 1.1 THEN 'Premium Positioning'
      WHEN merchant_avg_order_value < market_avg_order_value * 0.9 THEN 'Value Positioning'
      ELSE 'Balanced Positioning'
    END as competitive_advantage,
    
    -- Market Opportunity
    CASE 
      WHEN market_share_pct < 5 AND merchant_avg_rating > market_avg_rating THEN 'High Growth Potential'
      WHEN market_share_pct < 10 AND merchant_avg_rating >= market_avg_rating THEN 'Growth Opportunity'
      WHEN market_share_pct >= 10 AND merchant_avg_rating > market_avg_rating THEN 'Defend Position'
      WHEN market_share_pct >= 10 AND merchant_avg_rating < market_avg_rating THEN 'Improve Quality'
      ELSE 'Maintain Position'
    END as market_opportunity,
    
    -- Competitive Recommendations
    CASE 
      WHEN market_share_pct < 5 THEN 'Increase marketing, improve visibility'
      WHEN merchant_avg_rating < market_avg_rating THEN 'Focus on quality improvement'
      WHEN merchant_avg_delivery_time > market_avg_delivery_time THEN 'Optimize delivery operations'
      WHEN merchant_avg_order_value < market_avg_order_value THEN 'Consider premium menu items'
      WHEN merchant_avg_order_value > market_avg_order_value * 1.2 THEN 'Review pricing strategy'
      ELSE 'Maintain competitive advantages'
    END as competitive_recommendation
    
  FROM market_analysis ma
  LEFT JOIN market_totals mt ON ma.cuisine_type = mt.cuisine_type AND ma.city = mt.city AND ma.state = mt.state
  LEFT JOIN cuisine_analysis ca ON ma.cuisine_type = ca.cuisine_type
)

SELECT
  merchant_id,
  merchant_name,
  cuisine_type,
  city,
  state,
  merchant_rating,
  is_active,
  
  -- Merchant Performance
  merchant_orders,
  merchant_revenue,
  merchant_avg_order_value,
  merchant_unique_customers,
  merchant_cancellations,
  merchant_positive_orders,
  merchant_avg_rating,
  merchant_total_ratings,
  merchant_menu_items,
  merchant_avg_item_price,
  merchant_popular_items,
  merchant_avg_delivery_time,
  merchant_avg_delivery_fee,
  
  -- Market Context
  total_merchants_in_market,
  total_market_orders,
  total_market_revenue,
  market_avg_order_value,
  total_market_customers,
  market_avg_rating,
  market_avg_delivery_time,
  market_avg_delivery_fee,
  
  -- Cuisine Context
  total_cuisine_merchants,
  total_cuisine_orders,
  total_cuisine_revenue,
  cuisine_avg_order_value,
  total_cuisine_customers,
  cuisine_avg_rating,
  cuisine_avg_delivery_time,
  cuisine_avg_delivery_fee,
  
  -- Market Share
  market_share_pct,
  revenue_market_share_pct,
  customer_market_share_pct,
  cuisine_market_share_pct,
  cuisine_revenue_share_pct,
  
  -- Competitive Positioning
  pricing_strategy,
  quality_position,
  delivery_position,
  market_position,
  competitive_advantage,
  market_opportunity,
  
  -- Performance Comparisons
  aov_vs_market_pct,
  rating_vs_market_pct,
  delivery_vs_market_pct,
  aov_vs_cuisine_pct,
  rating_vs_cuisine_pct,
  delivery_vs_cuisine_pct,
  
  -- Rankings
  revenue_rank_in_market,
  rating_rank_in_market,
  delivery_rank_in_market,
  revenue_rank_in_cuisine,
  rating_rank_in_cuisine,
  delivery_rank_in_cuisine,
  
  -- Recommendations
  competitive_recommendation,
  
  -- Analysis Date
  analysis_date
  
FROM competitive_analysis
ORDER BY market_share_pct DESC, merchant_revenue DESC;
