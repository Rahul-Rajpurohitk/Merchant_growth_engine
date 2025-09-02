CREATE OR REPLACE VIEW merchant_growth.analytics.v_promo_iroas AS
WITH joined AS (
  SELECT o.order_id, o.merchant_id, o.order_ts, o.cm_value, o.discount,
         p.promotion_id
  FROM merchant_growth.core.orders o
  LEFT JOIN merchant_growth.core.promotions p
    ON o.order_ts BETWEEN p.start_date AND p.end_date
   AND p.is_active = TRUE
)
SELECT promotion_id,
       COUNT(*) AS orders,
       SUM(cm_value) AS cm,
       SUM(discount) AS promo_spend,
       IFF(SUM(discount)=0, NULL, SUM(cm_value)/NULLIF(SUM(discount),0)) AS naive_roas
FROM joined
WHERE promotion_id IS NOT NULL
GROUP BY 1;
