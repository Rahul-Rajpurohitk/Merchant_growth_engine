CREATE OR REPLACE VIEW merchant_growth.analytics.v_zone_metrics AS
SELECT
  z.zone_id, z.zone_name, z.city, z.state,
  COUNT(o.order_id) AS orders,
  AVG(d.delivery_time_minutes) AS avg_delivery_time_minutes,
  AVG(CASE WHEN o.canceled THEN 1 ELSE 0 END) AS cancel_rate
FROM merchant_growth.core.delivery_zones z
LEFT JOIN merchant_growth.core.orders o ON o.zone_id = z.zone_id
LEFT JOIN merchant_growth.core.driver_events d ON d.order_id = o.order_id AND d.event_type = 'delivery'
WHERE z.is_active = TRUE
GROUP BY 1,2,3,4;
LEFT JOIN merchant_growth.core.driver_events d ON d.order_id = o.order_id
GROUP BY 1,2,3;
