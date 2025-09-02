-- =====================================================
-- S3 STORAGE INTEGRATION SETUP
-- =====================================================
-- This script creates the storage integration that allows Snowflake to securely
-- access data stored in AWS S3 buckets for the GrubHub merchant data lake

-- Create storage integration for S3 access using AWS IAM Role
-- This integration enables Snowflake to read data from the specified S3 bucket
-- using AWS IAM role-based authentication for secure access
CREATE OR REPLACE STORAGE INTEGRATION s3_int
  TYPE = EXTERNAL_STAGE
  STORAGE_PROVIDER = S3
  ENABLED = TRUE
  STORAGE_AWS_ROLE_ARN = 'arn:aws:iam::241636744777:role/SnowflakeS3AccessRole'  -- AWS IAM role in the bucket account
  STORAGE_ALLOWED_LOCATIONS = ('s3://grubhub-merchant-datalake-prod/raw/');  -- Restrict access to specific S3 path

-- Display integration details for verification
-- Use the returned AWS_IAM_USER_ARN and EXTERNAL_ID to update the trust policy in AWS
DESC INTEGRATION s3_int;
