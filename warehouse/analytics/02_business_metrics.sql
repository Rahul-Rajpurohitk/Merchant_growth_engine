-- =====================================================
-- BUSINESS METRICS TABLES
-- =====================================================
-- Daily business metrics for reporting and monitoring

USE SCHEMA merchant_growth.analytics;

-- =====================================================
-- 1. DAILY BUSINESS METRICS
-- =====================================================

CREATE OR REPLACE TABLE merchant_growth.analytics.daily_business_metrics (
  metric_date DATE PRIMARY KEY,
  total_orders INT,
  total_revenue NUMBER(12,2),
  total_cm NUMBER(12,2),
  avg_order_value NUMBER(8,2),
  unique_customers INT,
  active_merchants INT,
  avg_delivery_time_minutes FLOAT,
  customer_satisfaction_rate_pct FLOAT,
  
  -- Growth metrics
  orders_growth_pct FLOAT,
  revenue_growth_pct FLOAT,
  customer_growth_pct FLOAT,
  
  -- Efficiency metrics
  cm_margin_pct FLOAT,
  delivery_efficiency_score FLOAT,
  customer_retention_rate_pct FLOAT,
  
  -- Operational metrics
  cancellation_rate_pct FLOAT,
  avg_prep_time_minutes FLOAT,
  peak_hour_utilization_pct FLOAT,
  
  -- Quality metrics
  data_quality_score FLOAT,
  data_freshness_hours INT,
  
  -- Metadata
  calculated_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP,
  data_source STRING DEFAULT 'automated_daily_calculation'
);

-- =====================================================
-- 2. MERCHANT PERFORMANCE METRICS
-- =====================================================

CREATE OR REPLACE TABLE merchant_growth.analytics.merchant_performance_daily (
  metric_date DATE,
  merchant_id STRING,
  merchant_name STRING,
  cuisine_type STRING,
  city STRING,
  state STRING,
  
  -- Daily metrics
  daily_orders INT,
  daily_revenue NUMBER(10,2),
  daily_cm NUMBER(10,2),
  avg_order_value NUMBER(8,2),
  unique_customers INT,
  
  -- Performance metrics
  order_completion_rate_pct FLOAT,
  avg_delivery_time_minutes FLOAT,
  customer_rating_avg FLOAT,
  customer_satisfaction_rate_pct FLOAT,
  
  -- Growth indicators
  orders_vs_prev_week_pct FLOAT,
  revenue_vs_prev_week_pct FLOAT,
  customer_growth_pct FLOAT,
  
  -- Business health
  business_health_score FLOAT,
  performance_category STRING,
  growth_status STRING,
  
  -- Metadata
  calculated_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP,
  
  PRIMARY KEY (metric_date, merchant_id)
);

-- =====================================================
-- 3. CUSTOMER LIFETIME VALUE METRICS
-- =====================================================

CREATE OR REPLACE TABLE merchant_growth.analytics.customer_lifetime_metrics (
  customer_id STRING PRIMARY KEY,
  customer_email STRING,
  customer_since DATE,
  
  -- Lifetime metrics
  total_orders INT,
  total_spent NUMBER(10,2),
  total_cm_contributed NUMBER(10,2),
  avg_order_value NUMBER(8,2),
  
  -- Engagement metrics
  days_since_last_order INT,
  orders_30d INT,
  orders_90d INT,
  orders_365d INT,
  
  -- Value metrics
  estimated_clv NUMBER(10,2),
  customer_tier STRING,
  rfm_segment STRING,
  
  -- Risk indicators
  churn_risk STRING,
  engagement_level STRING,
  growth_potential STRING,
  
  -- Health metrics
  customer_health_score FLOAT,
  satisfaction_rate_pct FLOAT,
  cancellation_rate_pct FLOAT,
  
  -- Metadata
  last_updated_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP
);

-- =====================================================
-- 4. EXPERIMENT PERFORMANCE METRICS
-- =====================================================

CREATE OR REPLACE TABLE merchant_growth.analytics.experiment_performance_daily (
  metric_date DATE,
  experiment_id STRING,
  arm STRING,
  
  -- Sample metrics
  sample_size INT,
  unique_entities INT,
  
  -- Performance metrics
  primary_kpi_value FLOAT,
  primary_kpi_lift_pct FLOAT,
  cuped_adjusted_lift_pct FLOAT,
  
  -- Statistical metrics
  p_value FLOAT,
  confidence_interval_lower FLOAT,
  confidence_interval_upper FLOAT,
  statistical_significance BOOLEAN,
  
  -- Guardrail metrics
  guardrail_violations INT,
  guardrail_status STRING,
  
  -- Business impact
  estimated_revenue_impact NUMBER(12,2),
  estimated_cm_impact NUMBER(12,2),
  
  -- Metadata
  calculated_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP,
  
  PRIMARY KEY (metric_date, experiment_id, arm)
);

-- =====================================================
-- 5. DATA QUALITY METRICS SUMMARY
-- =====================================================

CREATE OR REPLACE TABLE merchant_growth.analytics.data_quality_summary_daily (
  metric_date DATE PRIMARY KEY,
  
  -- Overall metrics
  total_checks INT,
  passed_checks INT,
  warning_checks INT,
  failed_checks INT,
  overall_pass_rate_pct FLOAT,
  
  -- Issue breakdown
  critical_issues INT,
  high_priority_issues INT,
  medium_priority_issues INT,
  low_priority_issues INT,
  
  -- Data freshness
  avg_data_freshness_hours FLOAT,
  stale_tables_count INT,
  very_stale_tables_count INT,
  
  -- Quality trends
  pass_rate_trend STRING, -- improving, stable, declining
  critical_issues_trend STRING,
  
  -- Metadata
  calculated_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP
);

-- =====================================================
-- 6. INDEXES FOR PERFORMANCE (TEMPORARILY DISABLED)
-- =====================================================
-- Note: Indexes are temporarily disabled due to hybrid table compatibility issues
-- They can be re-enabled later when the underlying issue is resolved

-- =====================================================
-- 7. INITIAL DATA SETUP
-- =====================================================

-- Insert initial data quality summary record
INSERT INTO merchant_growth.analytics.data_quality_summary_daily (
  metric_date,
  total_checks,
  passed_checks,
  warning_checks,
  failed_checks,
  overall_pass_rate_pct,
  critical_issues,
  high_priority_issues,
  medium_priority_issues,
  low_priority_issues,
  avg_data_freshness_hours,
  stale_tables_count,
  very_stale_tables_count,
  pass_rate_trend,
  critical_issues_trend
) VALUES (
  CURRENT_DATE(),
  0,
  0,
  0,
  0,
  100.0,
  0,
  0,
  0,
  0,
  0.0,
  0,
  0,
  'stable',
  'stable'
);
