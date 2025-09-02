# Snowpipe Ingestion System (S3 → Snowflake) — SQL-only

A complete, production-ready data pipeline for GrubHub merchant growth platform built on Snowflake with automated data ingestion from AWS S3.

## 🏗️ Architecture Overview

The system implements a modern data pipeline architecture with the following flow:

```
S3 Files → Stages → Snowpipes → Staging Tables → Streams → Merge Tasks → Core Tables
   ↓           ↓         ↓           ↓           ↓          ↓           ↓
Raw Data → Ingestion → Processing → CDC → Incremental → Business Logic → Source of Truth
```

## 📊 Data Measurement Pipeline

The pipeline ingests events from external sources into AWS S3, then loads them into Snowflake data warehouse with automated orchestration, generating various data schemas:

- **Events** → **AWS S3** → **Snowflake Warehouse** → **Schema Generation**
- **Apache Airflow** orchestrates the entire pipeline workflow

## 🗂️ File Structure & Purpose

### **Foundation Layer**
- **`00_schemas.sql`** - Database & schema foundation
  - Creates `merchant_growth` database with 6 schemas: `raw`, `stg`, `core`, `analytics`, `exp`, `dq`
  - Establishes logical data separation for different processing stages

- **`01_storage_integration.sql`** - AWS S3 integration
  - Creates `s3_int` storage integration for secure S3 access
  - Configures IAM role-based authentication and path restrictions

- **`02_file_formats.sql`** - Data format definitions
  - Defines `ff_parquet`, `ff_json`, `ff_csv` for different data types
  - Optimized parsing with whitespace trimming and null handling

### **Ingestion Layer**
- **`03_stages.sql`** - External stage configurations
  - Creates 12 external stages connecting S3 paths to Snowflake
  - Covers all business entities: orders, merchants, users, menu items, etc.

- **`04_staging_tables.sql`** - Data landing zone
  - Creates 12 staging tables with metadata tracking (`_filename`, `_file_row_number`, `_loaded_at`)
  - Provides data lineage and debugging capabilities

- **`05_pipes.sql`** - Automated data ingestion
  - Creates 12 Snowpipes with `AUTO_INGEST=TRUE`
  - Handles data transformation, casting, and error recovery

### **Processing Layer**
- **`06_streams.sql`** - Change data capture
  - Creates 12 streams with `APPEND_ONLY=TRUE` for incremental processing
  - Enables efficient change tracking and processing

- **`07_tasks_merge_core.sql`** - Automated data processing
  - Creates 12 scheduled merge tasks running every 5 minutes
  - Implements upsert logic with deduplication and business rules

### **Management Layer**
- **`08_registry_and_ops.sql`** - Centralized management
  - Creates `ingest_registry` table for pipeline metadata
  - Provides `v_pipe_status` view for operational monitoring

- **`09_connect_pipes_to_sqs.sql`** - Event-driven processing
  - Configures SQS notifications for external system integration
  - Enables event-driven workflows

### **Core Data Layer**
- **`11_core_ddl_reference.sql`** - Source of truth tables
  - Creates 12 core tables as authoritative business data
  - Implements proper primary keys and business logic

- **`12_enable_all_tasks.sql`** - Pipeline activation
  - Activates all scheduled tasks for production
  - Provides pipeline status verification

## 🚀 Installation & Setup

### Prerequisites
- Snowflake account with appropriate privileges
- AWS S3 bucket with data files
- AWS IAM role with S3 access permissions

### Execution Order
1. `sql/00_schemas.sql` - Create database and schemas
2. `sql/01_storage_integration.sql` - Configure S3 integration (fill AWS Role ARN)
3. `sql/02_file_formats.sql` - Define file parsing formats
4. `sql/03_stages.sql` - Create external stages
5. `sql/04_staging_tables.sql` - Create staging tables
6. `sql/05_pipes.sql` - Create Snowpipes
7. `sql/06_streams.sql` - Create change capture streams
8. `sql/07_tasks_merge_core.sql` - Create merge tasks
9. `sql/08_registry_and_ops.sql` - Setup registry and monitoring
10. `python/aws_setup/create_sqs_and_notifications.py` - Configure SQS (then set ARNs)
11. `sql/09_connect_pipes_to_sqs.sql` - Connect pipes to SQS
12. `sql/12_enable_all_tasks.sql` - Activate all tasks

## 📈 System Statistics

- **Total Data Sources:** 14
- **Total Components:** 84 (14 each: stages, pipes, streams, tasks, tables)
- **Processing Frequency:** Every 5 minutes
- **Data Types:** Orders, customers, merchants, products, operations, analytics
- **Architecture:** Real-time, scalable, fault-tolerant

## 🎯 Key Features

- **Automated Ingestion:** Zero-touch data loading from S3
- **Data Lineage:** Complete audit trail from source to target
- **Incremental Processing:** Efficient change data capture
- **Centralized Management:** Single registry for all pipelines
- **Operational Monitoring:** Real-time health checks
- **Error Handling:** Robust failure recovery
- **Scalability:** Modular design for easy expansion

## 📋 Data Sources Covered

