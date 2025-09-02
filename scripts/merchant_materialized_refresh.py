#!/usr/bin/env python3
"""
Refresh Materialized Merchant Tables - SANITIZED VERSION
All credentials replaced with environment variables
"""

import snowflake.connector
import os
from datetime import datetime

def refresh_merchant_dashboard_materialized():
    """Refresh the materialized merchant dashboard table"""
    conn = snowflake.connector.connect(
        user=os.getenv('SNOWFLAKE_USER', 'YOUR_SNOWFLAKE_USERNAME'),
        password=os.getenv('SNOWFLAKE_PASSWORD', 'YOUR_SNOWFLAKE_PASSWORD'),
        account=os.getenv('SNOWFLAKE_ACCOUNT', 'YOUR_SNOWFLAKE_ACCOUNT'),
        warehouse=os.getenv('SNOWFLAKE_WAREHOUSE', 'TRANSFORM_WH'),
        database=os.getenv('SNOWFLAKE_DATABASE', 'MERCHANT_GROWTH')
    )
    cursor = conn.cursor()
    
    # Refresh the materialized table
    refresh_sql = """
    CREATE OR REPLACE TABLE MERCHANT_GROWTH.ANALYTICS.MERCHANT_DASHBOARD_MATERIALIZED AS
    SELECT 
        merchant_id,
        merchant_name,
        cuisine_type,
        city,
        state,
        merchant_rating,
        is_active,
        merchant_since,
        
        -- Current Period Metrics (Last 30 Days)
        orders_30d,
        revenue_30d,
        avg_order_value_30d,
        unique_customers_30d,
        
        -- Growth Metrics
        order_growth_pct,
        revenue_growth_pct,
        customer_growth_pct,
        
        -- All Time Metrics
        total_orders_all_time,
        total_revenue_all_time,
        avg_order_value_all_time,
        total_unique_customers,
        
        -- Quality Metrics
        cancellation_rate_pct,
        satisfaction_rate_pct,
        sla_violation_rate_pct,
        avg_customer_rating,
        rating_satisfaction_pct,
        
        -- Menu Metrics
        total_menu_items,
        popular_items,
        total_photos,
        photo_coverage_pct,
        popular_item_ratio_pct,
        
        -- Operational Metrics
        days_open_per_week,
        
        -- Rankings
        revenue_rank,
        order_volume_rank,
        aov_rank,
        rating_rank,
        customer_rank,
        
        -- Categories
        performance_category,
        growth_status,
        business_health_score,
        
        -- Action Items
        primary_action_item,
        growth_opportunity,
        
        -- Metadata
        analysis_date,
        CURRENT_TIMESTAMP() as last_updated_ts,
        merchant_id as partition_key
        
    FROM MERCHANT_GROWTH.ANALYTICS.V_MERCHANT_DASHBOARD_OVERVIEW
    WHERE is_active = TRUE
    """
    
    cursor.execute(refresh_sql)
    cursor.close()
    conn.close()
    
    print("✅ Merchant dashboard materialized table refreshed")

