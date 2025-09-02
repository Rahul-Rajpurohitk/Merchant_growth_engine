"""
Notebook Output Handler
=======================
Automatically saves formatted notebook results to Snowflake warehouse
for dashboarding, alerting, and historical tracking.
"""

import os
import sys
import json
import time
from datetime import datetime, date
from typing import Dict, List, Any, Optional
import snowflake.connector
from dataclasses import dataclass, asdict

# Add parent directory to path for imports
sys.path.append(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

@dataclass
class PowerAnalysisResult:
    """Power analysis result data structure"""
    baseline_conversion: float
    alpha: float
    power: float
    cuped_var_reduction: float
    design_effect: float
    mde_target_pp: float
    n_per_arm_needed: int
    total_n_needed: int
    n_per_arm_given: int
    mde_achievable_pp: float

@dataclass
class ABTestResult:
    """A/B test result data structure"""
    experiment_name: str
    variant_name: str
    start_date: date
    end_date: date
    n_control: int
    n_treatment: int
    conv_rate_control: float
    conv_rate_treatment: float
    lift_absolute_pp: float
    lift_relative_pct: float
    p_value: float
    confidence_interval_lower: float
    confidence_interval_upper: float
    is_significant: bool
    cuped_lift_absolute_pp: Optional[float] = None
    cuped_lift_relative_pct: Optional[float] = None
    cuped_p_value: Optional[float] = None
    cuped_is_significant: Optional[bool] = None

@dataclass
class UpliftModelResult:
    """Uplift modeling result data structure"""
    model_type: str
    treatment_column: str
    outcome_column: str
    auc_score: float
    qini_score: float
    uplift_at_k: float
    top_features: List[str]
    feature_importance_scores: List[float]
    decile_uplifts: List[float]  # 10 deciles

@dataclass
class MenuOptimizationResult:
    """Menu optimization result data structure"""
    merchant_id: str
    optimization_type: str
    constraint_type: str
    constraint_value: float
    current_revenue: float
    optimized_revenue: float
    revenue_lift_pct: float
    current_margin: float
    optimized_margin: float
    margin_lift_pct: float
    items_to_add: List[str]
    items_to_remove: List[str]
    items_to_modify: List[str]
    expected_revenue_impact: float
    expected_margin_impact: float
    confidence_level: float

@dataclass
class NBARecommendation:
    """Next-best action recommendation data structure"""
    merchant_id: str
    merchant_segment: str
    current_performance_tier: str
    recommendation_type: str
    recommendation_priority: int
    expected_impact_score: float
    action_description: str
    action_parameters: Dict[str, Any]
    expected_outcome: str
    expected_revenue_lift_pct: float
    expected_margin_lift_pct: float
    expected_conversion_lift_pp: float
    confidence_interval: float
    implementation_effort: str
    time_to_implement_days: int
    cost_to_implement: float

class NotebookOutputHandler:
    """Handles saving notebook outputs to Snowflake warehouse"""
    
    def __init__(self, snowflake_conn=None):
        """Initialize with optional Snowflake connection"""
        self.conn = snowflake_conn
        self.execution_start_time = time.time()
        self.notebook_name = None
        self.execution_id = None
        
    def connect_snowflake(self):
        """Connect to Snowflake using environment variables"""
        if self.conn is None:
            self.conn = snowflake.connector.connect(
                user=os.getenv('SNOWFLAKE_USER'),
                password=os.getenv('SNOWFLAKE_PASSWORD'),
                account=os.getenv('SNOWFLAKE_ACCOUNT'),
                warehouse=os.getenv('SNOWFLAKE_WAREHOUSE', 'ANALYST_WH'),
                database=os.getenv('SNOWFLAKE_DATABASE', 'MERCHANT_GROWTH'),
                schema=os.getenv('SNOWFLAKE_SCHEMA', 'ANALYTICS')
            )
        return self.conn
    
    def start_execution(self, notebook_name: str):
        """Start tracking notebook execution"""
        self.notebook_name = notebook_name
        self.execution_start_time = time.time()
        print(f"🚀 Starting execution tracking for: {notebook_name}")
    
    def save_power_analysis(self, result: PowerAnalysisResult):
        """Save power analysis results to Snowflake"""
        try:
            conn = self.connect_snowflake()
            cursor = conn.cursor()
            
            query = """
            INSERT INTO power_analysis_results (
                baseline_conversion, alpha, power, cuped_var_reduction, design_effect,
                mde_target_pp, n_per_arm_needed, total_n_needed,
                n_per_arm_given, mde_achievable_pp
            ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
            """
            
            cursor.execute(query, (
                result.baseline_conversion, result.alpha, result.power,
                result.cuped_var_reduction, result.design_effect,
                result.mde_target_pp, result.n_per_arm_needed, result.total_n_needed,
                result.n_per_arm_given, result.mde_achievable_pp
            ))
            
            cursor.close()
            print(f"✅ Power analysis results saved to warehouse")
            return True
            
        except Exception as e:
            print(f"❌ Failed to save power analysis: {e}")
            return False
    
    def save_ab_test_result(self, result: ABTestResult):
        """Save A/B test results to Snowflake"""
        try:
            conn = self.connect_snowflake()
            cursor = conn.cursor()
            
            query = """
            INSERT INTO ab_test_results (
                experiment_name, variant_name, start_date, end_date,
                n_control, n_treatment, conv_rate_control, conv_rate_treatment,
                lift_absolute_pp, lift_relative_pct, p_value, 
                confidence_interval_lower, confidence_interval_upper, is_significant,
                cuped_lift_absolute_pp, cuped_lift_relative_pct, cuped_p_value, cuped_is_significant
            ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
            """
            
            cursor.execute(query, (
                result.experiment_name, result.variant_name, result.start_date, result.end_date,
                result.n_control, result.n_treatment, result.conv_rate_control, result.conv_rate_treatment,
                result.lift_absolute_pp, result.lift_relative_pct, result.p_value,
                result.confidence_interval_lower, result.confidence_interval_upper, result.is_significant,
                result.cuped_lift_absolute_pp, result.cuped_lift_relative_pct, result.cuped_p_value, result.cuped_is_significant
            ))
            
            cursor.close()
            print(f"✅ A/B test results saved to warehouse")
            return True
            
        except Exception as e:
            print(f"❌ Failed to save A/B test results: {e}")
            return False
    
    def save_uplift_model_result(self, result: UpliftModelResult):
        """Save uplift modeling results to Snowflake"""
        try:
            conn = self.connect_snowflake()
            cursor = conn.cursor()
            
            query = """
            INSERT INTO uplift_model_results (
                model_type, treatment_column, outcome_column,
                auc_score, qini_score, uplift_at_k,
                top_features, feature_importance_scores,
                decile_1_uplift, decile_2_uplift, decile_3_uplift, decile_4_uplift, decile_5_uplift,
                decile_6_uplift, decile_7_uplift, decile_8_uplift, decile_9_uplift, decile_10_uplift
            ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
            """
            
            cursor.execute(query, (
                result.model_type, result.treatment_column, result.outcome_column,
                result.auc_score, result.qini_score, result.uplift_at_k,
                json.dumps(result.top_features), json.dumps(result.feature_importance_scores),
                result.decile_uplifts[0], result.decile_uplifts[1], result.decile_uplifts[2],
                result.decile_uplifts[3], result.decile_uplifts[4], result.decile_uplifts[5],
                result.decile_uplifts[6], result.decile_uplifts[7], result.decile_uplifts[8], result.decile_uplifts[9]
            ))
            
            cursor.close()
            print(f"✅ Uplift model results saved to warehouse")
            return True
            
        except Exception as e:
            print(f"❌ Failed to save uplift model results: {e}")
            return False
    
    def save_menu_optimization(self, result: MenuOptimizationResult):
        """Save menu optimization results to Snowflake"""
        try:
            conn = self.connect_snowflake()
            cursor = conn.cursor()
            
            query = """
            INSERT INTO menu_optimization_results (
                merchant_id, optimization_type, constraint_type, constraint_value,
                current_revenue, optimized_revenue, revenue_lift_pct,
                current_margin, optimized_margin, margin_lift_pct,
                items_to_add, items_to_remove, items_to_modify,
                expected_revenue_impact, expected_margin_impact, confidence_level
            ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
            """
            
            cursor.execute(query, (
                result.merchant_id, result.optimization_type, result.constraint_type, result.constraint_value,
                result.current_revenue, result.optimized_revenue, result.revenue_lift_pct,
                result.current_margin, result.optimized_margin, result.margin_lift_pct,
                json.dumps(result.items_to_add), json.dumps(result.items_to_remove), json.dumps(result.items_to_modify),
                result.expected_revenue_impact, result.expected_margin_impact, result.confidence_level
            ))
            
            cursor.close()
            print(f"✅ Menu optimization results saved to warehouse")
            return True
            
        except Exception as e:
            print(f"❌ Failed to save menu optimization results: {e}")
            return False
    
    def save_nba_recommendation(self, result: NBARecommendation):
        """Save NBA recommendation to Snowflake"""
        try:
            conn = self.connect_snowflake()
            cursor = conn.cursor()
            
            query = """
            INSERT INTO nba_recommendations (
                merchant_id, merchant_segment, current_performance_tier,
                recommendation_type, recommendation_priority, expected_impact_score,
                action_description, action_parameters, expected_outcome,
                expected_revenue_lift_pct, expected_margin_lift_pct, expected_conversion_lift_pp,
                confidence_interval, implementation_effort, time_to_implement_days, cost_to_implement
            ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
            """
            
            cursor.execute(query, (
                result.merchant_id, result.merchant_segment, result.current_performance_tier,
                result.recommendation_type, result.recommendation_priority, result.expected_impact_score,
                result.action_description, json.dumps(result.action_parameters), result.expected_outcome,
                result.expected_revenue_lift_pct, result.expected_margin_lift_pct, result.expected_conversion_lift_pp,
                result.confidence_interval, result.implementation_effort, result.time_to_implement_days, result.cost_to_implement
            ))
            
            cursor.close()
            print(f"✅ NBA recommendation saved to warehouse")
            return True
            
        except Exception as e:
            print(f"❌ Failed to save NBA recommendation: {e}")
            return False
    
    def end_execution(self, status: str = 'success', error_message: str = None, 
                     records_processed: int = 0, results_generated: int = 0):
        """End execution tracking and log to Snowflake"""
        try:
            execution_time = time.time() - self.execution_start_time
            
            conn = self.connect_snowflake()
            cursor = conn.cursor()
            
            query = """
            CALL sp_log_analysis_execution(
                %s, %s, %s, %s, %s, %s
            )
            """
            
            cursor.execute(query, (
                self.notebook_name, status, execution_time,
                records_processed, results_generated, error_message
            ))
            
            result = cursor.fetchone()
            self.execution_id = result[0] if result else None
            
            cursor.close()
            
            print(f"✅ Execution logged: {status} in {execution_time:.2f}s")
            return True
            
        except Exception as e:
            print(f"❌ Failed to log execution: {e}")
            return False
    
    def close(self):
        """Close Snowflake connection"""
        if self.conn:
            self.conn.close()

# Convenience functions for common use cases
def save_power_analysis_result(baseline: float, alpha: float, power: float, 
                              cuped_var_reduction: float, mde_target: float,
                              n_needed: int, n_given: int, mde_achievable: float):
    """Convenience function to save power analysis results"""
    handler = NotebookOutputHandler()
    handler.start_execution('01_power_and_mde')
    
    result = PowerAnalysisResult(
        baseline_conversion=baseline,
        alpha=alpha,
        power=power,
        cuped_var_reduction=cuped_var_reduction,
        design_effect=1.0,
        mde_target_pp=mde_target,
        n_per_arm_needed=n_needed,
        total_n_needed=n_needed * 2,
        n_per_arm_given=n_given,
        mde_achievable_pp=mde_achievable
    )
    
    success = handler.save_power_analysis(result)
    handler.end_execution('success' if success else 'failed', 
                         records_processed=1, results_generated=1)
    handler.close()
    return success

def save_ab_test_result(experiment_name: str, variant_name: str, start_date: date, end_date: date,
                       n_control: int, n_treatment: int, conv_control: float, conv_treatment: float,
                       lift_pp: float, lift_pct: float, p_value: float, ci_lower: float, ci_upper: float,
                       is_significant: bool):
    """Convenience function to save A/B test results"""
    handler = NotebookOutputHandler()
    handler.start_execution('02_ab_test_readout')
    
    result = ABTestResult(
        experiment_name=experiment_name,
        variant_name=variant_name,
        start_date=start_date,
        end_date=end_date,
        n_control=n_control,
        n_treatment=n_treatment,
        conv_rate_control=conv_control,
        conv_rate_treatment=conv_treatment,
        lift_absolute_pp=lift_pp,
        lift_relative_pct=lift_pct,
        p_value=p_value,
        confidence_interval_lower=ci_lower,
        confidence_interval_upper=ci_upper,
        is_significant=is_significant
    )
    
    success = handler.save_ab_test_result(result)
    handler.end_execution('success' if success else 'failed',
                         records_processed=n_control + n_treatment, results_generated=1)
    handler.close()
    return success
