-- =====================================================
-- CREATE ANALYTICS SCHEMA FOR NOTEBOOK RESULTS
-- =====================================================

-- Create analytics schema
CREATE SCHEMA IF NOT EXISTS merchant_growth.analytics;

-- Create tables for storing notebook results
CREATE TABLE IF NOT EXISTS merchant_growth.analytics.power_analysis_results (
    analysis_date TIMESTAMP_NTZ,
    baseline_conversion FLOAT,
    alpha FLOAT,
    power FLOAT,
    cuped_var_reduction FLOAT,
    mde_target_pp FLOAT,
    n_per_arm_needed INTEGER,
    total_n_needed INTEGER,
    n_per_arm_given INTEGER,
    mde_achievable_pp FLOAT,
    created_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

CREATE TABLE IF NOT EXISTS merchant_growth.analytics.ab_test_results (
    analysis_date TIMESTAMP_NTZ,
    experiment_name VARCHAR(100),
    variant_name VARCHAR(50),
    control_n INTEGER,
    treatment_n INTEGER,
    control_conversions INTEGER,
    treatment_conversions INTEGER,
    control_conv_rate FLOAT,
    treatment_conv_rate FLOAT,
    lift_absolute_pp FLOAT,
    lift_relative_pct FLOAT,
    p_value FLOAT,
    is_significant BOOLEAN,
    confidence_interval_lower FLOAT,
    confidence_interval_upper FLOAT,
    created_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

CREATE TABLE IF NOT EXISTS merchant_growth.analytics.merchant_analysis_results (
    analysis_date TIMESTAMP_NTZ,
    total_merchants INTEGER,
    avg_conversion_rate FLOAT,
    avg_order_value FLOAT,
    total_revenue FLOAT,
    avg_customer_ltv FLOAT,
    created_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

CREATE TABLE IF NOT EXISTS merchant_growth.analytics.merchant_performance_details (
    analysis_date TIMESTAMP_NTZ,
    merchant_id VARCHAR(50),
    total_orders INTEGER,
    avg_order_value FLOAT,
    completed_orders INTEGER,
    unique_customers INTEGER,
    conversion_rate FLOAT,
    revenue FLOAT,
    customer_ltv FLOAT,
    created_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

CREATE TABLE IF NOT EXISTS merchant_growth.analytics.uplift_analysis_results (
    analysis_date TIMESTAMP_NTZ,
    sample_size INTEGER,
    control_conversion_rate FLOAT,
    treatment_conversion_rate FLOAT,
    treatment_effect FLOAT,
    avg_uplift_score FLOAT,
    positive_uplift_count INTEGER,
    uplift_score_mean FLOAT,
    uplift_score_std FLOAT,
    uplift_score_min FLOAT,
    uplift_score_max FLOAT,
    created_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

CREATE TABLE IF NOT EXISTS merchant_growth.analytics.uplift_merchant_scores (
    analysis_date TIMESTAMP_NTZ,
    merchant_id VARCHAR(50),
    uplift_score FLOAT,
    treatment_assigned BOOLEAN,
    conversion BOOLEAN,
    created_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

CREATE TABLE IF NOT EXISTS merchant_growth.analytics.did_analysis_results (
    analysis_date TIMESTAMP_NTZ,
    control_pre_treatment FLOAT,
    treatment_pre_treatment FLOAT,
    control_post_treatment FLOAT,
    treatment_post_treatment FLOAT,
    treatment_effect FLOAT,
    std_error FLOAT,
    t_stat FLOAT,
    p_value FLOAT,
    is_significant BOOLEAN,
    created_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

-- Create views for easy access to latest results
CREATE OR REPLACE VIEW merchant_growth.analytics.v_latest_power_analysis AS
SELECT * FROM merchant_growth.analytics.power_analysis_results
WHERE analysis_date = (SELECT MAX(analysis_date) FROM merchant_growth.analytics.power_analysis_results);

CREATE OR REPLACE VIEW merchant_growth.analytics.v_latest_ab_test_results AS
SELECT * FROM merchant_growth.analytics.ab_test_results
WHERE analysis_date = (SELECT MAX(analysis_date) FROM merchant_growth.analytics.ab_test_results);

CREATE OR REPLACE VIEW merchant_growth.analytics.v_latest_merchant_analysis AS
SELECT * FROM merchant_growth.analytics.merchant_analysis_results
WHERE analysis_date = (SELECT MAX(analysis_date) FROM merchant_growth.analytics.merchant_analysis_results);

CREATE OR REPLACE VIEW merchant_growth.analytics.v_latest_uplift_analysis AS
SELECT * FROM merchant_growth.analytics.uplift_analysis_results
WHERE analysis_date = (SELECT MAX(analysis_date) FROM merchant_growth.analytics.uplift_analysis_results);

CREATE OR REPLACE VIEW merchant_growth.analytics.v_latest_did_analysis AS
SELECT * FROM merchant_growth.analytics.did_analysis_results
WHERE analysis_date = (SELECT MAX(analysis_date) FROM merchant_growth.analytics.did_analysis_results);

-- Create summary view
CREATE OR REPLACE VIEW merchant_growth.analytics.v_analysis_summary AS
SELECT 
    'Power Analysis' as analysis_type,
    analysis_date,
    'Sample size needed: ' || n_per_arm_needed || ' per arm' as key_insight,
    mde_achievable_pp as metric_value
FROM merchant_growth.analytics.power_analysis_results
WHERE analysis_date = (SELECT MAX(analysis_date) FROM merchant_growth.analytics.power_analysis_results)

UNION ALL

SELECT 
    'A/B Test Results' as analysis_type,
    analysis_date,
    'Lift: ' || ROUND(lift_absolute_pp * 100, 2) || 'pp (' || ROUND(lift_relative_pct * 100, 1) || '%)' as key_insight,
    p_value as metric_value
FROM merchant_growth.analytics.ab_test_results
WHERE analysis_date = (SELECT MAX(analysis_date) FROM merchant_growth.analytics.ab_test_results)

UNION ALL

SELECT 
    'Merchant Analysis' as analysis_type,
    analysis_date,
    'Total Revenue: $' || ROUND(total_revenue, 0) as key_insight,
    avg_conversion_rate as metric_value
FROM merchant_growth.analytics.merchant_analysis_results
WHERE analysis_date = (SELECT MAX(analysis_date) FROM merchant_growth.analytics.merchant_analysis_results)

UNION ALL

SELECT 
    'Uplift Analysis' as analysis_type,
    analysis_date,
    'Positive uplift merchants: ' || positive_uplift_count as key_insight,
    treatment_effect as metric_value
FROM merchant_growth.analytics.uplift_analysis_results
WHERE analysis_date = (SELECT MAX(analysis_date) FROM merchant_growth.analytics.uplift_analysis_results)

UNION ALL

SELECT 
    'DiD Analysis' as analysis_type,
    analysis_date,
    'Treatment effect: ' || ROUND(treatment_effect * 100, 2) || 'pp' as key_insight,
    p_value as metric_value
FROM merchant_growth.analytics.did_analysis_results
WHERE analysis_date = (SELECT MAX(analysis_date) FROM merchant_growth.analytics.did_analysis_results);

-- Grant permissions
GRANT USAGE ON SCHEMA merchant_growth.analytics TO ROLE ROLE_ANALYST;
GRANT USAGE ON SCHEMA merchant_growth.analytics TO ROLE ROLE_BI;
GRANT SELECT, INSERT, UPDATE ON ALL TABLES IN SCHEMA merchant_growth.analytics TO ROLE ROLE_ANALYST;
GRANT SELECT ON ALL TABLES IN SCHEMA merchant_growth.analytics TO ROLE ROLE_BI;
GRANT SELECT ON ALL VIEWS IN SCHEMA merchant_growth.analytics TO ROLE ROLE_ANALYST;
GRANT SELECT ON ALL VIEWS IN SCHEMA merchant_growth.analytics TO ROLE ROLE_BI;
