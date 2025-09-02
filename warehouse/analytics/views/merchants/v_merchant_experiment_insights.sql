-- =====================================================
-- MERCHANT EXPERIMENT INSIGHTS
-- =====================================================
-- Experiment analytics for merchant optimization and growth
-- A/B testing results, feature adoption, and experimentation insights

CREATE OR REPLACE VIEW MERCHANT_GROWTH.ANALYTICS.V_MERCHANT_EXPERIMENT_INSIGHTS AS
WITH experiment_data AS (
  SELECT
    m.merchant_id,
    m.merchant_name,
    m.cuisine_type,
    m.city,
    m.state,
    m.rating as merchant_rating,
    m.is_active,
    
    -- Experiment Participation (placeholder for future)
    0 as total_experiments_participated,
    0 as active_experiments,
    0 as completed_experiments,
    
    -- Experiment Assignments (placeholder for future)
    0 as total_assignments,
    0 as control_assignments,
    0 as treatment_assignments,
    
    -- KPI Performance (placeholder for future)
    0 as total_kpi_days,
    0 as avg_kpi_performance,
    0 as control_kpi_days,
    0 as control_avg_kpi,
    0 as treatment_kpi_days,
    0 as treatment_avg_kpi,
    
    -- Guardrail Events (placeholder for future)
    0 as total_guardrail_events,
    0 as pause_events,
    0 as resume_events,
    
    -- Feature Flags (placeholder for future)
    0 as total_feature_flags,
    0 as enabled_features,
    0 as avg_feature_rollout,
    
    -- Business Performance During Experiments
    COUNT(DISTINCT o.order_id) as total_orders_during_experiments,
    SUM(CASE WHEN o.canceled = FALSE THEN o.total ELSE 0 END) as revenue_during_experiments,
    AVG(CASE WHEN o.canceled = FALSE THEN o.total ELSE NULL END) as avg_order_value_during_experiments,
    COUNT(DISTINCT o.user_id) as unique_customers_during_experiments,
    
    -- Current date for analysis
    CURRENT_DATE() as analysis_date
    
  FROM MERCHANT_GROWTH.CORE.MERCHANTS m
  LEFT JOIN MERCHANT_GROWTH.CORE.ORDERS o ON m.merchant_id = o.merchant_id
  
  WHERE m.is_active = TRUE
  GROUP BY 1,2,3,4,5,6,7
),

