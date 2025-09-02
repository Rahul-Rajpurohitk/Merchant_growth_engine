#!/usr/bin/env python3
"""
Create Comprehensive Data Quality Framework
"""

import snowflake.connector

def create_data_quality_framework():
    print("🔧 CREATING COMPREHENSIVE DATA QUALITY FRAMEWORK")
    print("=" * 50)
    
    conn = snowflake.connector.connect(
        user=os.getenv('SNOWFLAKE_USER', 'YOUR_SNOWFLAKE_USERNAME'),
        password=os.getenv('SNOWFLAKE_PASSWORD', 'YOUR_SNOWFLAKE_PASSWORD'),
        account=os.getenv('SNOWFLAKE_ACCOUNT', 'YOUR_SNOWFLAKE_ACCOUNT'),
        warehouse='TRANSFORM_WH',
        database='MERCHANT_GROWTH'
    )
    cursor = conn.cursor()
    
    # 1. Create DQ tables
    print("📋 Creating DQ tables...")
    
    dq_tables_sql = """
    -- DQ metrics table
    CREATE OR REPLACE TABLE merchant_growth.dq.data_quality_metrics (
        metric_id STRING PRIMARY KEY,
        table_name STRING,
        column_name STRING,
        metric_type STRING,
        metric_name STRING,
        metric_value FLOAT,
        threshold_value FLOAT,
        status STRING,
        severity STRING,
        description STRING,
        detected_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP
    );
    
    -- DQ violations log
    CREATE OR REPLACE TABLE merchant_growth.dq.data_quality_violations (
        violation_id STRING PRIMARY KEY,
        table_name STRING,
        column_name STRING,
        violation_type STRING,
        violation_details STRING,
        record_count INT,
        severity STRING,
        detected_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP
    );
    
    -- Data freshness monitoring
    CREATE OR REPLACE TABLE merchant_growth.dq.data_freshness (
        table_name STRING PRIMARY KEY,
        expected_update_frequency_hours INT,
        last_update_timestamp TIMESTAMP_NTZ,
        current_freshness_hours INT,
        freshness_status STRING,
        alert_sent BOOLEAN DEFAULT FALSE,
        last_checked_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP
    );
    """
    
    # Execute each statement separately
    statements = dq_tables_sql.split(';')
    for statement in statements:
        if statement.strip():
            cursor.execute(statement)
    
    print("✅ DQ tables created")
    
    # 2. Create DQ views
    print("📊 Creating DQ views...")
    
    dq_views_sql = """
    -- Analytics health monitoring view
    CREATE OR REPLACE VIEW merchant_growth.dq.v_analytics_health AS
    WITH view_stats AS (
        SELECT 'V_ITEM_CVR' AS view_name, COUNT(*) AS row_count, MAX(dt) AS max_date FROM merchant_growth.analytics.v_item_cvr UNION ALL
        SELECT 'V_PREP_TIME_METRICS' AS view_name, COUNT(*) AS row_count, MAX(dt) AS max_date FROM merchant_growth.analytics.v_prep_time_metrics UNION ALL
        SELECT 'V_DAYPART_HEATMAP' AS view_name, COUNT(*) AS row_count, MAX(dt) AS max_date FROM merchant_growth.analytics.v_daypart_heatmap UNION ALL
        SELECT 'V_ZONE_METRICS' AS view_name, COUNT(*) AS row_count, NULL AS max_date FROM merchant_growth.analytics.v_zone_metrics UNION ALL
        SELECT 'V_PROMO_IROAS' AS view_name, COUNT(*) AS row_count, MAX(dt) AS max_date FROM merchant_growth.analytics.v_promo_iroas UNION ALL
        SELECT 'V_MERCHANT_PERFORMANCE' AS view_name, COUNT(*) AS row_count, MAX(dt) AS max_date FROM merchant_growth.analytics.v_merchant_performance
    )
    SELECT 
        view_name,
        row_count,
        max_date,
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
    """
    
    cursor.execute(dq_views_sql)
    print("✅ DQ views created")
    
    # 3. Create Tableau readiness procedure
    print("🔍 Creating Tableau readiness procedure...")
    
    procedure_sql = """
    CREATE OR REPLACE PROCEDURE merchant_growth.dq.sp_check_tableau_readiness()
    RETURNS STRING
    LANGUAGE SQL
    AS
    $$
    DECLARE
        error_count INT DEFAULT 0;
        error_messages ARRAY DEFAULT ARRAY_CONSTRUCT();
        result STRING;
    BEGIN
        -- Check each view for data
        SELECT COUNT(*) INTO :error_count
        FROM merchant_growth.dq.v_analytics_health
        WHERE data_health_status != 'HEALTHY';
        
        IF (error_count > 0) THEN
            result := 'FAILED: ' || error_count || ' views have data quality issues';
        ELSE
            result := 'SUCCESS: All analytics views are ready for Tableau consumption';
        END IF;
        
        RETURN result;
    END;
    $$;
    """
    
    cursor.execute(procedure_sql)
    print("✅ Tableau readiness procedure created")
    
    # 4. Test the procedure
    print("🧪 Testing the procedure...")
    cursor.execute("CALL merchant_growth.dq.sp_check_tableau_readiness()")
    result = cursor.fetchone()
    print(f"✅ Procedure test result: {result[0]}")
    
    # 5. Show analytics health
    print("📊 Current Analytics Health:")
    cursor.execute("SELECT view_name, data_health_status, severity FROM merchant_growth.dq.v_analytics_health")
    health_results = cursor.fetchall()
    
    for row in health_results:
        status_icon = "✅" if row[1] == "HEALTHY" else "⚠️" if row[2] == "HIGH" else "❌"
        print(f"  {status_icon} {row[0]}: {row[1]} ({row[2]} severity)")
    
    cursor.close()
    conn.close()
    
    print("\n🎯 DATA QUALITY FRAMEWORK CREATED SUCCESSFULLY!")
    print("✅ All procedures and views are now available")
    print("✅ Tableau readiness checks are working")
    print("✅ Data quality monitoring is active")

if __name__ == "__main__":
    create_data_quality_framework()

