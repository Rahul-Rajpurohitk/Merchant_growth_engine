-- =====================================================
-- NOTEBOOK OUTPUTS WAREHOUSE
-- =====================================================
-- Store formatted results from analysis notebooks
-- Enables dashboarding, alerting, and historical tracking

USE DATABASE MERCHANT_GROWTH;
USE SCHEMA ANALYTICS;

-- =====================================================
-- POWER ANALYSIS RESULTS
-- =====================================================

CREATE OR REPLACE TABLE power_analysis_results (
    analysis_id STRING DEFAULT UUID_STRING(),
    analysis_date DATE DEFAULT CURRENT_DATE(),
    analysis_timestamp TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    
    -- Analysis parameters
    baseline_conversion FLOAT,
    alpha FLOAT,
    power FLOAT,
    cuped_var_reduction FLOAT,
    design_effect FLOAT,
    
    -- Results
    mde_target_pp FLOAT,
    n_per_arm_needed INTEGER,
    total_n_needed INTEGER,
    
    -- Alternative scenario
    n_per_arm_given INTEGER,
    mde_achievable_pp FLOAT,
    
    -- Metadata
    notebook_version STRING DEFAULT '01_power_and_mde',
    created_by STRING DEFAULT CURRENT_USER(),
    
    PRIMARY KEY (analysis_id)
);

-- =====================================================
-- A/B TEST RESULTS
-- =====================================================

CREATE OR REPLACE TABLE ab_test_results (
    test_id STRING DEFAULT UUID_STRING(),
    analysis_date DATE DEFAULT CURRENT_DATE(),
    analysis_timestamp TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    
    -- Test metadata
    experiment_name STRING,
    variant_name STRING,
    start_date DATE,
    end_date DATE,
    
    -- Sample sizes
    n_control INTEGER,
    n_treatment INTEGER,
    
    -- Conversion rates
    conv_rate_control FLOAT,
    conv_rate_treatment FLOAT,
    
    -- Statistical results
    lift_absolute_pp FLOAT,
    lift_relative_pct FLOAT,
    p_value FLOAT,
    confidence_interval_lower FLOAT,
    confidence_interval_upper FLOAT,
    is_significant BOOLEAN,
    
    -- CUPED results (if applicable)
    cuped_lift_absolute_pp FLOAT,
    cuped_lift_relative_pct FLOAT,
    cuped_p_value FLOAT,
    cuped_is_significant BOOLEAN,
    
    -- Metadata
    notebook_version STRING DEFAULT '02_ab_test_readout',
    created_by STRING DEFAULT CURRENT_USER(),
    
    PRIMARY KEY (test_id)
);

-- =====================================================
-- UPLIFT MODELING RESULTS
-- =====================================================

CREATE OR REPLACE TABLE uplift_model_results (
    model_id STRING DEFAULT UUID_STRING(),
    analysis_date DATE DEFAULT CURRENT_DATE(),
    analysis_timestamp TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    
    -- Model parameters
    model_type STRING, -- 'tlearner', 'slearner', 'xlearner'
    treatment_column STRING,
    outcome_column STRING,
    
    -- Model performance
    auc_score FLOAT,
    qini_score FLOAT,
    uplift_at_k FLOAT,
    
    -- Feature importance (top 10)
    top_features ARRAY,
    feature_importance_scores ARRAY,
    
    -- Decile analysis
    decile_1_uplift FLOAT,
    decile_2_uplift FLOAT,
    decile_3_uplift FLOAT,
    decile_4_uplift FLOAT,
    decile_5_uplift FLOAT,
    decile_6_uplift FLOAT,
    decile_7_uplift FLOAT,
    decile_8_uplift FLOAT,
    decile_9_uplift FLOAT,
    decile_10_uplift FLOAT,
    
    -- Metadata
    notebook_version STRING DEFAULT '04_uplift_modeling',
    created_by STRING DEFAULT CURRENT_USER(),
    
    PRIMARY KEY (model_id)
);

-- =====================================================
-- MENU OPTIMIZATION RESULTS
-- =====================================================

CREATE OR REPLACE TABLE menu_optimization_results (
    optimization_id STRING DEFAULT UUID_STRING(),
    analysis_date DATE DEFAULT CURRENT_DATE(),
    analysis_timestamp TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    
    -- Optimization parameters
    merchant_id STRING,
    optimization_type STRING, -- 'revenue', 'margin', 'conversion'
    constraint_type STRING, -- 'budget', 'inventory', 'menu_size'
    constraint_value FLOAT,
    
    -- Current vs optimized
    current_revenue FLOAT,
    optimized_revenue FLOAT,
    revenue_lift_pct FLOAT,
    
    current_margin FLOAT,
    optimized_margin FLOAT,
    margin_lift_pct FLOAT,
    
    -- Item recommendations
    items_to_add ARRAY,
    items_to_remove ARRAY,
    items_to_modify ARRAY,
    
    -- Expected impact
    expected_revenue_impact FLOAT,
    expected_margin_impact FLOAT,
    confidence_level FLOAT,
    
    -- Metadata
    notebook_version STRING DEFAULT '06_menu_optimizer',
    created_by STRING DEFAULT CURRENT_USER(),
    
    PRIMARY KEY (optimization_id)
);

