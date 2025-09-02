-- =====================================================
-- MERCHANT FINANCIAL ANALYTICS
-- =====================================================
-- Comprehensive financial analytics for merchant profitability
-- Revenue analysis, cost optimization, and financial health insights

CREATE OR REPLACE VIEW MERCHANT_GROWTH.ANALYTICS.V_MERCHANT_FINANCIAL_ANALYTICS AS
WITH financial_metrics AS (
  SELECT
    m.merchant_id,
    m.merchant_name,
    m.cuisine_type,
    m.city,
    m.state,
    m.rating as merchant_rating,
    m.is_active,
    
    -- Revenue Analysis
    COUNT(DISTINCT o.order_id) as total_orders,
    SUM(CASE WHEN o.canceled = FALSE THEN o.subtotal ELSE 0 END) as gross_revenue,
    SUM(CASE WHEN o.canceled = FALSE THEN o.discount ELSE 0 END) as total_discounts,
    SUM(CASE WHEN o.canceled = FALSE THEN o.delivery_fee ELSE 0 END) as total_delivery_fees,
    SUM(CASE WHEN o.canceled = FALSE THEN o.tax ELSE 0 END) as total_taxes,
    SUM(CASE WHEN o.canceled = FALSE THEN o.total ELSE 0 END) as net_revenue,
    SUM(CASE WHEN o.canceled = FALSE THEN o.cm_value ELSE 0 END) as total_cm_revenue,
    
    -- Cost Analysis
    SUM(CASE WHEN o.canceled = FALSE THEN o.delivery_fee ELSE 0 END) as delivery_costs,
    SUM(CASE WHEN o.canceled = FALSE THEN o.discount ELSE 0 END) as promotional_costs,
    
    -- Customer Metrics
    COUNT(DISTINCT o.user_id) as unique_customers,
    COUNT(DISTINCT o.order_id) / NULLIF(COUNT(DISTINCT o.user_id), 0) as orders_per_customer,
    
    -- Time-based Revenue
    COUNT(DISTINCT CASE WHEN o.order_ts >= DATEADD('day', -7, CURRENT_DATE()) THEN o.order_id END) as orders_7d,
    SUM(CASE WHEN o.order_ts >= DATEADD('day', -7, CURRENT_DATE()) AND o.canceled = FALSE THEN o.total ELSE 0 END) as revenue_7d,
    COUNT(DISTINCT CASE WHEN o.order_ts >= DATEADD('day', -30, CURRENT_DATE()) THEN o.order_id END) as orders_30d,
    SUM(CASE WHEN o.order_ts >= DATEADD('day', -30, CURRENT_DATE()) AND o.canceled = FALSE THEN o.total ELSE 0 END) as revenue_30d,
    COUNT(DISTINCT CASE WHEN o.order_ts >= DATEADD('day', -90, CURRENT_DATE()) THEN o.order_id END) as orders_90d,
    SUM(CASE WHEN o.order_ts >= DATEADD('day', -90, CURRENT_DATE()) AND o.canceled = FALSE THEN o.total ELSE 0 END) as revenue_90d,
    
    -- Previous Periods for Growth
    COUNT(DISTINCT CASE WHEN o.order_ts BETWEEN DATEADD('day', -60, CURRENT_DATE()) AND DATEADD('day', -31, CURRENT_DATE()) THEN o.order_id END) as orders_prev_30d,
    SUM(CASE WHEN o.order_ts BETWEEN DATEADD('day', -60, CURRENT_DATE()) AND DATEADD('day', -31, CURRENT_DATE()) AND o.canceled = FALSE THEN o.total ELSE 0 END) as revenue_prev_30d,
    
    -- Menu Financial Performance
    COUNT(DISTINCT mi.item_id) as total_menu_items,
    AVG(mi.price) as avg_menu_item_price,
    SUM(oi.qty * oi.price) as menu_item_revenue,
    
    -- Zone Financial Performance
    COUNT(DISTINCT o.zone_id) as delivery_zones,
    AVG(o.delivery_fee) as avg_delivery_fee,
    SUM(o.delivery_fee) as total_delivery_fee_revenue,
    
    -- Quality Metrics
    COUNT(CASE WHEN o.canceled = TRUE THEN 1 END) as cancellations,
    COUNT(CASE WHEN r.is_positive = TRUE THEN 1 END) as positive_orders,
    AVG(r.rating_score) as avg_customer_rating,
    
    -- Current date for analysis
    CURRENT_DATE() as analysis_date
    
  FROM MERCHANT_GROWTH.CORE.MERCHANTS m
  LEFT JOIN MERCHANT_GROWTH.CORE.ORDERS o ON m.merchant_id = o.merchant_id
  LEFT JOIN MERCHANT_GROWTH.CORE.ORDER_ITEMS oi ON o.order_id = oi.order_id
  LEFT JOIN MERCHANT_GROWTH.CORE.MENU_ITEMS mi ON m.merchant_id = mi.merchant_id AND mi.is_available = TRUE
  LEFT JOIN MERCHANT_GROWTH.CORE.RATINGS r ON o.order_id = r.order_id
  
  WHERE m.is_active = TRUE
  GROUP BY 1,2,3,4,5,6,7
),

