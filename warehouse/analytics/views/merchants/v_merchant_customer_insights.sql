-- =====================================================
-- MERCHANT CUSTOMER INSIGHTS
-- =====================================================
-- Deep customer analytics for merchant decision-making
-- Customer segmentation, behavior patterns, and retention insights

CREATE OR REPLACE VIEW MERCHANT_GROWTH.ANALYTICS.V_MERCHANT_CUSTOMER_INSIGHTS AS
WITH customer_behavior AS (
  SELECT
    m.merchant_id,
    m.merchant_name,
    m.cuisine_type,
    u.user_id,
    u.first_name,
    u.last_name,
    u.email,
    u.city as customer_city,
    u.state as customer_state,
    u.created_at as customer_since,
    
    -- Order Behavior
    COUNT(DISTINCT o.order_id) as total_orders,
    COUNT(DISTINCT CASE WHEN o.canceled = FALSE THEN o.order_id END) as completed_orders,
    COUNT(DISTINCT CASE WHEN o.canceled = TRUE THEN o.order_id END) as canceled_orders,
    
    -- Revenue Behavior
    SUM(CASE WHEN o.canceled = FALSE THEN o.total ELSE 0 END) as total_spent,
    AVG(CASE WHEN o.canceled = FALSE THEN o.total ELSE NULL END) as avg_order_value,
    MAX(CASE WHEN o.canceled = FALSE THEN o.total ELSE 0 END) as max_order_value,
    MIN(CASE WHEN o.canceled = FALSE THEN o.total ELSE NULL END) as min_order_value,
    
    -- Time-based Behavior
    MIN(o.order_ts) as first_order_date,
    MAX(o.order_ts) as last_order_date,
    DATEDIFF('day', MIN(o.order_ts), MAX(o.order_ts)) as customer_lifetime_days,
    
    -- Frequency Analysis
    CASE 
      WHEN COUNT(DISTINCT o.order_id) > 1 
      THEN DATEDIFF('day', MIN(o.order_ts), MAX(o.order_ts)) / NULLIF(COUNT(DISTINCT o.order_id) - 1, 0)
      ELSE NULL 
    END as avg_days_between_orders,
    
    -- Recency Analysis
    DATEDIFF('day', MAX(o.order_ts), CURRENT_DATE()) as days_since_last_order,
    
    -- Recent Activity
    COUNT(DISTINCT CASE WHEN o.order_ts >= DATEADD('day', -7, CURRENT_DATE()) THEN o.order_id END) as orders_7d,
    COUNT(DISTINCT CASE WHEN o.order_ts >= DATEADD('day', -30, CURRENT_DATE()) THEN o.order_id END) as orders_30d,
    COUNT(DISTINCT CASE WHEN o.order_ts >= DATEADD('day', -90, CURRENT_DATE()) THEN o.order_id END) as orders_90d,
    COUNT(DISTINCT CASE WHEN o.order_ts >= DATEADD('day', -365, CURRENT_DATE()) THEN o.order_id END) as orders_365d,
    
    -- Rating Behavior
    COUNT(r.rating_id) as total_ratings_given,
    AVG(r.rating_score) as avg_rating_given,
    COUNT(CASE WHEN r.is_positive = TRUE THEN 1 END) as positive_ratings_given,
    
    -- Order Timing Patterns
    AVG(HOUR(o.order_ts)) as avg_order_hour,
    MODE(DAYOFWEEK(o.order_ts)) as most_common_order_day,
    MODE(HOUR(o.order_ts)) as most_common_order_hour,
    
    -- Delivery Preferences
    COUNT(DISTINCT o.zone_id) as delivery_zones_used,
    AVG(o.delivery_fee) as avg_delivery_fee_paid,
    
    -- Current date for analysis
    CURRENT_DATE() as analysis_date
    
  FROM MERCHANT_GROWTH.CORE.MERCHANTS m
  INNER JOIN MERCHANT_GROWTH.CORE.ORDERS o ON m.merchant_id = o.merchant_id
  INNER JOIN MERCHANT_GROWTH.CORE.USERS u ON o.user_id = u.user_id
  LEFT JOIN MERCHANT_GROWTH.CORE.RATINGS r ON u.user_id = r.user_id AND r.merchant_id = m.merchant_id
  
  WHERE m.is_active = TRUE
  GROUP BY 1,2,3,4,5,6,7,8,9,10
),