-- =====================================================
-- NBA RECOMMENDATION RESULTS
-- =====================================================

CREATE OR REPLACE TABLE nba_recommendations (
    recommendation_id STRING DEFAULT UUID_STRING(),
    analysis_date DATE DEFAULT CURRENT_DATE(),
    analysis_timestamp TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    
    -- Merchant context
    merchant_id STRING,
    merchant_segment STRING,
    current_performance_tier STRING,
    
    -- Recommendation details
    recommendation_type STRING, -- 'pricing', 'promotion', 'menu', 'operations'
    recommendation_priority INTEGER, -- 1-5 scale
    expected_impact_score FLOAT, -- 0-1 scale
    
    -- Specific recommendations
    action_description STRING,
    action_parameters OBJECT, -- JSON with specific parameters
    expected_outcome STRING,
    
    -- Impact estimates
    expected_revenue_lift_pct FLOAT,
    expected_margin_lift_pct FLOAT,
    expected_conversion_lift_pp FLOAT,
    confidence_interval FLOAT,
    
    -- Implementation details
    implementation_effort STRING, -- 'low', 'medium', 'high'
    time_to_implement_days INTEGER,
    cost_to_implement FLOAT,
    
    -- Metadata
    notebook_version STRING DEFAULT '07_nba_recommender',
    created_by STRING DEFAULT CURRENT_USER(),
    
    PRIMARY KEY (recommendation_id)
);

-- =====================================================
-- ANALYSIS EXECUTION LOG
-- =====================================================

CREATE OR REPLACE TABLE analysis_execution_log (
    execution_id STRING DEFAULT UUID_STRING(),
    execution_date DATE DEFAULT CURRENT_DATE(),
    execution_timestamp TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    
    -- Execution details
    notebook_name STRING,
    notebook_version STRING,
    execution_status STRING, -- 'success', 'failed', 'partial'
    
    -- Performance metrics
    execution_time_seconds FLOAT,
    memory_usage_mb FLOAT,
    snowflake_credits_used FLOAT,
    
    -- Error details (if failed)
    error_message STRING,
    error_traceback STRING,
    
    -- Output summary
    records_processed INTEGER,
    results_generated INTEGER,
    
    -- Metadata
    executed_by STRING DEFAULT CURRENT_USER(),
    environment STRING DEFAULT 'development',
    
    PRIMARY KEY (execution_id)
);

-- =====================================================
-- INDEXES FOR PERFORMANCE
-- =====================================================

-- Power analysis by date
CREATE OR REPLACE INDEX idx_power_analysis_date 
ON power_analysis_results (analysis_date);

-- A/B tests by experiment
CREATE OR REPLACE INDEX idx_ab_test_experiment 
ON ab_test_results (experiment_name, analysis_date);

-- Uplift models by type
CREATE OR REPLACE INDEX idx_uplift_model_type 
ON uplift_model_results (model_type, analysis_date);

-- Menu optimizations by merchant
CREATE OR REPLACE INDEX idx_menu_opt_merchant 
ON menu_optimization_results (merchant_id, analysis_date);

-- NBA recommendations by merchant and type
CREATE OR REPLACE INDEX idx_nba_merchant_type 
ON nba_recommendations (merchant_id, recommendation_type, analysis_date);

-- Execution log by notebook
CREATE OR REPLACE INDEX idx_execution_notebook 
ON analysis_execution_log (notebook_name, execution_date);

-- =====================================================
-- SAMPLE DATA INSERTION
-- =====================================================

-- Insert sample power analysis result
INSERT INTO power_analysis_results (
    baseline_conversion, alpha, power, cuped_var_reduction, design_effect,
    mde_target_pp, n_per_arm_needed, total_n_needed,
    n_per_arm_given, mde_achievable_pp
) VALUES (
    0.08, 0.05, 0.80, 0.30, 1.00,
    0.008, 12637, 25274,
    28000, 0.0054
);

-- Insert sample A/B test result
INSERT INTO ab_test_results (
    experiment_name, variant_name, start_date, end_date,
    n_control, n_treatment, conv_rate_control, conv_rate_treatment,
    lift_absolute_pp, lift_relative_pct, p_value, is_significant
) VALUES (
    'Menu_Price_Test', 'Treatment', '2024-01-01', '2024-01-31',
    5000, 5000, 0.085, 0.092,
    0.007, 8.24, 0.023, TRUE
);

