-- =====================================================
-- ROW-LEVEL SECURITY FOR TABLEAU SELF-SERVE (COMMENTED OUT FOR DEMO)
-- =====================================================
-- This script creates row access policies that automatically filter data
-- in Tableau based on user access to specific merchants
-- Enables secure self-serve analytics without manual filtering
-- 
-- NOTE: RLS components are commented out for demonstration purposes
-- to focus on core BI capabilities for manager showcase

-- =====================================================
-- USER ACCESS MAPPING TABLE (COMMENTED OUT)
-- =====================================================

/*
CREATE OR REPLACE TABLE merchant_growth.security.user_access (
  user_login STRING NOT NULL,
  merchant_id STRING NOT NULL,
  access_level STRING DEFAULT 'READ', -- READ, WRITE, ADMIN
  granted_by STRING,
  granted_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
  expires_at TIMESTAMP_NTZ,
  is_active BOOLEAN DEFAULT TRUE,
  PRIMARY KEY (user_login, merchant_id)
);
*/

-- =====================================================
-- ROW ACCESS POLICY DEFINITION (COMMENTED OUT)
-- =====================================================

/*
CREATE OR REPLACE ROW ACCESS POLICY merchant_growth.security.rap_merchant
AS (merchant_id STRING) RETURNS BOOLEAN ->
  -- Allow admin users to see all data
  CURRENT_ROLE() IN ('ROLE_ADMIN', 'ACCOUNTADMIN') OR
  -- Allow users with explicit merchant access
  EXISTS (
    SELECT 1 FROM merchant_growth.security.user_access u
    WHERE UPPER(u.user_login) = UPPER(CURRENT_USER())
      AND u.merchant_id = merchant_id
      AND u.is_active = TRUE
      AND (u.expires_at IS NULL OR u.expires_at > CURRENT_TIMESTAMP())
  ) OR
  -- Allow users to see their own data (if user_id matches)
  (CURRENT_USER() = merchant_id AND merchant_id IS NOT NULL);
*/

-- =====================================================
-- APPLY ROW ACCESS POLICIES TO ANALYTICS VIEWS (COMMENTED OUT)
-- =====================================================

-- Apply to analytics views that contain merchant_id
/*
ALTER VIEW merchant_growth.analytics.v_item_cvr
  ADD ROW ACCESS POLICY merchant_growth.security.rap_merchant ON (merchant_id);

ALTER VIEW merchant_growth.analytics.v_prep_time_metrics
  ADD ROW ACCESS POLICY merchant_growth.security.rap_merchant ON (merchant_id);

ALTER VIEW merchant_growth.analytics.v_daypart_heatmap
  ADD ROW ACCESS POLICY merchant_growth.security.rap_merchant ON (merchant_id);

ALTER VIEW merchant_growth.analytics.v_zone_metrics
  ADD ROW ACCESS POLICY merchant_growth.security.rap_merchant ON (zone_id);

ALTER VIEW merchant_growth.analytics.v_promo_iroas
  ADD ROW ACCESS POLICY merchant_growth.security.rap_merchant ON (merchant_id);

ALTER VIEW merchant_growth.analytics.v_merchant_performance
  ADD ROW ACCESS POLICY merchant_growth.security.rap_merchant ON (merchant_id);

ALTER VIEW merchant_growth.analytics.v_order_analytics
  ADD ROW ACCESS POLICY merchant_growth.security.rap_merchant ON (merchant_id);

ALTER VIEW merchant_growth.analytics.v_delivery_performance
  ADD ROW ACCESS POLICY merchant_growth.security.rap_merchant ON (merchant_id);

ALTER VIEW merchant_growth.analytics.v_revenue_analytics
  ADD ROW ACCESS POLICY merchant_growth.security.rap_merchant ON (merchant_id);

ALTER VIEW merchant_growth.analytics.v_customer_lifetime_value
  ADD ROW ACCESS POLICY merchant_growth.security.rap_merchant ON (merchant_id);

ALTER VIEW merchant_growth.analytics.v_reliability_scorecard
  ADD ROW ACCESS POLICY merchant_growth.security.rap_merchant ON (merchant_id);
*/

