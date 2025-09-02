
-- =====================================================
-- AUTOMATED REFRESH PROCEDURES FOR TABLEAU
-- =====================================================

-- Procedure to refresh all analytics views
CREATE OR REPLACE PROCEDURE merchant_growth.analytics.refresh_all_views()
RETURNS STRING
LANGUAGE SQL
AS
$$
DECLARE
    view_name STRING;
    result STRING DEFAULT '';
BEGIN
    -- Refresh merchant-specific views
    FOR view_record IN (
        SELECT table_name 
        FROM information_schema.tables 
        WHERE table_schema = 'ANALYTICS' 
        AND table_name LIKE 'V_MERCHANT_%'
    ) DO
        view_name := view_record.table_name;
        EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM ' || view_name;
        result := result || 'Refreshed ' || view_name || '; ';
    END FOR;
    
    -- Refresh generalized views
    FOR view_record IN (
        SELECT table_name 
        FROM information_schema.tables 
        WHERE table_schema = 'ANALYTICS' 
        AND table_name LIKE 'V_%' 
        AND table_name NOT LIKE 'V_MERCHANT_%'
    ) DO
        view_name := view_record.table_name;
        EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM ' || view_name;
        result := result || 'Refreshed ' || view_name || '; ';
    END FOR;
    
    RETURN result;
END;
$$;

-- Procedure to refresh BI tables
CREATE OR REPLACE PROCEDURE merchant_growth.analytics_out.refresh_bi_tables()
RETURNS STRING
LANGUAGE SQL
AS
$$
DECLARE
    result STRING DEFAULT '';
BEGIN
    -- Refresh merchant performance table
    MERGE INTO merchant_growth.analytics_out.mg_merchant_performance AS target
    USING merchant_growth.analytics.v_merchant_dashboard_overview AS source
    ON target.merchant_id = source.merchant_id
    WHEN MATCHED THEN
        UPDATE SET 
            total_orders = source.total_orders,
            total_revenue = source.total_revenue,
            avg_rating = source.avg_rating,
            conversion_rate = source.conversion_rate,
            last_updated = CURRENT_TIMESTAMP()
    WHEN NOT MATCHED THEN
        INSERT (merchant_id, merchant_name, total_orders, total_revenue, avg_rating, conversion_rate, last_updated)
        VALUES (source.merchant_id, source.merchant_name, source.total_orders, source.total_revenue, source.avg_rating, source.conversion_rate, CURRENT_TIMESTAMP());
    
    result := result || 'Updated merchant performance; ';
    
    -- Add more BI table updates here
    
    RETURN result;
END;
$$;
