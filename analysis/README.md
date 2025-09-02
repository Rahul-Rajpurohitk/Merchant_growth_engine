# GrubHub Growth Analysis Tools

Comprehensive experimentation and analytics toolkit for merchant growth optimization.

## 📁 Directory Structure

```
analysis/
├── lib/                          # Core analysis functions
│   ├── experiments_ab_cuped.py   # A/B testing, CUPED, power/MDE
│   ├── did_event_study.py        # Difference-in-Differences & event studies
│   └── uplift_tlearner.py        # Uplift modeling (T-learner)
├── notebooks/                    # Jupyter notebooks
│   ├── 01_power_and_mde.ipynb   # Power analysis & MDE planning
│   ├── 02_ab_test_readout.ipynb  # A/B test analysis with CUPED
│   ├── 03_did_event_study.ipynb  # DiD for dynamic pilots
│   └── 04_uplift_modeling.ipynb  # Merchant targeting recommendations
├── sql_setup/                    # Database setup scripts
│   └── setup_analysis_tables.sql # Required tables/schemas
├── requirements.txt              # Python dependencies
└── README.md                     # This file
```

## 🚀 Quick Start

### 1. Activate Virtual Environment
```bash
cd /path/to/grubhub_growth
source .venv/bin/activate
```

### 2. Install Dependencies
```bash
cd analysis
pip install -r requirements.txt
```

### 3. Start Jupyter Lab
```bash
jupyter lab --no-browser --port=8888
```

### 4. Select Kernel
In Jupyter, select the `GrubHub Growth Analysis` kernel for all notebooks.

## 🔧 Analysis Tools

### Power & MDE Planning (`01_power_and_mde.ipynb`)
- Calculate required sample sizes for experiments
- Estimate Minimum Detectable Effects (MDE)
- Account for CUPED variance reduction
- Handle clustering effects

### A/B Test Readout (`02_ab_test_readout.ipynb`)
- **Schema**: Uses `exp.daily_kpi_store` (experiment_id, entity_id, dt, arm, kpi_primary, pre_covariate, kpi_secondary)
- SRM (Sample Ratio Mismatch) checks
- CUPED adjustment for variance reduction
- Two-proportion Z-tests with confidence intervals
- Automatic results storage to `exp.readouts`

### Difference-in-Differences (`03_did_event_study.ipynb`)
- **Schema**: Requires `exp.hours_adoption` table (merchant_id, start_week, treated)
- Cluster-robust standard errors
- Event study analysis for dynamic effects
- Visualization of treatment effects over time

### Uplift Modeling (`04_uplift_modeling.ipynb`)
- **Schema**: Pulls from analytics views + `exp.assignments`
- T-learner for binary outcomes
- Qini AUC and Uplift@k metrics
- Merchant-level targeting recommendations
- Results stored in `analytics_out.action_recommendations`

## 🗄️ Database Setup

### Required Tables
Run the setup script once:
```sql
-- Execute analysis/sql_setup/setup_analysis_tables.sql
```

### Key Tables Created:
- `merchant_growth.analytics_out` schema
- `exp.readouts` - A/B test results
- `exp.hours_adoption` - Pilot adoption data
- `analytics_out.action_recommendations` - Uplift results

## 🔑 Environment Variables

Set these for Snowflake connectivity:
```bash
export SNOWFLAKE_ACCOUNT="your_account"
export SNOWFLAKE_USER="your_user"
export SNOWFLAKE_PASSWORD="your_password"
export SNOWFLAKE_ROLE="ROLE_ANALYST"
export SNOWFLAKE_WAREHOUSE="ANALYTICS_WH"
export SNOWFLAKE_DATABASE="MERCHANT_GROWTH"
export SNOWFLAKE_SCHEMA="ANALYTICS"
```

### Optional Variables:
```bash
export EXPERIMENT_ID="PHOTO_TOP20_V1"  # For specific experiments
export DATE_FROM="2025-07-01"          # Analysis start date
export DATE_TO="2025-07-31"            # Analysis end date
```

## 📊 Usage Examples

### Power Analysis
```python
from experiments_ab_cuped import n_for_mde, mde_for_n

# Calculate required sample size for 0.8pp lift
n_needed = n_for_mde(p_base=0.08, mde_abs=0.008, cuped_var_reduction=0.30)
print(f"Required n per arm: {n_needed:,}")
```

### A/B Test Analysis
```python
from experiments_ab_cuped import srm_check, cuped_on_rates, two_prop_z

# Check sample ratio
srm = srm_check(n_control=1000, n_treat=1000)
print(f"SRM p-value: {srm['p']:.4f}")

# CUPED adjustment
t_resid, c_resid = cuped_on_rates(t_rate=0.085, c_rate=0.080, t_pre=0.082, c_pre=0.081)
```

### Uplift Modeling
```python
from uplift_tlearner import t_learner_binary, qini_auc

# Train T-learner
tau = t_learner_binary(X, y, w, n_estimators=400, max_depth=3)

# Evaluate
qini = qini_auc(y, w, tau)
print(f"Qini AUC: {qini:.4f}")
```

## 🛠️ Troubleshooting

### Import Errors
If you get import errors in notebooks:
1. Ensure you're using the correct kernel (`GrubHub Growth Analysis`)
2. Check that `sys.path.append('../lib')` is in the notebook
3. Verify all dependencies are installed: `pip install -r requirements.txt`

### Database Connection Issues
1. Verify environment variables are set correctly
2. Check Snowflake account/credentials
3. Ensure proper role permissions

### Missing Data
1. Verify `exp.daily_kpi_store` is populated for A/B tests
2. Check `exp.hours_adoption` exists for DiD analysis
3. Confirm analytics views have recent data

## 📈 Next Steps

1. **Populate Data**: Ensure `exp.daily_kpi_store` is updated nightly via Airflow
2. **Configure Experiments**: Set up experiment metadata in `exp.experiments`
3. **Pilot Data**: Add merchant adoption data to `exp.hours_adoption`
4. **Automation**: Schedule regular analysis runs for key experiments
5. **Visualization**: Connect results to Tableau/BI tools

## 🔗 Related Documentation

- [Snowpipe Ingestion System](../ingest/README.md)
- [Warehouse Schema](../warehouse/)
- [Orchestration DAGs](../orchestration/)