financial_analysis AS (
  SELECT
    *,
    -- Profitability Metrics
    ROUND((net_revenue - delivery_costs - promotional_costs) / NULLIF(net_revenue, 0) * 100, 2) as profit_margin_pct,
    ROUND(total_cm_revenue / NULLIF(net_revenue, 0) * 100, 2) as cm_margin_pct,
    ROUND((gross_revenue - net_revenue) / NULLIF(gross_revenue, 0) * 100, 2) as discount_rate_pct,
    
    -- Revenue Efficiency
    ROUND(net_revenue / NULLIF(total_orders, 0), 2) as revenue_per_order,
    ROUND(net_revenue / NULLIF(unique_customers, 0), 2) as revenue_per_customer,
    ROUND(menu_item_revenue / NULLIF(total_menu_items, 0), 2) as revenue_per_menu_item,
    
    -- Growth Calculations
    CASE 
      WHEN orders_prev_30d > 0 THEN ROUND((orders_30d - orders_prev_30d) * 100.0 / orders_prev_30d, 2)
      ELSE NULL 
    END as order_growth_pct,
    
    CASE 
      WHEN revenue_prev_30d > 0 THEN ROUND((revenue_30d - revenue_prev_30d) * 100.0 / revenue_prev_30d, 2)
      ELSE NULL 
    END as revenue_growth_pct,
    
    -- Financial Health Categories
    CASE 
      WHEN profit_margin_pct >= 30 THEN 'High Profitability'
      WHEN profit_margin_pct >= 20 THEN 'Good Profitability'
      WHEN profit_margin_pct >= 10 THEN 'Moderate Profitability'
      ELSE 'Low Profitability'
    END as profitability_category,
    
    CASE 
      WHEN revenue_30d >= 10000 THEN 'High Revenue'
      WHEN revenue_30d >= 5000 THEN 'Medium Revenue'
      WHEN revenue_30d >= 1000 THEN 'Low Revenue'
      ELSE 'Minimal Revenue'
    END as revenue_category,
    
    CASE 
      WHEN revenue_per_order >= 25 THEN 'High AOV'
      WHEN revenue_per_order >= 15 THEN 'Medium AOV'
      ELSE 'Low AOV'
    END as aov_category,
    
    -- Financial Performance Score (0-100)
    CASE 
      WHEN total_orders = 0 THEN 0
      ELSE 
        -- Revenue Performance (30 points)
        CASE 
          WHEN revenue_30d >= 10000 THEN 30
          WHEN revenue_30d >= 5000 THEN 25
          WHEN revenue_30d >= 1000 THEN 20
          ELSE 10
        END +
        -- Profitability (30 points)
        CASE 
          WHEN profit_margin_pct >= 25 THEN 30
          WHEN profit_margin_pct >= 15 THEN 25
          WHEN profit_margin_pct >= 5 THEN 20
          ELSE 10
        END +
        -- Growth (20 points)
        CASE 
          WHEN revenue_growth_pct > 20 THEN 20
          WHEN revenue_growth_pct > 10 THEN 15
          WHEN revenue_growth_pct > 0 THEN 10
          ELSE 5
        END +
        -- Efficiency (20 points)
        CASE 
          WHEN revenue_per_order >= 20 THEN 20
          WHEN revenue_per_order >= 15 THEN 15
          WHEN revenue_per_order >= 10 THEN 10
          ELSE 5
        END
    END as financial_health_score,
    
    -- Performance Rankings
    RANK() OVER (ORDER BY revenue_30d DESC) as revenue_rank,
    RANK() OVER (ORDER BY profit_margin_pct DESC) as profitability_rank,
    RANK() OVER (ORDER BY revenue_growth_pct DESC) as growth_rank,
    RANK() OVER (ORDER BY financial_health_score DESC) as financial_rank,
    
    -- Financial Status
    CASE 
      WHEN financial_health_score >= 80 THEN 'Excellent'
      WHEN financial_health_score >= 60 THEN 'Good'
      WHEN financial_health_score >= 40 THEN 'Fair'
      ELSE 'Needs Improvement'
    END as financial_status,
    
    -- Optimization Opportunities
    CASE 
      WHEN profit_margin_pct < 10 THEN 'Optimize pricing and reduce costs'
      WHEN revenue_per_order < 15 THEN 'Increase order value through upselling'
      WHEN discount_rate_pct > 20 THEN 'Review discount strategy'
      WHEN revenue_growth_pct < 0 THEN 'Focus on revenue growth initiatives'
      WHEN orders_per_customer < 2 THEN 'Improve customer retention'
      ELSE 'Maintain current financial performance'
    END as primary_financial_opportunity,
    
    -- Revenue Optimization
    CASE 
      WHEN avg_menu_item_price < 15 THEN 'Consider premium menu items'
      WHEN avg_delivery_fee < 3 THEN 'Review delivery fee strategy'
      WHEN total_delivery_fee_revenue < revenue_30d * 0.1 THEN 'Optimize delivery fee structure'
      WHEN menu_item_revenue < revenue_30d * 0.8 THEN 'Focus on menu item sales'
      ELSE 'Revenue streams are well balanced'
    END as revenue_optimization_insight,
    
    -- Cost Management
    CASE 
      WHEN delivery_costs > revenue_30d * 0.15 THEN 'High delivery costs - optimize routes'
      WHEN promotional_costs > revenue_30d * 0.2 THEN 'High promotional costs - review strategy'
      WHEN cancellations > total_orders * 0.1 THEN 'High cancellation rate - improve accuracy'
      ELSE 'Costs are well managed'
    END as cost_management_insight,
    
    -- Customer Value Analysis
    CASE 
      WHEN revenue_per_customer >= 100 THEN 'High Value Customers'
      WHEN revenue_per_customer >= 50 THEN 'Medium Value Customers'
      WHEN revenue_per_customer >= 20 THEN 'Low Value Customers'
      ELSE 'Minimal Value Customers'
    END as customer_value_category,
    
    -- Seasonal Performance
    CASE 
      WHEN revenue_7d > revenue_30d / 4 * 1.2 THEN 'Strong Recent Performance'
      WHEN revenue_7d < revenue_30d / 4 * 0.8 THEN 'Declining Recent Performance'
      ELSE 'Stable Performance'
    END as recent_performance_trend
    
  FROM financial_metrics
)