def refresh_merchant_financial_materialized():
    """Refresh the materialized merchant financial analytics table"""
    conn = snowflake.connector.connect(
        user=os.getenv('SNOWFLAKE_USER', 'YOUR_SNOWFLAKE_USERNAME'),
        password=os.getenv('SNOWFLAKE_PASSWORD', 'YOUR_SNOWFLAKE_PASSWORD'),
        account=os.getenv('SNOWFLAKE_ACCOUNT', 'YOUR_SNOWFLAKE_ACCOUNT'),
        warehouse=os.getenv('SNOWFLAKE_WAREHOUSE', 'TRANSFORM_WH'),
        database=os.getenv('SNOWFLAKE_DATABASE', 'MERCHANT_GROWTH')
    )
    cursor = conn.cursor()
    
    # Refresh the materialized table
    refresh_sql = """
    CREATE OR REPLACE TABLE MERCHANT_GROWTH.ANALYTICS.MERCHANT_FINANCIAL_MATERIALIZED AS
    SELECT 
        merchant_id,
        merchant_name,
        cuisine_type,
        city,
        state,
        
        -- Financial Metrics
        total_revenue_30d,
        total_revenue_prev_30d,
        revenue_growth_pct,
        avg_order_value_30d,
        avg_order_value_prev_30d,
        aov_growth_pct,
        
        -- Profitability Metrics
        estimated_profit_margin_30d,
        estimated_profit_margin_prev_30d,
        margin_improvement_pct,
        
        -- Revenue Breakdown
        revenue_by_category_30d,
        revenue_by_daypart_30d,
        revenue_by_zone_30d,
        
        -- Customer Value
        customer_lifetime_value,
        repeat_customer_rate,
        avg_customer_spend_30d,
        
        -- Pricing Analysis
        price_change_frequency,
        avg_price_change_pct,
        pricing_optimization_score,
        
        -- Growth Indicators
        growth_category,
        revenue_percentile,
        market_position,
        
        -- Metadata
        analysis_date,
        CURRENT_TIMESTAMP() as last_updated_ts,
        merchant_id as partition_key
        
    FROM MERCHANT_GROWTH.ANALYTICS.V_MERCHANT_FINANCIAL_ANALYTICS
    WHERE is_active = TRUE
    """
    
    cursor.execute(refresh_sql)
    cursor.close()
    conn.close()
    
    print("✅ Merchant financial materialized table refreshed")

def refresh_merchant_customer_materialized():
    """Refresh the materialized merchant customer insights table"""
    conn = snowflake.connector.connect(
        user=os.getenv('SNOWFLAKE_USER', 'YOUR_SNOWFLAKE_USERNAME'),
        password=os.getenv('SNOWFLAKE_PASSWORD', 'YOUR_SNOWFLAKE_PASSWORD'),
        account=os.getenv('SNOWFLAKE_ACCOUNT', 'YOUR_SNOWFLAKE_ACCOUNT'),
        warehouse=os.getenv('SNOWFLAKE_WAREHOUSE', 'TRANSFORM_WH'),
        database=os.getenv('SNOWFLAKE_DATABASE', 'MERCHANT_GROWTH')
    )
    cursor = conn.cursor()
    
    # Refresh the materialized table
    refresh_sql = """
    CREATE OR REPLACE TABLE MERCHANT_GROWTH.ANALYTICS.MERCHANT_CUSTOMER_MATERIALIZED AS
    SELECT 
        merchant_id,
        merchant_name,
        cuisine_type,
        city,
        state,
        
        -- Customer Metrics
        total_customers_30d,
        new_customers_30d,
        repeat_customers_30d,
        customer_retention_rate,
        
        -- RFM Analysis
        recency_score,
        frequency_score,
        monetary_score,
        rfm_segment,
        
        -- Customer Behavior
        avg_orders_per_customer,
        avg_customer_lifetime_days,
        customer_churn_risk,
        
        -- Satisfaction Metrics
        avg_rating,
        rating_distribution,
        complaint_rate,
        satisfaction_score,
        
        -- Customer Segments
        customer_tier,
        loyalty_status,
        engagement_level,
        
        -- Metadata
        analysis_date,
        CURRENT_TIMESTAMP() as last_updated_ts,
        merchant_id as partition_key
        
    FROM MERCHANT_GROWTH.ANALYTICS.V_MERCHANT_CUSTOMER_INSIGHTS
    WHERE is_active = TRUE
    """
    
    cursor.execute(refresh_sql)
    cursor.close()
    conn.close()
    
    print("✅ Merchant customer materialized table refreshed")

def refresh_all_merchant_materialized():
    """Refresh all materialized merchant tables"""
    print("🔄 REFRESHING ALL MERCHANT MATERIALIZED TABLES")
    print("=" * 60)
    print(f"⏰ Time: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
    
    try:
        # Refresh all materialized tables
        refresh_merchant_dashboard_materialized()
        refresh_merchant_financial_materialized()
        refresh_merchant_customer_materialized()
        
        print("\n🎯 ALL MERCHANT MATERIALIZED TABLES REFRESHED SUCCESSFULLY!")
        print("=" * 60)
        
    except Exception as e:
        print(f"❌ Error refreshing materialized tables: {e}")
        raise

if __name__ == "__main__":
    refresh_all_merchant_materialized()