customer_segments AS (
  SELECT
    *,
    -- RFM Analysis
    CASE 
      WHEN days_since_last_order <= 7 THEN 5
      WHEN days_since_last_order <= 30 THEN 4
      WHEN days_since_last_order <= 90 THEN 3
      WHEN days_since_last_order <= 365 THEN 2
      ELSE 1
    END as recency_score,
    
    CASE 
      WHEN total_orders >= 10 THEN 5
      WHEN total_orders >= 5 THEN 4
      WHEN total_orders >= 3 THEN 3
      WHEN total_orders >= 2 THEN 2
      ELSE 1
    END as frequency_score,
    
    CASE 
      WHEN total_spent >= 500 THEN 5
      WHEN total_spent >= 200 THEN 4
      WHEN total_spent >= 100 THEN 3
      WHEN total_spent >= 50 THEN 2
      ELSE 1
    END as monetary_score,
    
    -- Customer Segments
    CASE 
      WHEN recency_score >= 4 AND frequency_score >= 4 AND monetary_score >= 4 THEN 'VIP Customers'
      WHEN recency_score >= 3 AND frequency_score >= 3 AND monetary_score >= 3 THEN 'Loyal Customers'
      WHEN recency_score >= 3 AND (frequency_score >= 3 OR monetary_score >= 3) THEN 'Recent Customers'
      WHEN frequency_score >= 3 AND monetary_score >= 3 THEN 'High-Value Customers'
      WHEN recency_score >= 4 THEN 'Recent One-time'
      WHEN frequency_score >= 3 THEN 'Frequent Low-Value'
      WHEN monetary_score >= 4 THEN 'High-Value One-time'
      WHEN recency_score <= 2 AND frequency_score <= 2 AND monetary_score <= 2 THEN 'At Risk'
      ELSE 'Regular Customers'
    END as customer_segment,
    
    -- Customer Lifetime Value
    total_spent * (1 + (total_orders * 0.1)) as estimated_clv,
    
    -- Churn Risk Assessment
    CASE 
      WHEN days_since_last_order > 90 THEN 'High Risk'
      WHEN days_since_last_order > 30 THEN 'Medium Risk'
      WHEN days_since_last_order > 7 THEN 'Low Risk'
      ELSE 'Active'
    END as churn_risk,
    
    -- Customer Value Tier
    CASE 
      WHEN total_spent >= 500 AND total_orders >= 10 THEN 'VIP'
      WHEN total_spent >= 200 AND total_orders >= 5 THEN 'High Value'
      WHEN total_spent >= 100 AND total_orders >= 2 THEN 'Medium Value'
      WHEN total_spent >= 50 THEN 'Low Value'
      ELSE 'New Customer'
    END as customer_tier,
    
    -- Engagement Level
    CASE 
      WHEN orders_30d >= 3 THEN 'Highly Engaged'
      WHEN orders_30d >= 1 THEN 'Engaged'
      WHEN orders_90d >= 1 THEN 'Moderately Engaged'
      WHEN orders_365d >= 1 THEN 'Low Engagement'
      ELSE 'Inactive'
    END as engagement_level,
    
    -- Satisfaction Level
    CASE 
      WHEN avg_rating_given >= 4.5 THEN 'Very Satisfied'
      WHEN avg_rating_given >= 4.0 THEN 'Satisfied'
      WHEN avg_rating_given >= 3.5 THEN 'Neutral'
      WHEN avg_rating_given >= 3.0 THEN 'Dissatisfied'
      ELSE 'Very Dissatisfied'
    END as satisfaction_level,
    
    -- Order Pattern Analysis
    CASE 
      WHEN avg_order_hour BETWEEN 6 AND 11 THEN 'Breakfast Customer'
      WHEN avg_order_hour BETWEEN 11 AND 16 THEN 'Lunch Customer'
      WHEN avg_order_hour BETWEEN 16 AND 21 THEN 'Dinner Customer'
      ELSE 'Late Night Customer'
    END as meal_preference,
    
    -- Customer Health Score (0-100)
    CASE 
      WHEN total_orders = 0 THEN 0
      ELSE 
        -- Recency (25 points)
        CASE 
          WHEN days_since_last_order <= 7 THEN 25
          WHEN days_since_last_order <= 30 THEN 20
          WHEN days_since_last_order <= 90 THEN 15
          WHEN days_since_last_order <= 365 THEN 10
          ELSE 5
        END +
        -- Frequency (25 points)
        CASE 
          WHEN total_orders >= 10 THEN 25
          WHEN total_orders >= 5 THEN 20
          WHEN total_orders >= 3 THEN 15
          WHEN total_orders >= 2 THEN 10
          ELSE 5
        END +
        -- Monetary (25 points)
        CASE 
          WHEN total_spent >= 500 THEN 25
          WHEN total_spent >= 200 THEN 20
          WHEN total_spent >= 100 THEN 15
          WHEN total_spent >= 50 THEN 10
          ELSE 5
        END +
        -- Satisfaction (25 points)
        CASE 
          WHEN avg_rating_given >= 4.5 THEN 25
          WHEN avg_rating_given >= 4.0 THEN 20
          WHEN avg_rating_given >= 3.5 THEN 15
          WHEN avg_rating_given >= 3.0 THEN 10
          ELSE 5
        END
    END as customer_health_score,
    
    -- Retention Probability
    CASE 
      WHEN customer_health_score >= 80 THEN 'Very High'
      WHEN customer_health_score >= 60 THEN 'High'
      WHEN customer_health_score >= 40 THEN 'Medium'
      WHEN customer_health_score >= 20 THEN 'Low'
      ELSE 'Very Low'
    END as retention_probability,
    
    -- Action Recommendations
    CASE 
      WHEN customer_segment = 'VIP Customers' THEN 'Maintain premium service, exclusive offers'
      WHEN customer_segment = 'Loyal Customers' THEN 'Reward loyalty, personalized recommendations'
      WHEN customer_segment = 'Recent Customers' THEN 'Engage with follow-up, encourage repeat orders'
      WHEN customer_segment = 'High-Value Customers' THEN 'Increase frequency, premium menu items'
      WHEN customer_segment = 'Recent One-time' THEN 'Re-engagement campaigns, first-time discounts'
      WHEN customer_segment = 'Frequent Low-Value' THEN 'Increase order value, premium items'
      WHEN customer_segment = 'High-Value One-time' THEN 'Re-engagement, loyalty programs'
      WHEN customer_segment = 'At Risk' THEN 'Win-back campaigns, special offers'
      ELSE 'Standard engagement, regular promotions'
    END as recommended_action
    
  FROM customer_behavior
)

