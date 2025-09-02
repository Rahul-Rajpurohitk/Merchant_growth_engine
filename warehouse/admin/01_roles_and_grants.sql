-- =====================================================
-- ROLES AND GRANTS FOR PRODUCTION SECURITY
-- =====================================================
-- Implements principle of least privilege for secure production deployment
-- Each role has minimal required permissions for their specific function

-- =====================================================
-- 1. ROLE CREATION
-- =====================================================
-- Create roles with specific responsibilities
CREATE ROLE IF NOT EXISTS ROLE_INGEST;      -- Data ingestion and pipeline management
CREATE ROLE IF NOT EXISTS ROLE_ANALYST;     -- Data analysis and experimentation
CREATE ROLE IF NOT EXISTS ROLE_BI;          -- Business intelligence and reporting
CREATE ROLE IF NOT EXISTS ROLE_ADMIN;       -- System administration (use sparingly)
CREATE ROLE IF NOT EXISTS ROLE_SECURITY;    -- Security administration

-- =====================================================
-- 2. WAREHOUSE ACCESS
-- =====================================================
-- Grant warehouse usage to appropriate roles
GRANT USAGE ON WAREHOUSE ANALYTICS_WH TO ROLE ROLE_ANALYST;
GRANT USAGE ON WAREHOUSE ANALYTICS_WH TO ROLE ROLE_BI;
GRANT USAGE ON WAREHOUSE ANALYTICS_WH TO ROLE ROLE_INGEST;
GRANT USAGE ON WAREHOUSE ANALYTICS_WH TO ROLE ROLE_ADMIN;

-- =====================================================
-- 3. DATABASE AND SCHEMA ACCESS
-- =====================================================
-- Grant database access
GRANT USAGE ON DATABASE MERCHANT_GROWTH TO ROLE ROLE_INGEST, ROLE_ANALYST, ROLE_BI, ROLE_ADMIN, ROLE_SECURITY;

-- Grant schema access with specific permissions
-- RAW: Only ingest role can access raw data
GRANT USAGE ON SCHEMA merchant_growth.raw TO ROLE ROLE_INGEST;

-- CORE: Read access for analysis and BI, full access for ingest
GRANT USAGE ON SCHEMA merchant_growth.core TO ROLE ROLE_ANALYST, ROLE_BI, ROLE_INGEST, ROLE_ADMIN;

-- ANALYTICS: Read access for analysis and BI
GRANT USAGE ON SCHEMA merchant_growth.analytics TO ROLE ROLE_ANALYST, ROLE_BI, ROLE_ADMIN;

-- EXP: Full access for analysts (experimentation), read for admin
GRANT USAGE ON SCHEMA merchant_growth.exp TO ROLE ROLE_ANALYST, ROLE_ADMIN;

-- DQ: Read access for monitoring
GRANT USAGE ON SCHEMA merchant_growth.dq TO ROLE ROLE_ANALYST, ROLE_BI, ROLE_ADMIN;

-- ANALYTICS_OUT: Read access for BI tools
GRANT USAGE ON SCHEMA merchant_growth.analytics_out TO ROLE ROLE_ANALYST, ROLE_BI, ROLE_ADMIN;

-- SECURITY: Only security and admin roles
GRANT USAGE ON SCHEMA merchant_growth.security TO ROLE ROLE_SECURITY, ROLE_ADMIN;

-- =====================================================
-- 4. OBJECT-LEVEL PERMISSIONS
-- =====================================================
-- CORE TABLES: Read access for analysis and BI
GRANT SELECT ON ALL TABLES IN SCHEMA merchant_growth.core TO ROLE ROLE_ANALYST, ROLE_BI;
GRANT SELECT ON ALL VIEWS IN SCHEMA merchant_growth.core TO ROLE ROLE_ANALYST, ROLE_BI;

-- ANALYTICS VIEWS: Read access for analysis and BI
GRANT SELECT ON ALL VIEWS IN SCHEMA merchant_growth.analytics TO ROLE ROLE_ANALYST, ROLE_BI;

-- EXPERIMENT TABLES: Full access for analysts, read for admin
GRANT SELECT ON ALL TABLES IN SCHEMA merchant_growth.exp TO ROLE ROLE_ANALYST, ROLE_ADMIN;
GRANT INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA merchant_growth.exp TO ROLE ROLE_ANALYST;

-- DQ TABLES: Read access for monitoring
GRANT SELECT ON ALL TABLES IN SCHEMA merchant_growth.dq TO ROLE ROLE_ANALYST, ROLE_BI;
GRANT SELECT ON ALL VIEWS IN SCHEMA merchant_growth.dq TO ROLE ROLE_ANALYST, ROLE_BI;

-- ANALYTICS_OUT TABLES: Read access for BI tools
GRANT SELECT ON ALL TABLES IN SCHEMA merchant_growth.analytics_out TO ROLE ROLE_ANALYST, ROLE_BI;

-- INGEST ROLE: Full access to raw and core for pipeline management
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA merchant_growth.raw TO ROLE ROLE_INGEST;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA merchant_growth.core TO ROLE ROLE_INGEST;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL VIEWS IN SCHEMA merchant_growth.core TO ROLE ROLE_INGEST;

-- =====================================================
-- 5. FUTURE GRANTS (AUTOMATIC PERMISSIONS FOR NEW OBJECTS)
-- =====================================================
-- Ensure new objects inherit appropriate permissions
GRANT SELECT ON FUTURE TABLES IN SCHEMA merchant_growth.core TO ROLE ROLE_ANALYST, ROLE_BI;
GRANT SELECT ON FUTURE VIEWS IN SCHEMA merchant_growth.core TO ROLE ROLE_ANALYST, ROLE_BI;

