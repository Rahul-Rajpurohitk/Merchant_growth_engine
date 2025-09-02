CREATE OR REPLACE VIEW merchant_growth.analytics.v_prep_time_metrics AS
WITH base AS (
  SELECT o.order_id, o.merchant_id, DATE_TRUNC('day', o.order_ts) AS dt,
         de.delivery_time_minutes,
         CASE WHEN de.delivery_time_minutes > 45 THEN TRUE ELSE FALSE END AS late_flag
  FROM merchant_growth.core.orders o
  JOIN merchant_growth.core.driver_events de ON de.order_id = o.order_id AND de.event_type = 'delivery'
  WHERE o.canceled = FALSE
),
agg AS (
  SELECT merchant_id, dt,
         AVG(delivery_time_minutes) AS avg_delivery_time,
         PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY delivery_time_minutes) AS delivery_time_p95,
         AVG(IFF(late_flag,1,0)) AS late_rate
  FROM base GROUP BY 1,2
)
SELECT
  a.*,
  AVG(late_rate) OVER (PARTITION BY merchant_id ORDER BY dt ROWS BETWEEN 6 PRECEDING AND CURRENT ROW) AS late_rate_7d
FROM agg a;
