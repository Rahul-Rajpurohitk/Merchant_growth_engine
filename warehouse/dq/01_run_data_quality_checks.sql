-- =====================================================
-- DATA QUALITY CHECKS PROCEDURE
-- =====================================================
-- LANGUAGE SQL procedure called by the Airflow DAG
-- Performs automated data quality validation and logs violations

CREATE OR REPLACE PROCEDURE merchant_growth.dq.run_data_quality_checks()
RETURNS STRING
LANGUAGE SQL
AS
$$
DECLARE
  v_cnt NUMBER;
BEGIN
  -- Example PK vs distinct checks (lightweight)
  INSERT INTO merchant_growth.dq.violations(check_name,severity,table_name,details)
  SELECT 'orders_pk_uniqueness','ERROR','merchant_growth.core.orders',
         'order_id duplicates: '||TO_VARCHAR(COUNT(*) - COUNT(DISTINCT order_id))
  FROM merchant_growth.core.orders
  HAVING COUNT(*) <> COUNT(DISTINCT order_id);

  INSERT INTO merchant_growth.dq.violations(check_name,severity,table_name,details)
  SELECT 'order_items_fk','ERROR','merchant_growth.core.order_items',
         'orphan order_items: '||TO_VARCHAR(COUNT(*))
  FROM merchant_growth.core.order_items oi
  LEFT JOIN merchant_growth.core.orders o ON oi.order_id = o.order_id
  WHERE o.order_id IS NULL;

  INSERT INTO merchant_growth.dq.violations(check_name,severity,table_name,details)
  SELECT 'driver_events_fk','ERROR','merchant_growth.core.driver_events',
         'orphan driver_events: '||TO_VARCHAR(COUNT(*))
  FROM merchant_growth.core.driver_events de
  LEFT JOIN merchant_growth.core.orders o ON de.order_id = o.order_id
  WHERE o.order_id IS NULL;

  -- Timestamp sanity (no future > 1 day ahead)
  INSERT INTO merchant_growth.dq.violations(check_name,severity,table_name,details)
  SELECT 'orders_ts_future','WARN','merchant_growth.core.orders',
         'future orders: '||TO_VARCHAR(COUNT(*))
  FROM merchant_growth.core.orders
  WHERE order_ts > DATEADD('day',1,CURRENT_TIMESTAMP());

  -- Data completeness checks
  INSERT INTO merchant_growth.dq.violations(check_name,severity,table_name,details)
  SELECT 'orders_null_merchant_id','ERROR','merchant_growth.core.orders',
         'null merchant_id: '||TO_VARCHAR(COUNT(*))
  FROM merchant_growth.core.orders
  WHERE merchant_id IS NULL;

  INSERT INTO merchant_growth.dq.violations(check_name,severity,table_name,details)
  SELECT 'orders_null_order_ts','ERROR','merchant_growth.core.orders',
         'null order_ts: '||TO_VARCHAR(COUNT(*))
  FROM merchant_growth.core.orders
  WHERE order_ts IS NULL;

  -- Business logic checks
  INSERT INTO merchant_growth.dq.violations(check_name,severity,table_name,details)
  SELECT 'orders_negative_total','ERROR','merchant_growth.core.orders',
         'negative total: '||TO_VARCHAR(COUNT(*))
  FROM merchant_growth.core.orders
  WHERE total < 0;

  INSERT INTO merchant_growth.dq.violations(check_name,severity,table_name,details)
  SELECT 'orders_total_mismatch','ERROR','merchant_growth.core.orders',
         'total != subtotal + delivery_fee + tax - discount: '||TO_VARCHAR(COUNT(*))
  FROM merchant_growth.core.orders
  WHERE ABS(total - (subtotal + delivery_fee + tax - discount)) > 0.01;

  RETURN 'dq_checks_completed';
END;
$$;