1. **Orders** - Customer order data with financial details
2. **Order Items** - Line items within orders
3. **Merchants** - Restaurant/store information
4. **Users** - Customer demographics and account data
5. **Menu Items** - Product catalog with pricing
6. **Menu Assets** - Photos and media for menu items
7. **Business Hours** - Operating hours by day of week
8. **Delivery Zones** - Geographic service areas
9. **Driver Events** - Delivery performance metrics
10. **Promotions** - Marketing campaigns and discounts
11. **Pricing Events** - Dynamic pricing and fee changes
12. **Refunds** - Order refunds and chargebacks
13. **Ratings** - Customer feedback and reviews
14. **Merchant Action Log** - Audit trail of merchant activities

## 🔧 Configuration

### AWS Setup
- Configure IAM role with S3 access permissions
- Set up SQS queues for event notifications
- Ensure proper bucket permissions

## 🐍 AWS Setup Scripts

### `python/aws_setup/create_sqs_and_notifications.py`

This Python script automates the creation of AWS SQS queues and S3 bucket notifications required for Snowpipe AUTO_INGEST functionality.

#### **Purpose**
Creates a complete AWS infrastructure for event-driven data ingestion:
- **SQS Queues**: One queue per dataset for message buffering
- **S3 Notifications**: Automatic triggering when new files arrive
- **Access Policies**: Secure permissions for S3→SQS→Snowflake flow

#### **Datasets Covered**
The script handles 13 datasets aligned with the Snowflake pipeline:
- `merchants`, `menu_items`, `menu_assets`, `business_hours`, `delivery_zones`
- `orders`, `order_items`, `promotions`, `pricing_events`, `driver_events`
- `refunds`, `ratings`, `merchant_action_log`, `users`

#### **What It Creates**
1. **SQS Queues**: Named `sf-autoingest-<dataset>` (or with prefix)
2. **Queue Policies**: Allows S3 bucket to send messages + optional Snowflake consume permissions
3. **S3 Notifications**: ObjectCreated events trigger SQS messages
4. **Snowflake Commands**: Outputs ALTER PIPE statements for manual execution

#### **Usage**
```bash
# Set AWS profile
export AWS_PROFILE=prod

# Run the script
python create_sqs_and_notifications.py \
    --region us-east-1 \
    --bucket grubhub-merchant-datalake-prod \
    --aws-account-id 123456789012 \
    --snowflake-aws-account-id 987654321098 \
    --queue-prefix prod
```

#### **Parameters**
- `--region`: AWS region (e.g., us-east-1)
- `--bucket`: S3 bucket name containing data files
- `--aws-account-id`: Your AWS account ID for policy conditions
- `--snowflake-aws-account-id`: Snowflake's AWS account ID (recommended for consume permissions)
- `--queue-prefix`: Optional prefix for queue names (e.g., 'prod' → sf-autoingest-prod-<dataset>)
- `--dry-run`: Preview changes without applying them

#### **Output**
The script provides:
1. **Real-time Status**: Progress updates for each dataset
2. **SQS ARNs**: Queue ARNs for Snowflake configuration
3. **ALTER PIPE Commands**: Ready-to-execute Snowflake statements
4. **Verification Commands**: SQL queries to verify pipeline health

#### **Example Output**
```
[ok] orders              → SQS arn:aws:sqs:us-east-1:123456789012:sf-autoingest-orders
[ok] merchants           → SQS arn:aws:sqs:us-east-1:123456789012:sf-autoingest-merchants
...

--- Paste the following into Snowflake to bind pipes to SQS ---
ALTER PIPE merchant_growth.core.pipe_orders SET NOTIFICATION_CHANNEL = 'arn:aws:sqs:us-east-1:123456789012:sf-autoingest-orders';
ALTER PIPE merchant_growth.core.pipe_merchants SET NOTIFICATION_CHANNEL = 'arn:aws:sqs:us-east-1:123456789012:sf-autoingest-merchants';
...
```

#### **Security Features**
- **IAM Role-Based**: Uses AWS credentials from profile/environment
- **Least Privilege**: Minimal required permissions for S3 and SQS
- **Account Validation**: Verifies AWS account ownership in policies
- **Idempotent**: Safe to run multiple times without side effects

#### **Prerequisites**
- AWS CLI configured with appropriate profile
- S3 bucket with data files in expected prefixes
- AWS account with SQS and S3 permissions
- Python 3.6+ with boto3 library

#### **Troubleshooting**
- **Permission Errors**: Verify AWS credentials and IAM permissions
- **Queue Creation Fails**: Check SQS service limits and naming conventions
- **S3 Notification Errors**: Ensure bucket ownership and notification permissions
- **Dry Run First**: Use `--dry-run` to preview changes before applying

### Snowflake Setup
- Create appropriate warehouses for ETL processing
- Configure storage integration with AWS credentials
- Set up proper role-based access control

## 📊 Monitoring

Use the `v_pipe_status` view to monitor pipeline health:
```sql
SELECT * FROM merchant_growth.dq.v_pipe_status;
```

Check the registry for complete pipeline configuration:
```sql
SELECT * FROM merchant_growth.dq.ingest_registry;
```

## 🚨 Troubleshooting

- **Pipe Failures:** Check S3 file format and permissions
- **Task Errors:** Verify warehouse availability and SQL syntax
- **Data Quality:** Monitor staging table data for anomalies
- **Performance:** Adjust warehouse size and task scheduling as needed

---

This system provides a complete, production-ready data pipeline for a GrubHub merchant growth platform with comprehensive coverage of all business entities and operational processes.
