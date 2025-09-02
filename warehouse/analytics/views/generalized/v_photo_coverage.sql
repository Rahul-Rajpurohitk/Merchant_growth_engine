CREATE OR REPLACE VIEW merchant_growth.analytics.v_photo_coverage AS
WITH item_assets AS (
  SELECT merchant_id, item_id,
         COUNT(*) AS asset_count,
         SUM(CASE WHEN is_primary = TRUE THEN 1 ELSE 0 END) AS primary_assets
  FROM merchant_growth.core.menu_assets
  WHERE is_active = TRUE
  GROUP BY 1,2
),
agg AS (
  SELECT merchant_id,
         COUNT(*) AS items,
         SUM(CASE WHEN asset_count > 0 THEN 1 ELSE 0 END) AS items_with_assets
  FROM item_assets GROUP BY 1
)
SELECT merchant_id,
       items_with_assets::FLOAT / NULLIF(items,0) AS photo_coverage
FROM agg;
