-- Referential integrity checks (Snowflake doesn't enforce FKs strictly, so we log violations)

CREATE OR REPLACE TABLE merchant_growth.dq.violations (
  check_name STRING,
  record_id STRING,
  details STRING,
  detected_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP
);

-- Merchants without unique IDs (dupes)
INSERT INTO merchant_growth.dq.violations (check_name, record_id, details)
SELECT 'MERCHANT_ID_DUPES', merchant_id, 'Duplicate merchant_id'
FROM (
  SELECT merchant_id, COUNT(*) c FROM merchant_growth.core.merchants GROUP BY 1 HAVING COUNT(*) > 1
);

-- Orphan order_items
INSERT INTO merchant_growth.dq.violations (check_name, record_id, details)
SELECT 'ORPHAN_ORDER_ITEMS', oi.order_id, 'order_id not found'
FROM merchant_growth.core.order_items oi
LEFT JOIN merchant_growth.core.orders o ON o.order_id = oi.order_id
WHERE o.order_id IS NULL;

-- Orphan menu_assets
INSERT INTO merchant_growth.dq.violations (check_name, record_id, details)
SELECT 'ORPHAN_MENU_ASSETS', ma.asset_id, 'item_id not found'
FROM merchant_growth.core.menu_assets ma
LEFT JOIN merchant_growth.core.menu_items mi ON mi.item_id = ma.item_id
WHERE mi.item_id IS NULL;

-- Timezone normalization (example): flag non-UTC if present (placeholder if upstream didn't convert)
-- (assume upstream stores UTC already; else transform during ingestion)

-- Outlier handling (Winsorize via views—not destructive)
CREATE OR REPLACE VIEW merchant_growth.analytics.v_orders_winsorized AS
WITH base AS (
  SELECT
    o.*,
    -- compute AOV proxy
    NULLIF(o.subtotal,0) AS aov
  FROM merchant_growth.core.orders o
),
pct AS (
  SELECT
    APPROX_PERCENTILE(aov, 0.01) AS p01,
    APPROX_PERCENTILE(aov, 0.99) AS p99
  FROM base
)
SELECT
  b.*,
  LEAST(GREATEST(b.aov, p.p01), p.p99) AS aov_winsor
FROM base b, pct p;
