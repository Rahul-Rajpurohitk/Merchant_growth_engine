CREATE OR REPLACE VIEW merchant_growth.analytics.v_customer_lifetime_value AS
WITH customer_orders AS (
  SELECT
    u.user_id,
    u.email,
    u.first_name,
    u.last_name,
    u.city,
    u.state,
    u.created_at AS customer_since,
    
    -- Order metrics
    COUNT(DISTINCT o.order_id) AS total_orders,
    COUNT(DISTINCT CASE WHEN o.canceled = FALSE THEN o.order_id END) AS completed_orders,
    COUNT(DISTINCT CASE WHEN o.canceled = TRUE THEN o.order_id END) AS canceled_orders,
    
    -- Revenue metrics
    SUM(CASE WHEN o.canceled = FALSE THEN o.total ELSE 0 END) AS total_spent,
    SUM(CASE WHEN o.canceled = FALSE THEN o.cm_value ELSE 0 END) AS total_cm_contributed,
    AVG(CASE WHEN o.canceled = FALSE THEN o.total ELSE NULL END) AS avg_order_value,
    
    -- Merchant diversity
    COUNT(DISTINCT o.merchant_id) AS unique_merchants_ordered_from,
    
    -- Time-based metrics
    MIN(o.order_ts) AS first_order_date,
    MAX(o.order_ts) AS last_order_date,
    DATEDIFF('day', MIN(o.order_ts), MAX(o.order_ts)) AS customer_lifetime_days,
    
    -- Frequency metrics
    CASE 
      WHEN COUNT(DISTINCT o.order_id) > 1 
      THEN DATEDIFF('day', MIN(o.order_ts), MAX(o.order_ts)) / NULLIF(COUNT(DISTINCT o.order_id) - 1, 0)
      ELSE NULL 
    END AS avg_days_between_orders,
    
    -- Recent activity
    COUNT(DISTINCT CASE WHEN o.order_ts >= DATEADD('day', -30, CURRENT_DATE()) THEN o.order_id END) AS orders_30d,
    COUNT(DISTINCT CASE WHEN o.order_ts >= DATEADD('day', -90, CURRENT_DATE()) THEN o.order_id END) AS orders_90d,
    COUNT(DISTINCT CASE WHEN o.order_ts >= DATEADD('day', -365, CURRENT_DATE()) THEN o.order_id END) AS orders_365d,
    
    -- Rating behavior
    COUNT(r.rating_id) AS total_ratings_given,
    AVG(r.rating_score) AS avg_rating_given,
    COUNT(CASE WHEN r.is_positive = TRUE THEN 1 END) AS positive_ratings_given,
    
    -- Delivery preferences
    AVG(d.delivery_time_minutes) AS avg_delivery_time_experienced,
    COUNT(DISTINCT o.zone_id) AS delivery_zones_used,
    
    -- Current date for recency calculation
    CURRENT_DATE() AS analysis_date
    
  FROM merchant_growth.core.users u
  LEFT JOIN merchant_growth.core.orders o ON u.user_id = o.user_id
  LEFT JOIN merchant_growth.core.ratings r ON u.user_id = r.user_id
  LEFT JOIN merchant_growth.core.driver_events d ON o.order_id = d.order_id AND d.event_type = 'delivery'
  
  WHERE u.is_active = TRUE
  GROUP BY 1,2,3,4,5,6,7
),