experiment_analysis AS (
  SELECT
    *,
    -- Experiment Participation Rate
    CASE 
      WHEN total_experiments_participated >= 5 THEN 'High Participation'
      WHEN total_experiments_participated >= 3 THEN 'Moderate Participation'
      WHEN total_experiments_participated >= 1 THEN 'Low Participation'
      ELSE 'No Participation'
    END as experiment_participation_level,
    
    -- Treatment vs Control Balance
    CASE 
      WHEN control_assignments > 0 AND treatment_assignments > 0 THEN
        ROUND(treatment_assignments * 100.0 / (control_assignments + treatment_assignments), 2)
      ELSE NULL 
    END as treatment_allocation_pct,
    
    -- Experiment Impact Analysis
    CASE 
      WHEN control_avg_kpi > 0 AND treatment_avg_kpi > 0 THEN
        ROUND((treatment_avg_kpi - control_avg_kpi) * 100.0 / control_avg_kpi, 2)
      ELSE NULL 
    END as kpi_lift_pct,
    
    -- Statistical Significance (simplified)
    CASE 
      WHEN control_kpi_days >= 7 AND treatment_kpi_days >= 7 AND 
           ABS(treatment_avg_kpi - control_avg_kpi) > control_avg_kpi * 0.1 THEN 'Likely Significant'
      WHEN control_kpi_days >= 7 AND treatment_kpi_days >= 7 THEN 'Not Significant'
      ELSE 'Insufficient Data'
    END as statistical_significance,
    
    -- Experiment Success Rate
    CASE 
      WHEN kpi_lift_pct > 10 AND statistical_significance = 'Likely Significant' THEN 'High Success'
      WHEN kpi_lift_pct > 5 AND statistical_significance = 'Likely Significant' THEN 'Moderate Success'
      WHEN kpi_lift_pct > 0 THEN 'Low Success'
      WHEN kpi_lift_pct < 0 THEN 'Negative Impact'
      ELSE 'No Impact'
    END as experiment_success_level,
    
    -- Feature Adoption Rate
    CASE 
      WHEN total_feature_flags > 0 THEN
        ROUND(enabled_features * 100.0 / total_feature_flags, 2)
      ELSE 0 
    END as feature_adoption_rate_pct,
    
    -- Guardrail Health
    CASE 
      WHEN total_guardrail_events = 0 THEN 'No Issues'
      WHEN pause_events > resume_events THEN 'Issues Detected'
      WHEN pause_events = resume_events THEN 'Issues Resolved'
      ELSE 'Monitoring'
    END as guardrail_status,
    
    -- Experiment Performance Score (0-100)
    CASE 
      WHEN total_experiments_participated = 0 THEN 0
      ELSE 
        -- Participation (25 points)
        CASE 
          WHEN total_experiments_participated >= 5 THEN 25
          WHEN total_experiments_participated >= 3 THEN 20
          WHEN total_experiments_participated >= 1 THEN 15
          ELSE 10
        END +
        -- Success Rate (30 points)
        CASE 
          WHEN experiment_success_level = 'High Success' THEN 30
          WHEN experiment_success_level = 'Moderate Success' THEN 25
          WHEN experiment_success_level = 'Low Success' THEN 20
          WHEN experiment_success_level = 'No Impact' THEN 15
          ELSE 10
        END +
        -- Feature Adoption (25 points)
        CASE 
          WHEN feature_adoption_rate_pct >= 80 THEN 25
          WHEN feature_adoption_rate_pct >= 60 THEN 20
          WHEN feature_adoption_rate_pct >= 40 THEN 15
          ELSE 10
        END +
        -- Guardrail Health (20 points)
        CASE 
          WHEN guardrail_status = 'No Issues' THEN 20
          WHEN guardrail_status = 'Issues Resolved' THEN 15
          WHEN guardrail_status = 'Monitoring' THEN 10
          ELSE 5
        END
    END as experiment_health_score,
    
    -- Performance Rankings
    RANK() OVER (ORDER BY total_experiments_participated DESC) as participation_rank,
    RANK() OVER (ORDER BY kpi_lift_pct DESC) as impact_rank,
    RANK() OVER (ORDER BY experiment_health_score DESC) as experiment_rank,
    
    -- Experiment Status
    CASE 
      WHEN experiment_health_score >= 80 THEN 'Excellent'
      WHEN experiment_health_score >= 60 THEN 'Good'
      WHEN experiment_health_score >= 40 THEN 'Fair'
      ELSE 'Needs Improvement'
    END as experiment_status,
    
    -- Optimization Opportunities
    CASE 
      WHEN total_experiments_participated = 0 THEN 'Start participating in experiments'
      WHEN experiment_success_level = 'Negative Impact' THEN 'Review experiment strategies'
      WHEN feature_adoption_rate_pct < 50 THEN 'Improve feature adoption'
      WHEN guardrail_status = 'Issues Detected' THEN 'Address guardrail issues'
      WHEN kpi_lift_pct < 5 THEN 'Optimize experiment design'
      ELSE 'Maintain current experiment performance'
    END as primary_experiment_opportunity,
    
    -- Experiment Strategy Insights
    CASE 
      WHEN treatment_allocation_pct > 60 THEN 'High treatment allocation - consider rebalancing'
      WHEN treatment_allocation_pct < 40 THEN 'Low treatment allocation - consider increasing'
      ELSE 'Balanced treatment allocation'
    END as allocation_insight,
    
    -- Business Impact Analysis
    CASE 
      WHEN revenue_during_experiments > 0 THEN
        ROUND(revenue_during_experiments / NULLIF(total_orders_during_experiments, 0), 2)
      ELSE 0 
    END as avg_revenue_per_experiment_order,
    
    -- Customer Impact
    CASE 
      WHEN unique_customers_during_experiments > 0 THEN
        ROUND(total_orders_during_experiments * 1.0 / unique_customers_during_experiments, 2)
      ELSE 0 
    END as orders_per_customer_during_experiments,
    
    -- Experiment Efficiency
    CASE 
      WHEN total_experiments_participated > 0 THEN
        ROUND(total_kpi_days * 1.0 / total_experiments_participated, 2)
      ELSE 0 
    END as avg_kpi_days_per_experiment,
    
    -- Risk Assessment
    CASE 
      WHEN pause_events > total_experiments_participated * 0.5 THEN 'High Risk'
      WHEN pause_events > 0 THEN 'Moderate Risk'
      ELSE 'Low Risk'
    END as experiment_risk_level,
    
    -- Growth Potential
    CASE 
      WHEN experiment_success_level IN ('High Success', 'Moderate Success') AND 
           total_experiments_participated < 5 THEN 'High Growth Potential'
      WHEN experiment_success_level = 'No Impact' AND 
           total_experiments_participated < 3 THEN 'Moderate Growth Potential'
      WHEN experiment_success_level = 'Negative Impact' THEN 'Needs Review'
      ELSE 'Stable Performance'
    END as growth_potential
    
  FROM experiment_data
)

SELECT
  merchant_id,
  merchant_name,
  cuisine_type,
  city,
  state,
  merchant_rating,
  is_active,
  
  -- Experiment Participation
  total_experiments_participated,
  active_experiments,
  completed_experiments,
  experiment_participation_level,
  
  -- Experiment Assignments
  total_assignments,
  control_assignments,
  treatment_assignments,
  treatment_allocation_pct,
  
  -- KPI Performance
  total_kpi_days,
  avg_kpi_performance,
  control_kpi_days,
  control_avg_kpi,
  treatment_kpi_days,
  treatment_avg_kpi,
  kpi_lift_pct,
  statistical_significance,
  experiment_success_level,
  
  -- Guardrail Events
  total_guardrail_events,
  pause_events,
  resume_events,
  guardrail_status,
  
  -- Feature Flags
  total_feature_flags,
  enabled_features,
  avg_feature_rollout,
  feature_adoption_rate_pct,
  
  -- Business Performance
  total_orders_during_experiments,
  revenue_during_experiments,
  avg_order_value_during_experiments,
  unique_customers_during_experiments,
  avg_revenue_per_experiment_order,
  orders_per_customer_during_experiments,
  
  -- Efficiency Metrics
  avg_kpi_days_per_experiment,
  
  -- Risk and Growth
  experiment_risk_level,
  growth_potential,
  
  -- Rankings
  participation_rank,
  impact_rank,
  experiment_rank,
  
  -- Scores
  experiment_health_score,
  experiment_status,
  
  -- Insights
  primary_experiment_opportunity,
  allocation_insight,
  
  -- Analysis Date
  analysis_date
  
FROM experiment_analysis
ORDER BY experiment_health_score DESC, total_experiments_participated DESC;
