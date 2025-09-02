CREATE OR REPLACE VIEW merchant_growth.analytics.v_delivery_performance AS
WITH delivery_metrics AS (
  SELECT
    d.event_id,
    d.driver_id,
    d.order_id,
    d.merchant_id,
    d.event_type,
    d.event_timestamp,
    d.location_lat,
    d.location_lng,
    d.delivery_time_minutes,
    d.distance_miles,
    d.status,
    d.notes,
    
    -- Order details
    o.total AS order_value,
    o.zone_id,
    o.canceled AS order_canceled,
    
    -- Merchant details
    m.merchant_name,
    m.city AS merchant_city,
    m.state AS merchant_state,
    
    -- Zone details
    dz.zone_name,
    dz.estimated_delivery_time_minutes AS zone_eta,
    dz.base_delivery_fee,
    
    -- Time analysis
    HOUR(d.event_timestamp) AS delivery_hour,
    DAYOFWEEK(d.event_timestamp) AS delivery_day,
    DATE_TRUNC('week', d.event_timestamp) AS delivery_week,
    
    -- Performance metrics
    CASE 
      WHEN d.delivery_time_minutes <= dz.estimated_delivery_time_minutes THEN 'On Time'
      WHEN d.delivery_time_minutes <= dz.estimated_delivery_time_minutes + 15 THEN 'Slightly Late'
      WHEN d.delivery_time_minutes <= dz.estimated_delivery_time_minutes + 30 THEN 'Late'
      ELSE 'Very Late'
    END AS delivery_performance,
    
    -- Efficiency metrics
    d.delivery_time_minutes - dz.estimated_delivery_time_minutes AS eta_variance_minutes,
    d.distance_miles / NULLIF(d.delivery_time_minutes, 0) * 60 AS speed_mph,
    
    -- Current date for analysis
    CURRENT_DATE() AS analysis_date
    
  FROM merchant_growth.core.driver_events d
  LEFT JOIN merchant_growth.core.orders o ON d.order_id = o.order_id
  LEFT JOIN merchant_growth.core.merchants m ON d.merchant_id = m.merchant_id
  LEFT JOIN merchant_growth.core.delivery_zones dz ON o.zone_id = dz.zone_id
  
  WHERE d.event_type = 'delivery'
    AND o.canceled = FALSE
),

delivery_insights AS (
  SELECT
    *,
    -- Driver performance tier
    CASE 
      WHEN delivery_performance = 'On Time' AND speed_mph >= 15 THEN 'Excellent'
      WHEN delivery_performance IN ('On Time', 'Slightly Late') AND speed_mph >= 10 THEN 'Good'
      WHEN delivery_performance = 'Late' OR speed_mph < 10 THEN 'Needs Improvement'
      ELSE 'Poor'
    END AS driver_performance_tier,
    
    -- Zone efficiency
    CASE 
      WHEN eta_variance_minutes <= 0 THEN 'Efficient'
      WHEN eta_variance_minutes <= 10 THEN 'Acceptable'
      WHEN eta_variance_minutes <= 20 THEN 'Slow'
      ELSE 'Problematic'
    END AS zone_efficiency,
    
    -- Time-based insights
    CASE 
      WHEN delivery_hour BETWEEN 6 AND 11 THEN 'Morning'
      WHEN delivery_hour BETWEEN 11 AND 16 THEN 'Lunch'
      WHEN delivery_hour BETWEEN 16 AND 21 THEN 'Dinner'
      ELSE 'Late Night'
    END AS delivery_period,
    
    -- Distance efficiency
    CASE 
      WHEN distance_miles <= 2 THEN 'Local'
      WHEN distance_miles <= 5 THEN 'Medium Distance'
      WHEN distance_miles <= 10 THEN 'Long Distance'
      ELSE 'Very Long Distance'
    END AS distance_category
    
  FROM delivery_metrics
)

SELECT
  *,
  -- Business impact
  CASE 
    WHEN delivery_performance = 'On Time' AND order_value >= 50 THEN 'High Value On Time'
    WHEN delivery_performance = 'On Time' THEN 'Standard On Time'
    WHEN delivery_performance IN ('Slightly Late', 'Late') AND order_value >= 50 THEN 'High Value Delayed'
    WHEN delivery_performance IN ('Slightly Late', 'Late') THEN 'Standard Delayed'
    ELSE 'Problem Delivery'
  END AS delivery_impact,
  
  -- Optimization recommendations
  CASE 
    WHEN delivery_performance = 'Very Late' AND distance_miles > 5 THEN 'Consider Zone Optimization'
    WHEN delivery_performance = 'Late' AND speed_mph < 10 THEN 'Driver Training Needed'
    WHEN eta_variance_minutes > 20 THEN 'Update Zone ETAs'
    WHEN delivery_performance = 'On Time' THEN 'Optimal Performance'
    ELSE 'Standard Performance'
  END AS optimization_recommendation
  
FROM delivery_insights;
