-- =====================================================
-- EXPERIMENT PROCEDURES
-- =====================================================
-- Comprehensive experiment management procedures
-- CONSOLIDATED VERSION: Includes all experiment procedures in single file

-- =====================================================
-- EXPERIMENT REGISTRATION AND ASSIGNMENT
-- =====================================================

-- Register an experiment
CREATE OR REPLACE PROCEDURE merchant_growth.exp.sp_register_experiment(
  experiment_id STRING,
  name          STRING,
  unit          STRING,       -- 'item'|'merchant'|'geo'
  primary_kpi   STRING,
  seed          NUMBER,
  notes         STRING,
  pre_reg_json  VARIANT
)
RETURNS STRING
LANGUAGE SQL
AS
$$
BEGIN
  DELETE FROM merchant_growth.exp.experiments WHERE experiment_id = :experiment_id;

  INSERT INTO merchant_growth.exp.experiments(
    experiment_id, name, unit, primary_kpi, start_ts, status, seed, notes, pre_reg_json
  )
  VALUES (:experiment_id, :name, :unit, :primary_kpi, CURRENT_TIMESTAMP(), 'running', :seed, :notes, :pre_reg_json);

  RETURN 'registered';
END;
$$;

-- Assign treatment/control from exp.assignment_candidates (deterministic, stratified)
CREATE OR REPLACE PROCEDURE merchant_growth.exp.sp_assign_from_candidates(
  experiment_id   STRING,
  treatment_ratio FLOAT   -- e.g., 0.50
)
RETURNS STRING
LANGUAGE SQL
AS
$$
BEGIN
  DELETE FROM merchant_growth.exp.assignments WHERE experiment_id = :experiment_id;

  INSERT INTO merchant_growth.exp.assignments (experiment_id, entity_id, arm, stratum, assigned_ts)
  SELECT
    c.experiment_id,
    c.entity_id,
    CASE
      WHEN (ABS(MOD(HASH(TO_VARCHAR(c.experiment_id)||'|'||COALESCE(c.stratum,'')||'|'||COALESCE(c.entity_id,'')), 100000))
            / 100000.0) < :treatment_ratio
      THEN 'treatment' ELSE 'control'
    END AS arm,
    c.stratum,
    CURRENT_TIMESTAMP()
  FROM merchant_growth.exp.assignment_candidates c
  WHERE c.experiment_id = :experiment_id;

  RETURN 'assigned';
END;
$$;

-- =====================================================
-- EXPERIMENT ANALYSIS PROCEDURES
-- =====================================================

-- Apply CUPED to daily_kpi_store.kpi_primary using pre_covariate
CREATE OR REPLACE PROCEDURE merchant_growth.exp.sp_apply_cuped(
  experiment_id STRING
)
RETURNS STRING
LANGUAGE SQL
AS
$$
DECLARE theta FLOAT;
BEGIN
  WITH base AS (
    SELECT kpi_primary AS y, pre_covariate AS x
    FROM merchant_growth.exp.daily_kpi_store
    WHERE experiment_id = :experiment_id
      AND kpi_primary IS NOT NULL
      AND pre_covariate IS NOT NULL
  )
  SELECT NULLIF(COVAR_SAMP(y,x),0)/NULLIF(VAR_SAMP(x),0) INTO :theta FROM base;

  IF :theta IS NULL THEN
    SET theta := 0.0;
  END IF;

  UPDATE merchant_growth.exp.daily_kpi_store
     SET kpi_primary = kpi_primary - :theta * pre_covariate
   WHERE experiment_id = :experiment_id
     AND kpi_primary IS NOT NULL
     AND pre_covariate IS NOT NULL;

  RETURN 'cuped applied, theta='||TO_VARCHAR(:theta);
END;
$$;

-- =====================================================
-- EXPERIMENT MONITORING PROCEDURES
-- =====================================================

-- Guardrail auto-pause: pause experiment if guardrail delta > threshold for N consecutive days
CREATE OR REPLACE PROCEDURE merchant_growth.exp.sp_guardrail_autopause(
  experiment_id    STRING,
  guardrail_key    STRING,  -- e.g., 'late_rate'
  threshold        FLOAT,   -- absolute delta threshold (treatment - control)
  consecutive_days NUMBER   -- e.g., 3
)
RETURNS STRING
LANGUAGE SQL
AS
$$
DECLARE max_streak NUMBER;
BEGIN
  WITH arm_daily AS (
    SELECT a.arm, k.dt,
           AVG(TRY_TO_DOUBLE(k.kpi_secondary[ :guardrail_key ])) AS v
      FROM merchant_growth.exp.assignments a
      JOIN merchant_growth.exp.daily_kpi_store k
        ON k.experiment_id = a.experiment_id
       AND k.entity_id     = a.entity_id
     WHERE a.experiment_id = :experiment_id
     GROUP BY 1,2
  ),
  pivoted AS (
    SELECT dt,
           MAX(IFF(arm='treatment', v, NULL)) AS v_t,
           MAX(IFF(arm='control',   v, NULL)) AS v_c
    FROM arm_daily
    GROUP BY 1
  ),
  diffs AS (
    SELECT dt, (v_t - v_c) AS delta
    FROM pivoted
    WHERE v_t IS NOT NULL AND v_c IS NOT NULL
  ),
  flags AS (
    SELECT dt, IFF(delta > :threshold, 1, 0) AS breach
    FROM diffs
  ),
  streaks AS (
    SELECT dt,
           SUM(breach) OVER (ORDER BY dt
                             ROWS BETWEEN :consecutive_days - 1 PRECEDING AND CURRENT ROW) AS rolling
    FROM flags
  )
  SELECT MAX(rolling) INTO :max_streak FROM streaks;

  IF :max_streak >= :consecutive_days THEN
    UPDATE merchant_growth.exp.experiments
       SET status='paused', end_ts=CURRENT_TIMESTAMP()
     WHERE experiment_id = :experiment_id;
    RETURN 'paused';
  ELSE
    RETURN 'ok';
  END IF;
END;
$$;