-- =====================================================
-- USER MANAGEMENT PROCEDURES (COMMENTED OUT)
-- =====================================================

-- Procedure to grant merchant access to users
/*
CREATE OR REPLACE PROCEDURE merchant_growth.security.sp_grant_merchant_access(
  user_login STRING,
  merchant_id STRING,
  access_level STRING DEFAULT 'READ',
  expires_at TIMESTAMP_NTZ DEFAULT NULL
)
RETURNS STRING
LANGUAGE SQL
AS
$$
BEGIN
  MERGE INTO merchant_growth.security.user_access t
  USING (SELECT $1 AS user_login, $2 AS merchant_id, $3 AS access_level, $4 AS expires_at) s
  ON t.user_login = s.user_login AND t.merchant_id = s.merchant_id
  WHEN MATCHED THEN UPDATE SET
    access_level = s.access_level,
    expires_at = s.expires_at,
    is_active = TRUE,
    granted_at = CURRENT_TIMESTAMP()
  WHEN NOT MATCHED THEN INSERT (user_login, merchant_id, access_level, expires_at, granted_by)
    VALUES (s.user_login, s.merchant_id, s.access_level, s.expires_at, CURRENT_USER());
  
  RETURN 'Access granted successfully';
END;
$$;
*/

-- Procedure to revoke merchant access
/*
CREATE OR REPLACE PROCEDURE merchant_growth.security.sp_revoke_merchant_access(
  user_login STRING,
  merchant_id STRING
)
RETURNS STRING
LANGUAGE SQL
AS
$$
BEGIN
  UPDATE merchant_growth.security.user_access
  SET is_active = FALSE
  WHERE user_login = $1 AND merchant_id = $2;
  
  RETURN 'Access revoked successfully';
END;
$$;
*/

-- =====================================================
-- SAMPLE DATA FOR TESTING (COMMENTED OUT)
-- =====================================================

-- Insert sample user access mappings
/*
INSERT INTO merchant_growth.security.user_access (user_login, merchant_id, access_level, granted_by)
VALUES 
  ('john.doe@grubhub.com', 'M001', 'READ', 'admin'),
  ('john.doe@grubhub.com', 'M002', 'READ', 'admin'),
  ('jane.smith@grubhub.com', 'M003', 'READ', 'admin'),
  ('jane.smith@grubhub.com', 'M004', 'READ', 'admin'),
  ('mike.wilson@grubhub.com', 'M001', 'ADMIN', 'admin'),
  ('mike.wilson@grubhub.com', 'M002', 'ADMIN', 'admin');
*/

-- =====================================================
-- MONITORING VIEWS (COMMENTED OUT)
-- =====================================================

-- View to monitor user access
/*
CREATE OR REPLACE VIEW merchant_growth.security.v_user_access_summary AS
SELECT 
  user_login,
  COUNT(*) AS merchant_count,
  STRING_AGG(merchant_id, ', ') AS accessible_merchants,
  MAX(granted_at) AS last_access_granted,
  SUM(CASE WHEN expires_at < CURRENT_TIMESTAMP() THEN 1 ELSE 0 END) AS expired_access_count
FROM merchant_growth.security.user_access
WHERE is_active = TRUE
GROUP BY user_login
ORDER BY user_login;
*/

-- View to check current user's access
/*
CREATE OR REPLACE VIEW merchant_growth.security.v_my_access AS
SELECT 
  merchant_id,
  access_level,
  granted_at,
  expires_at,
  CASE 
    WHEN expires_at < CURRENT_TIMESTAMP() THEN 'EXPIRED'
    WHEN is_active = FALSE THEN 'REVOKED'
    ELSE 'ACTIVE'
  END AS status
FROM merchant_growth.security.user_access
WHERE UPPER(user_login) = UPPER(CURRENT_USER())
  AND is_active = TRUE
ORDER BY merchant_id;
*/

-- =====================================================
-- DEMO NOTE
-- =====================================================
-- RLS components are commented out to focus on core BI capabilities
-- for manager showcase. All security code is preserved and can be
-- uncommented when needed for production deployment.
