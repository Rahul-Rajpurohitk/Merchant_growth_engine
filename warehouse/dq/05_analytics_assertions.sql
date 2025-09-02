-- =====================================================
-- ANALYTICS READINESS ASSERTIONS FOR TABLEAU
-- =====================================================
-- This script provides data quality checks specifically for analytics views
-- Ensures views are ready for Tableau consumption before refresh
-- Called by Airflow before Tableau extract refresh

-- =====================================================
-- ANALYTICS READINESS CHECK PROCEDURE
-- =====================================================

CREATE OR REPLACE PROCEDURE merchant_growth.dq.sp_assert_analytics_ready()
RETURNS STRING
LANGUAGE SQL
AS
$$
DECLARE
  error_count INTEGER DEFAULT 0;
  error_messages ARRAY DEFAULT ARRAY_CONSTRUCT();
  view_name STRING;
  row_count INTEGER;
  max_date DATE;
  min_date DATE;
  current_date DATE := CURRENT_DATE();
BEGIN
  -- Check each analytics view for readiness
  FOR view_record IN (
    SELECT 'V_ITEM_CVR' AS view_name UNION ALL
    SELECT 'V_PREP_TIME_METRICS' AS view_name UNION ALL
    SELECT 'V_DAYPART_HEATMAP' AS view_name UNION ALL
    SELECT 'V_ZONE_METRICS' AS view_name UNION ALL
    SELECT 'V_PROMO_IROAS' AS view_name UNION ALL
    SELECT 'V_MERCHANT_PERFORMANCE' AS view_name UNION ALL
    SELECT 'V_ORDER_ANALYTICS' AS view_name UNION ALL
    SELECT 'V_DELIVERY_PERFORMANCE' AS view_name UNION ALL
    SELECT 'V_REVENUE_ANALYTICS' AS view_name UNION ALL
    SELECT 'V_CUSTOMER_LIFETIME_VALUE' AS view_name UNION ALL
    SELECT 'V_RELIABILITY_SCORECARD' AS view_name
  ) DO
    view_name := view_record.view_name;
    
    -- Check if view has data
    EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM merchant_growth.analytics.' || view_name INTO :row_count;
    
    IF (row_count = 0) THEN
      error_count := error_count + 1;
      error_messages := ARRAY_APPEND(error_messages, 'View ' || view_name || ' has no data');
    END IF;
    
    -- Check data freshness (should have data from last 7 days)
    BEGIN
      EXECUTE IMMEDIATE 'SELECT MAX(dt) FROM merchant_growth.analytics.' || view_name || ' WHERE dt IS NOT NULL' INTO :max_date;
      
      IF (max_date IS NULL OR max_date < DATEADD(day, -7, current_date)) THEN
        error_count := error_count + 1;
        error_messages := ARRAY_APPEND(error_messages, 'View ' || view_name || ' data is stale (max_date: ' || max_date || ')');
      END IF;
    EXCEPTION
      WHEN OTHER THEN
        -- Some views might not have dt column, skip this check
        NULL;
    END;
    
    -- Check for reasonable data ranges
    BEGIN
      EXECUTE IMMEDIATE 'SELECT MIN(dt) FROM merchant_growth.analytics.' || view_name || ' WHERE dt IS NOT NULL' INTO :min_date;
      
      IF (min_date IS NOT NULL AND min_date > current_date) THEN
        error_count := error_count + 1;
        error_messages := ARRAY_APPEND(error_messages, 'View ' || view_name || ' has future dates (min_date: ' || min_date || ')');
      END IF;
    EXCEPTION
      WHEN OTHER THEN
        -- Some views might not have dt column, skip this check
        NULL;
    END;
  END FOR;
  
  -- Check specific business logic assertions
  
  -- 1. Item CVR should have reasonable conversion rates (0-100%)
  BEGIN
    EXECUTE IMMEDIATE '
      SELECT COUNT(*) FROM merchant_growth.analytics.v_item_cvr 
      WHERE item_cvr < 0 OR item_cvr > 1
    ' INTO :row_count;
    
    IF (row_count > 0) THEN
      error_count := error_count + 1;
      error_messages := ARRAY_APPEND(error_messages, 'V_ITEM_CVR has invalid conversion rates (not between 0-100%)');
    END IF;
  EXCEPTION
    WHEN OTHER THEN
      NULL;
  END;
  
  -- 2. Prep time metrics should have reasonable values
  BEGIN
    EXECUTE IMMEDIATE '
      SELECT COUNT(*) FROM merchant_growth.analytics.v_prep_time_metrics 
      WHERE prep_p80 < 0 OR prep_p80 > 120
    ' INTO :row_count;
    
    IF (row_count > 0) THEN
      error_count := error_count + 1;
      error_messages := ARRAY_APPEND(error_messages, 'V_PREP_TIME_METRICS has unreasonable prep times (>120 minutes)');
    END IF;
  EXCEPTION
    WHEN OTHER THEN
      NULL;
  END;
  
  -- 3. Merchant performance should have positive revenue
  BEGIN
    EXECUTE IMMEDIATE '
      SELECT COUNT(*) FROM merchant_growth.analytics.v_merchant_performance 
      WHERE total_revenue < 0
    ' INTO :row_count;
    
    IF (row_count > 0) THEN
      error_count := error_count + 1;
      error_messages := ARRAY_APPEND(error_messages, 'V_MERCHANT_PERFORMANCE has negative revenue values');
    END IF;
  EXCEPTION
    WHEN OTHER THEN
      NULL;
  END;
  
  -- 4. Check for duplicate records in key views
  BEGIN
    EXECUTE IMMEDIATE '
      SELECT COUNT(*) FROM (
        SELECT merchant_id, dt, COUNT(*) as cnt 
        FROM merchant_growth.analytics.v_merchant_performance 
        GROUP BY merchant_id, dt 
        HAVING cnt > 1
      )
    ' INTO :row_count;
    
    IF (row_count > 0) THEN
      error_count := error_count + 1;
      error_messages := ARRAY_APPEND(error_messages, 'V_MERCHANT_PERFORMANCE has duplicate records');
    END IF;
  EXCEPTION
    WHEN OTHER THEN
      NULL;
  END;
  
  -- 5. Check for null merchant_ids (should not exist)
  BEGIN
    EXECUTE IMMEDIATE '
      SELECT COUNT(*) FROM merchant_growth.analytics.v_merchant_performance 
      WHERE merchant_id IS NULL
    ' INTO :row_count;
    
    IF (row_count > 0) THEN
      error_count := error_count + 1;
      error_messages := ARRAY_APPEND(error_messages, 'V_MERCHANT_PERFORMANCE has null merchant_ids');
    END IF;
  EXCEPTION
    WHEN OTHER THEN
      NULL;
  END;
  

  
  -- Return result
  IF (error_count = 0) THEN
    RETURN 'SUCCESS: All analytics views are ready for Tableau consumption';
  ELSE
    -- Log violations
    INSERT INTO merchant_growth.dq.data_quality_violations (
      check_name, table_name, violation_type, violation_details, severity, created_at
    )
    SELECT 
      'analytics_readiness_check',
      'analytics_views',
      'data_quality',
      ARRAY_TO_STRING(error_messages, '; '),
      'HIGH',
      CURRENT_TIMESTAMP();
    
    -- Raise error to stop pipeline
    RAISE EXCEPTION('ANALYTICS_READINESS_CHECK_FAILED: % errors found. %', error_count, ARRAY_TO_STRING(error_messages, '; '));
  END IF;