SELECT
  merchant_id,
  merchant_name,
  cuisine_type,
  city,
  state,
  merchant_rating,
  is_active,
  
  -- Revenue Metrics
  total_orders,
  gross_revenue,
  total_discounts,
  total_delivery_fees,
  total_taxes,
  net_revenue,
  total_cm_revenue,
  
  -- Cost Metrics
  delivery_costs,
  promotional_costs,
  
  -- Profitability Metrics
  profit_margin_pct,
  cm_margin_pct,
  discount_rate_pct,
  
  -- Efficiency Metrics
  revenue_per_order,
  revenue_per_customer,
  revenue_per_menu_item,
  
  -- Customer Metrics
  unique_customers,
  orders_per_customer,
  customer_value_category,
  
  -- Time-based Metrics
  orders_7d,
  revenue_7d,
  orders_30d,
  revenue_30d,
  orders_90d,
  revenue_90d,
  
  -- Growth Metrics
  order_growth_pct,
  revenue_growth_pct,
  
  -- Menu Metrics
  total_menu_items,
  avg_menu_item_price,
  menu_item_revenue,
  
  -- Zone Metrics
  delivery_zones,
  avg_delivery_fee,
  total_delivery_fee_revenue,
  
  -- Quality Metrics
  cancellations,
  positive_orders,
  avg_customer_rating,
  
  -- Categories
  profitability_category,
  revenue_category,
  aov_category,
  
  -- Rankings
  revenue_rank,
  profitability_rank,
  growth_rank,
  financial_rank,
  
  -- Scores
  financial_health_score,
  financial_status,
  
  -- Insights
  primary_financial_opportunity,
  revenue_optimization_insight,
  cost_management_insight,
  recent_performance_trend,
  
  -- Analysis Date
  analysis_date
  
FROM financial_analysis
ORDER BY financial_health_score DESC, revenue_30d DESC;