SELECT
  merchant_id,
  merchant_name,
  cuisine_type,
  user_id,
  first_name,
  last_name,
  email,
  customer_city,
  customer_state,
  customer_since,
  
  -- Order Behavior
  total_orders,
  completed_orders,
  canceled_orders,
  
  -- Revenue Behavior
  total_spent,
  avg_order_value,
  max_order_value,
  min_order_value,
  
  -- Time-based Behavior
  first_order_date,
  last_order_date,
  customer_lifetime_days,
  avg_days_between_orders,
  days_since_last_order,
  
  -- Recent Activity
  orders_7d,
  orders_30d,
  orders_90d,
  orders_365d,
  
  -- Rating Behavior
  total_ratings_given,
  avg_rating_given,
  positive_ratings_given,
  
  -- Order Patterns
  avg_order_hour,
  most_common_order_day,
  most_common_order_hour,
  meal_preference,
  
  -- Delivery Preferences
  delivery_zones_used,
  avg_delivery_fee_paid,
  
  -- RFM Scores
  recency_score,
  frequency_score,
  monetary_score,
  
  -- Segmentation
  customer_segment,
  customer_tier,
  engagement_level,
  satisfaction_level,
  
  -- Value Metrics
  estimated_clv,
  customer_health_score,
  
  -- Risk Assessment
  churn_risk,
  retention_probability,
  
  -- Recommendations
  recommended_action,
  
  -- Analysis Date
  analysis_date
  
FROM customer_segments
ORDER BY merchant_id, customer_health_score DESC, total_spent DESC;