customer_segments AS (
  SELECT
    *,
    -- RFM Analysis
    CASE 
      WHEN last_order_date >= DATEADD('day', -30, CURRENT_DATE()) THEN 5
      WHEN last_order_date >= DATEADD('day', -90, CURRENT_DATE()) THEN 4
      WHEN last_order_date >= DATEADD('day', -180, CURRENT_DATE()) THEN 3
      WHEN last_order_date >= DATEADD('day', -365, CURRENT_DATE()) THEN 2
      ELSE 1
    END AS recency_score,
    
    CASE 
      WHEN total_orders >= 20 THEN 5
      WHEN total_orders >= 10 THEN 4
      WHEN total_orders >= 5 THEN 3
      WHEN total_orders >= 2 THEN 2
      ELSE 1
    END AS frequency_score,
    
    CASE 
      WHEN total_spent >= 500 THEN 5
      WHEN total_spent >= 200 THEN 4
      WHEN total_spent >= 100 THEN 3
      WHEN total_spent >= 50 THEN 2
      ELSE 1
    END AS monetary_score,
    
    -- Customer Lifetime Value (CLV)
    total_spent * (1 + (total_orders * 0.1)) AS estimated_clv,
    
    -- Churn risk
    CASE 
      WHEN last_order_date < DATEADD('day', -90, CURRENT_DATE()) THEN 'High Risk'
      WHEN last_order_date < DATEADD('day', -30, CURRENT_DATE()) THEN 'Medium Risk'
      ELSE 'Low Risk'
    END AS churn_risk,
    
    -- Customer value tier
    CASE 
      WHEN total_spent >= 500 AND total_orders >= 10 THEN 'VIP'
      WHEN total_spent >= 200 AND total_orders >= 5 THEN 'High Value'
      WHEN total_spent >= 100 AND total_orders >= 2 THEN 'Medium Value'
      WHEN total_spent >= 50 THEN 'Low Value'
      ELSE 'New Customer'
    END AS customer_tier,
    
    -- Engagement level
    CASE 
      WHEN orders_30d >= 3 THEN 'Highly Engaged'
      WHEN orders_30d >= 1 THEN 'Engaged'
      WHEN orders_90d >= 1 THEN 'Moderately Engaged'
      WHEN orders_365d >= 1 THEN 'Low Engagement'
      ELSE 'Inactive'
    END AS engagement_level
    
  FROM customer_orders
),

rfm_scores AS (
  SELECT
    *,
    recency_score + frequency_score + monetary_score AS rfm_score,
    
    -- RFM Segment
    CASE 
      WHEN recency_score >= 4 AND frequency_score >= 4 AND monetary_score >= 4 THEN 'Champions'
      WHEN recency_score >= 3 AND frequency_score >= 3 AND monetary_score >= 3 THEN 'Loyal Customers'
      WHEN recency_score >= 4 AND frequency_score >= 3 AND monetary_score >= 3 THEN 'Recent Customers'
      WHEN recency_score >= 3 AND frequency_score >= 4 AND monetary_score >= 3 THEN 'Frequent Customers'
      WHEN recency_score >= 4 AND frequency_score >= 2 AND monetary_score >= 3 THEN 'High Value New'
      WHEN recency_score >= 3 AND frequency_score >= 3 AND monetary_score >= 2 THEN 'Average Customers'
      WHEN recency_score >= 2 AND frequency_score >= 2 AND monetary_score >= 2 THEN 'At Risk'
      WHEN recency_score >= 1 AND frequency_score >= 1 AND monetary_score >= 1 THEN 'Lost'
      ELSE 'Unknown'
    END AS rfm_segment
    
  FROM customer_segments
)

SELECT
  *,
  -- Additional calculated metrics
  ROUND(canceled_orders / NULLIF(total_orders, 0) * 100, 2) AS cancellation_rate_pct,
  ROUND(positive_ratings_given / NULLIF(total_ratings_given, 0) * 100, 2) AS satisfaction_rate_pct,
  ROUND(total_cm_contributed / NULLIF(total_spent, 0) * 100, 2) AS cm_contribution_rate_pct,
  
  -- Customer health score (0-100)
  ROUND(
    (CASE WHEN orders_30d >= 3 THEN 25 ELSE orders_30d * 8.33 END) +
    (CASE WHEN avg_rating_given >= 4.0 THEN 25 ELSE avg_rating_given * 6.25 END) +
    (CASE WHEN total_spent >= 200 THEN 25 ELSE total_spent * 0.125 END) +
    (CASE WHEN customer_lifetime_days >= 365 THEN 25 ELSE customer_lifetime_days * 0.068 END)
  , 0) AS customer_health_score,
  
  -- Growth potential
  CASE 
    WHEN customer_tier = 'New Customer' AND avg_order_value >= 25 THEN 'High Growth Potential'
    WHEN customer_tier IN ('Low Value', 'Medium Value') AND orders_30d >= 1 THEN 'Growth Potential'
    WHEN customer_tier = 'High Value' AND orders_30d >= 2 THEN 'Upsell Potential'
    WHEN customer_tier = 'VIP' THEN 'Retention Focus'
    ELSE 'Standard'
  END AS growth_potential
  
FROM rfm_scores;
