CREATE OR REPLACE VIEW merchant_growth.analytics.v_daypart_heatmap AS
WITH base AS (
  SELECT merchant_id,
         TO_CHAR(order_ts, 'DY') AS weekday,
         EXTRACT(HOUR FROM order_ts) AS hour_0_23,
         COUNT(*) AS orders
  FROM merchant_growth.core.orders
  WHERE canceled = FALSE
  GROUP BY 1,2,3
)
SELECT * FROM base;
