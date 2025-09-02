CREATE OR REPLACE VIEW merchant_growth.analytics.v_reliability_scorecard AS
/* Reliability hygiene scorecard (accept ≥92%, late ≤6%, cancel ≤10%)
   NOTE: Replace the acceptance proxy with your true acceptance signal when available.
*/
WITH daily AS (
  SELECT
    o.merchant_id,
    DATE_TRUNC('day', o.order_ts) AS dt,
    AVG(IFF(d.delivery_time_minutes > 45,1,0)) AS late_rate,
    AVG(IFF(o.canceled,1,0))            AS cancel_rate
  FROM merchant_growth.core.orders o
  JOIN merchant_growth.core.driver_events d
    ON d.order_id = o.order_id
  GROUP BY 1,2
),
accept AS (
  -- PROXY: mark every fulfilled order as accepted (swap with true acceptance when you have it)
  SELECT merchant_id, dt, AVG(accepted_flag) AS acceptance_rate
  FROM (
    SELECT merchant_id,
           DATE_TRUNC('day', order_ts) AS dt,
           IFF(canceled = FALSE, 1, 0) AS accepted_flag
    FROM merchant_growth.core.orders
  )
  GROUP BY 1,2
)
SELECT
  d.merchant_id, d.dt,
  a.acceptance_rate,
  d.late_rate,
  d.cancel_rate,
  IFF(a.acceptance_rate >= 0.92, 1, 0) AS accept_pass,
  IFF(d.late_rate        <= 0.06, 1, 0) AS late_pass,
  IFF(d.cancel_rate      <= 0.10, 1, 0) AS cancel_pass,
  ( IFF(a.acceptance_rate >= 0.92, 1, 0)
  + IFF(d.late_rate        <= 0.06, 1, 0)
  + IFF(d.cancel_rate      <= 0.10, 1, 0) ) AS hygiene_score
FROM daily d
LEFT JOIN accept a USING (merchant_id, dt);