-- Insert sample NBA recommendation
INSERT INTO nba_recommendations (
    merchant_id, merchant_segment, recommendation_type, recommendation_priority,
    action_description, expected_revenue_lift_pct, implementation_effort
) VALUES (
    'merchant_001', 'High_Value', 'pricing', 1,
    'Increase menu item prices by 5% for premium items', 3.2, 'low'
);

-- =====================================================
-- VIEWS FOR DASHBOARDING
-- =====================================================

-- Recent analysis summary
CREATE OR REPLACE VIEW v_recent_analysis_summary AS
SELECT 
    analysis_date,
    COUNT(DISTINCT CASE WHEN notebook_version = '01_power_and_mde' THEN analysis_id END) as power_analyses,
    COUNT(DISTINCT CASE WHEN notebook_version = '02_ab_test_readout' THEN test_id END) as ab_tests,
    COUNT(DISTINCT CASE WHEN notebook_version = '04_uplift_modeling' THEN model_id END) as uplift_models,
    COUNT(DISTINCT CASE WHEN notebook_version = '06_menu_optimizer' THEN optimization_id END) as menu_optimizations,
    COUNT(DISTINCT CASE WHEN notebook_version = '07_nba_recommender' THEN recommendation_id END) as nba_recommendations
FROM (
    SELECT analysis_date, analysis_id, notebook_version FROM power_analysis_results
    UNION ALL
    SELECT analysis_date, test_id, notebook_version FROM ab_test_results
    UNION ALL
    SELECT analysis_date, model_id, notebook_version FROM uplift_model_results
    UNION ALL
    SELECT analysis_date, optimization_id, notebook_version FROM menu_optimization_results
    UNION ALL
    SELECT analysis_date, recommendation_id, notebook_version FROM nba_recommendations
)
GROUP BY analysis_date
ORDER BY analysis_date DESC;

-- High-impact recommendations
CREATE OR REPLACE VIEW v_high_impact_recommendations AS
SELECT 
    merchant_id,
    recommendation_type,
    action_description,
    expected_revenue_lift_pct,
    expected_margin_lift_pct,
    implementation_effort,
    recommendation_priority,
    analysis_date
FROM nba_recommendations
WHERE expected_revenue_lift_pct > 2.0  -- 2%+ revenue lift
  AND implementation_effort IN ('low', 'medium')
  AND recommendation_priority <= 3
ORDER BY expected_revenue_lift_pct DESC, analysis_date DESC;

-- A/B test performance summary
CREATE OR REPLACE VIEW v_ab_test_performance AS
SELECT 
    experiment_name,
    COUNT(*) as total_tests,
    AVG(lift_absolute_pp) as avg_lift_pp,
    AVG(lift_relative_pct) as avg_lift_pct,
    COUNT(CASE WHEN is_significant THEN 1 END) as significant_tests,
    COUNT(CASE WHEN is_significant THEN 1 END) * 100.0 / COUNT(*) as significance_rate
FROM ab_test_results
GROUP BY experiment_name
ORDER BY avg_lift_pct DESC;

-- =====================================================
-- STORED PROCEDURE FOR AUTOMATED INSERTS
-- =====================================================

CREATE OR REPLACE PROCEDURE sp_log_analysis_execution(
    notebook_name STRING,
    execution_status STRING,
    execution_time_seconds FLOAT,
    records_processed INTEGER DEFAULT 0,
    results_generated INTEGER DEFAULT 0,
    error_message STRING DEFAULT NULL
)
RETURNS STRING
LANGUAGE SQL
AS
$$
DECLARE
    execution_id STRING;
BEGIN
    -- Generate execution ID
    execution_id := UUID_STRING();
    
    -- Insert execution log
    INSERT INTO analysis_execution_log (
        execution_id,
        notebook_name,
        execution_status,
        execution_time_seconds,
        records_processed,
        results_generated,
        error_message
    ) VALUES (
        execution_id,
        notebook_name,
        execution_status,
        execution_time_seconds,
        records_processed,
        results_generated,
        error_message
    );
    
    RETURN execution_id;
END;
$$;

-- =====================================================
-- GRANTS
-- =====================================================

-- Grant access to analysts
GRANT SELECT, INSERT, UPDATE ON ALL TABLES IN SCHEMA analytics TO ROLE ROLE_ANALYST;
GRANT SELECT ON ALL VIEWS IN SCHEMA analytics TO ROLE ROLE_ANALYST;
GRANT USAGE ON PROCEDURE sp_log_analysis_execution(STRING, STRING, FLOAT, INTEGER, INTEGER, STRING) TO ROLE ROLE_ANALYST;

-- Grant read access to BI users
GRANT SELECT ON ALL TABLES IN SCHEMA analytics TO ROLE ROLE_BI;
GRANT SELECT ON ALL VIEWS IN SCHEMA analytics TO ROLE ROLE_BI;
