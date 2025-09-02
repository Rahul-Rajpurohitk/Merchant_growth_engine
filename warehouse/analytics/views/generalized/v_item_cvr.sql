CREATE OR REPLACE VIEW merchant_growth.analytics.v_item_cvr AS
WITH views AS (
  SELECT o.order_id, oi.item_id, o.merchant_id, DATE_TRUNC('day', o.order_ts) AS dt,
         1 AS was_view
  FROM merchant_growth.core.orders o
  JOIN merchant_growth.core.order_items oi ON oi.order_id = o.order_id
),
orders AS (
  SELECT o.merchant_id, oi.item_id, DATE_TRUNC('day', o.order_ts) AS dt,
         COUNT(*) AS orders, SUM(o.cm_value) AS cm_value
  FROM merchant_growth.core.orders o
  JOIN merchant_growth.core.order_items oi ON oi.order_id = o.order_id
  WHERE o.canceled = FALSE
  GROUP BY 1,2,3
),
agg AS (
  SELECT v.merchant_id, v.item_id, v.dt,
         COUNT(*) AS item_views
  FROM views v GROUP BY 1,2,3
),
joined AS (
  SELECT a.merchant_id, a.item_id, a.dt,
         a.item_views, COALESCE(o.orders,0) AS orders, COALESCE(o.cm_value,0) AS cm_value
  FROM agg a LEFT JOIN orders o USING (merchant_id, item_id, dt)
)
SELECT
  j.*,
  CASE WHEN item_views > 0 THEN orders / item_views ELSE NULL END AS item_cvr
FROM joined j;