GRANT SELECT ON FUTURE VIEWS IN SCHEMA merchant_growth.analytics TO ROLE ROLE_ANALYST, ROLE_BI;

GRANT SELECT ON FUTURE TABLES IN SCHEMA merchant_growth.exp TO ROLE ROLE_ANALYST;
GRANT INSERT, UPDATE, DELETE ON FUTURE TABLES IN SCHEMA merchant_growth.exp TO ROLE ROLE_ANALYST;

GRANT SELECT ON FUTURE TABLES IN SCHEMA merchant_growth.dq TO ROLE ROLE_ANALYST, ROLE_BI;
GRANT SELECT ON FUTURE VIEWS IN SCHEMA merchant_growth.dq TO ROLE ROLE_ANALYST, ROLE_BI;

GRANT SELECT ON FUTURE TABLES IN SCHEMA merchant_growth.analytics_out TO ROLE ROLE_ANALYST, ROLE_BI;

-- INGEST: Future permissions for pipeline management
GRANT SELECT, INSERT, UPDATE, DELETE ON FUTURE TABLES IN SCHEMA merchant_growth.raw TO ROLE ROLE_INGEST;
GRANT SELECT, INSERT, UPDATE, DELETE ON FUTURE TABLES IN SCHEMA merchant_growth.core TO ROLE ROLE_INGEST;
GRANT SELECT, INSERT, UPDATE, DELETE ON FUTURE VIEWS IN SCHEMA merchant_growth.core TO ROLE ROLE_INGEST;

-- =====================================================
-- 6. STORED PROCEDURE PERMISSIONS
-- =====================================================
-- Grant execute permissions on stored procedures
GRANT USAGE ON ALL PROCEDURES IN SCHEMA merchant_growth.exp TO ROLE ROLE_ANALYST;
GRANT USAGE ON ALL PROCEDURES IN SCHEMA merchant_growth.dq TO ROLE ROLE_ANALYST;

GRANT USAGE ON FUTURE PROCEDURES IN SCHEMA merchant_growth.exp TO ROLE ROLE_ANALYST;
GRANT USAGE ON FUTURE PROCEDURES IN SCHEMA merchant_growth.dq TO ROLE ROLE_ANALYST;

-- =====================================================
-- 7. PIPE AND STAGE PERMISSIONS
-- =====================================================
-- Grant pipe management to ingest role
GRANT SELECT, INSERT ON ALL PIPES IN SCHEMA merchant_growth.core TO ROLE ROLE_INGEST;
GRANT SELECT, INSERT ON FUTURE PIPES IN SCHEMA merchant_growth.core TO ROLE ROLE_INGEST;

-- Grant stage access for file operations
GRANT SELECT, INSERT ON ALL STAGES IN SCHEMA merchant_growth.core TO ROLE ROLE_INGEST;
GRANT SELECT, INSERT ON FUTURE STAGES IN SCHEMA merchant_growth.core TO ROLE ROLE_INGEST;

-- =====================================================
-- 8. TASK PERMISSIONS
-- =====================================================
-- Grant task management to appropriate roles
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TASKS IN SCHEMA merchant_growth.dq TO ROLE ROLE_ANALYST;
GRANT SELECT, INSERT, UPDATE, DELETE ON FUTURE TASKS IN SCHEMA merchant_growth.dq TO ROLE ROLE_ANALYST;

-- =====================================================
-- 9. ADMIN ROLE PERMISSIONS (USE SPARINGLY)
-- =====================================================
-- Admin role gets full access to all schemas
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA merchant_growth.raw TO ROLE ROLE_ADMIN;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA merchant_growth.core TO ROLE ROLE_ADMIN;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA merchant_growth.analytics TO ROLE ROLE_ADMIN;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA merchant_growth.exp TO ROLE ROLE_ADMIN;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA merchant_growth.dq TO ROLE ROLE_ADMIN;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA merchant_growth.analytics_out TO ROLE ROLE_ADMIN;

GRANT SELECT, INSERT, UPDATE, DELETE ON ALL VIEWS IN SCHEMA merchant_growth.raw TO ROLE ROLE_ADMIN;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL VIEWS IN SCHEMA merchant_growth.core TO ROLE ROLE_ADMIN;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL VIEWS IN SCHEMA merchant_growth.analytics TO ROLE ROLE_ADMIN;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL VIEWS IN SCHEMA merchant_growth.exp TO ROLE ROLE_ADMIN;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL VIEWS IN SCHEMA merchant_growth.dq TO ROLE ROLE_ADMIN;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL VIEWS IN SCHEMA merchant_growth.analytics_out TO ROLE ROLE_ADMIN;

-- =====================================================
-- 10. ROLE HIERARCHY (OPTIONAL - FOR SIMPLIFIED MANAGEMENT)
-- =====================================================
-- Grant ROLE_ANALYST to ROLE_BI for simplified access
-- GRANT ROLE ROLE_ANALYST TO ROLE ROLE_BI;

-- =====================================================
-- 11. VERIFICATION QUERIES
-- =====================================================
-- Uncomment to verify permissions after deployment
/*
-- Check role assignments
SHOW ROLES;

-- Check grants for specific roles
SHOW GRANTS TO ROLE ROLE_ANALYST;
SHOW GRANTS TO ROLE ROLE_BI;
SHOW GRANTS TO ROLE ROLE_INGEST;

-- Check schema access
SHOW GRANTS ON SCHEMA merchant_growth.analytics;
SHOW GRANTS ON SCHEMA merchant_growth.exp;
*/
