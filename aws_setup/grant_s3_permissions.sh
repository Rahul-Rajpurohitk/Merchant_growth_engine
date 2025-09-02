#!/bin/bash

# Script to grant S3 write permissions to testing-snowflake user
# Run this with admin AWS credentials

echo "🔧 GRANTING S3 WRITE PERMISSIONS TO TESTING-SNOWFLAKE USER"
echo "=========================================================="

# Create the policy
echo "📝 Creating S3 write policy..."
aws iam create-policy \
    --policy-name S3WriteAccess \
    --policy-document file://s3_write_policy.json \
    --description "Allow S3 write access to grubhub-merchant-datalake-prod bucket"

# Get the policy ARN
POLICY_ARN=$(aws iam list-policies --query 'Policies[?PolicyName==`S3WriteAccess`].Arn' --output text)

echo "📋 Policy ARN: $POLICY_ARN"

# Attach the policy to the testing-snowflake user
echo "🔗 Attaching policy to testing-snowflake user..."
aws iam attach-user-policy \
    --user-name testing-snowflake \
    --policy-arn $POLICY_ARN

echo "✅ S3 write permissions granted successfully!"
echo ""
echo "🚀 You can now upload data to S3 using:"
echo "   cd synthetic && python upload_to_s3.py --data-dir complete_dataset"
