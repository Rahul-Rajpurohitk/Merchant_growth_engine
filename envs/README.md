# Environment Configuration

This directory contains environment-specific configuration files for the GrubHub data pipeline.

## Configuration Files

### `config.json`
Contains environment-specific settings for AWS resources and Snowflake integration.

**Environments:**
- `dev` - Development environment
- `stg` - Staging environment  
- `prod` - Production environment

**Configuration Parameters:**
- `region` - AWS region (e.g., us-east-1)
- `bucket` - S3 bucket name for data storage
- `aws_account_id` - AWS account ID for policy conditions
- `snowflake_aws_account_id` - Snowflake's AWS account ID (optional)
- `queue_prefix` - Prefix for SQS queue names

## Usage

### With Python Scripts
```bash
# Deploy to production
python create_sqs_and_notifications.py --env prod

# Deploy to staging
python create_sqs_and_notifications.py --env stg

# Deploy to development
python create_sqs_and_notifications.py --env dev
```

### Override Configuration
You can override any config value with command-line arguments:
```bash
# Use prod config but override bucket
python create_sqs_and_notifications.py --env prod --bucket custom-bucket-name
```

## Security Notes

⚠️ **Important:** Update the AWS account IDs in `config.json` with your actual account IDs before deployment.

- Replace `123456789012` with your AWS account ID
- Replace `987654321098` with Snowflake's AWS account ID for your region

## Environment-Specific Buckets

The configuration uses different S3 buckets for each environment:
- **dev**: `grubhub-merchant-datalake-dev`
- **stg**: `grubhub-merchant-datalake-stg`  
- **prod**: `grubhub-merchant-datalake-prod`

This ensures data isolation between environments and prevents accidental cross-environment data mixing.