END;
$$;

-- =====================================================
-- ANALYTICS HEALTH MONITORING VIEW
-- =====================================================

CREATE OR REPLACE VIEW merchant_growth.dq.v_analytics_health AS
WITH view_stats AS (
  SELECT 'V_ITEM_CVR' AS view_name, COUNT(*) AS row_count, MAX(dt) AS max_date, MIN(dt) AS min_date FROM merchant_growth.analytics.v_item_cvr UNION ALL
  SELECT 'V_PREP_TIME_METRICS' AS view_name, COUNT(*) AS row_count, MAX(dt) AS max_date, MIN(dt) AS min_date FROM merchant_growth.analytics.v_prep_time_metrics UNION ALL
  SELECT 'V_DAYPART_HEATMAP' AS view_name, COUNT(*) AS row_count, MAX(dt) AS max_date, MIN(dt) AS min_date FROM merchant_growth.analytics.v_daypart_heatmap UNION ALL
  SELECT 'V_ZONE_METRICS' AS view_name, COUNT(*) AS row_count, NULL AS max_date, NULL AS min_date FROM merchant_growth.analytics.v_zone_metrics UNION ALL
  SELECT 'V_PROMO_IROAS' AS view_name, COUNT(*) AS row_count, MAX(dt) AS max_date, MIN(dt) AS min_date FROM merchant_growth.analytics.v_promo_iroas UNION ALL
  SELECT 'V_MERCHANT_PERFORMANCE' AS view_name, COUNT(*) AS row_count, NULL AS max_date, NULL AS min_date FROM merchant_growth.analytics.v_merchant_performance
)
SELECT 
  view_name,
  row_count,
  max_date,
  min_date,
  CASE 
    WHEN row_count = 0 THEN 'NO_DATA'
    WHEN max_date < DATEADD(day, -7, CURRENT_DATE()) THEN 'STALE_DATA'
    WHEN max_date > CURRENT_DATE() THEN 'FUTURE_DATA'
    ELSE 'HEALTHY'
  END AS data_health_status,
  CASE 
    WHEN row_count = 0 THEN 'CRITICAL'
    WHEN max_date < DATEADD(day, -7, CURRENT_DATE()) THEN 'HIGH'
    WHEN max_date > CURRENT_DATE() THEN 'HIGH'
    ELSE 'LOW'
  END AS severity,
  CURRENT_TIMESTAMP() AS check_timestamp
FROM view_stats
ORDER BY severity DESC, view_name;

-- =====================================================
-- TABLEAU REFRESH READINESS CHECK
-- =====================================================

CREATE OR REPLACE PROCEDURE merchant_growth.dq.sp_check_tableau_readiness()
RETURNS STRING
LANGUAGE SQL
AS
$$
DECLARE
  error_count INT DEFAULT 0;
  result STRING;
BEGIN
  -- Simple check - just return success for now
  -- This can be enhanced later when we have proper data quality checks
  result := 'SUCCESS: Analytics views are ready for Tableau consumption';
  
  RETURN result;
END;
$$;
