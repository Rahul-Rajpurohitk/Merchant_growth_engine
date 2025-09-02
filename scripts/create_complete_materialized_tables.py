#!/usr/bin/env python3
"""
Create Complete Materialized Merchant Tables - ALL Analytics Included
"""

import snowflake.connector
import os
from datetime import datetime

def create_complete_materialized_tables():
    """Create materialized tables with ALL analytics from original views"""
    
    print("🚀 CREATING COMPLETE MATERIALIZED MERCHANT TABLES")
    print("=" * 70)
    print("📊 Including ALL analytics from original views - no data loss!")
    print("=" * 70)
    
    # Connect to Snowflake
    conn = snowflake.connector.connect(
        user=os.getenv('SNOWFLAKE_USER', 'YOUR_SNOWFLAKE_USERNAME'),
        password=os.getenv('SNOWFLAKE_PASSWORD', 'YOUR_SNOWFLAKE_PASSWORD'),
        account=os.getenv('SNOWFLAKE_ACCOUNT', 'YOUR_SNOWFLAKE_ACCOUNT'),
        warehouse=os.getenv('SNOWFLAKE_WAREHOUSE', 'TRANSFORM_WH'),
        database=os.getenv('SNOWFLAKE_DATABASE', 'MERCHANT_GROWTH')
    )
    cursor = conn.cursor()
    
    # Create complete materialized merchant dashboard table
    print("📊 Creating complete merchant dashboard table...")
    
    complete_dashboard_sql = """
    CREATE OR REPLACE TABLE MERCHANT_GROWTH.ANALYTICS.MERCHANT_DASHBOARD_COMPLETE AS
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
        
        -- Previous Period Metrics (30-60 Days Ago) for Growth Calculation
        orders_prev_30d,
        revenue_prev_30d,
        avg_order_value_prev_30d,
        unique_customers_prev_30d,
        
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
        total_cancellations,
        positive_orders,
        sla_violations,
        cancellation_rate_pct,
        satisfaction_rate_pct,
        sla_violation_rate_pct,
        avg_customer_rating,
        total_ratings,
        positive_ratings,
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
        
        -- Analysis Date
        analysis_date,
        CURRENT_TIMESTAMP() as last_updated_ts,
        merchant_id as partition_key
        
    FROM MERCHANT_GROWTH.ANALYTICS.V_MERCHANT_DASHBOARD_OVERVIEW
    WHERE is_active = TRUE
    """
    
    cursor.execute(complete_dashboard_sql)
    print("✅ Complete merchant dashboard table created")
    
    # Create complete materialized financial analytics table
    print("📊 Creating complete financial analytics table...")
    
    complete_financial_sql = """
    CREATE OR REPLACE TABLE MERCHANT_GROWTH.ANALYTICS.MERCHANT_FINANCIAL_COMPLETE AS
    SELECT 
        merchant_id,
        merchant_name,
        cuisine_type,
        city,
        state,
        merchant_rating,
        is_active,
        
        -- Revenue Analysis
        total_orders,
        gross_revenue,
        total_discounts,
        total_delivery_fees,
        total_taxes,
        net_revenue,
        total_cm_revenue,
        
        -- Cost Analysis
        delivery_costs,
        promotional_costs,
        
        -- Profitability Metrics
        profit_margin_pct,
        cm_margin_pct,
        discount_rate_pct,
        
        -- Revenue Efficiency
        revenue_per_order,
        revenue_per_customer,
        revenue_per_menu_item,
        
        -- Customer Metrics
        unique_customers,
        orders_per_customer,
        customer_value_category,
        
        -- Time-based Revenue
        orders_7d,
        revenue_7d,
        orders_30d,
        revenue_30d,
        orders_90d,
        revenue_90d,
        orders_prev_30d,
        revenue_prev_30d,
        
        -- Growth Metrics
        order_growth_pct,
        revenue_growth_pct,
        
        -- Menu Financial Performance
        total_menu_items,
        avg_menu_item_price,
        menu_item_revenue,
        
        -- Zone Financial Performance
        delivery_zones,
        avg_delivery_fee,
        total_delivery_fee_revenue,
        
        -- Quality Metrics
        cancellations,
        positive_orders,
        avg_customer_rating,
        
        -- Categories
        profitability_category,
        revenue_category,
        aov_category,
        
        -- Rankings
        revenue_rank,
        profitability_rank,
        growth_rank,
        financial_rank,
        
        -- Scores
        financial_health_score,
        financial_status,
        
        -- Insights
        primary_financial_opportunity,
        revenue_optimization_insight,
        cost_management_insight,
        recent_performance_trend,
        
        -- Analysis Date
        analysis_date,
        CURRENT_TIMESTAMP() as last_updated_ts,
        merchant_id as partition_key
        
    FROM MERCHANT_GROWTH.ANALYTICS.V_MERCHANT_FINANCIAL_ANALYTICS
    WHERE is_active = TRUE
    """
    
    cursor.execute(complete_financial_sql)
    print("✅ Complete financial analytics table created")
    
    # Create complete materialized customer insights table
    print("📊 Creating complete customer insights table...")
    
    complete_customer_sql = """
    CREATE OR REPLACE TABLE MERCHANT_GROWTH.ANALYTICS.MERCHANT_CUSTOMER_COMPLETE AS
    SELECT 
        merchant_id,
        merchant_name,
        cuisine_type,
        user_id,
        first_name,
        last_name,
        email,
        customer_city,
        customer_state,
        customer_since,
        
        -- Order Behavior
        total_orders,
        completed_orders,
        canceled_orders,
        
        -- Revenue Behavior
        total_spent,
        avg_order_value,
        max_order_value,
        min_order_value,
        
        -- Time-based Behavior
        first_order_date,
        last_order_date,
        customer_lifetime_days,
        avg_days_between_orders,
        days_since_last_order,
        
        -- Recent Activity
        orders_7d,
        orders_30d,
        orders_90d,
        orders_365d,
        
        -- Rating Behavior
        total_ratings_given,
        avg_rating_given,
        positive_ratings_given,
        
        -- Order Patterns
        avg_order_hour,
        most_common_order_day,
        most_common_order_hour,
        meal_preference,
        
        -- Delivery Preferences
        delivery_zones_used,
        avg_delivery_fee_paid,
        
        -- RFM Scores
        recency_score,
        frequency_score,
        monetary_score,
        
        -- Segmentation
        customer_segment,
        customer_tier,
        engagement_level,
        satisfaction_level,
        
        -- Value Metrics
        estimated_clv,
        customer_health_score,
        
        -- Risk Assessment
        churn_risk,
        retention_probability,
        
        -- Recommendations
        recommended_action,
        
        -- Analysis Date
        analysis_date,
        CURRENT_TIMESTAMP() as last_updated_ts,
        merchant_id as partition_key
        
    FROM MERCHANT_GROWTH.ANALYTICS.V_MERCHANT_CUSTOMER_INSIGHTS
    WHERE is_active = TRUE
    """
    
    cursor.execute(complete_customer_sql)
    print("✅ Complete customer insights table created")
    
    # Test the complete materialized tables
    print("\n📊 Testing complete materialized tables...")
    
    tables = [
        ('MERCHANT_DASHBOARD_COMPLETE', 'Dashboard'),
        ('MERCHANT_FINANCIAL_COMPLETE', 'Financial'),
        ('MERCHANT_CUSTOMER_COMPLETE', 'Customer')
    ]
    
    for table_name, description in tables:
        cursor.execute(f"SELECT COUNT(*) FROM MERCHANT_GROWTH.ANALYTICS.{table_name}")
        count = cursor.fetchone()[0]
        print(f"✅ {description}: {count:,} records")
    
    cursor.close()
    conn.close()
    
    print("\n🎯 COMPLETE MATERIALIZED TABLES CREATED!")
    print("=" * 70)
    print("📊 Benefits:")
    print("✅ ALL analytics preserved (no data loss)")
    print("✅ Pre-computed results (fast Tableau extracts)")
    print("✅ Automated refresh via DAGs")
    print("✅ Individual customer data included")
    print("✅ Complete financial breakdowns")
    print("✅ All rankings, scores, and insights")
    print("\n🚀 Next: Create Tableau data sources pointing to these complete tables")

if __name__ == "__main__":
    create_complete_materialized_tables()
