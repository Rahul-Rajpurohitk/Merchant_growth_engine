al data.# 🐍 Scripts Directory - GrubHub Merchant Growth Platform

This directory contains all the Python scripts for the GrubHub Merchant Growth Platform. All scripts have been sanitized for public sharing by replacing hardcoded credentials with environment variable tags.

## 🔒 **Security Notice**

**IMPORTANT**: Before using these scripts, you must:
1. Copy `envs/config.env.example` to `envs/config.env`
2. Copy `bi/tableau/config/tableau.env.example` to `bi/tableau/config/tableau.env`
3. Fill in your actual credentials in these files
4. **NEVER commit the actual credential files to version control**

## 📁 **Script Categories**

### **🔧 Setup & Configuration Scripts**
- **`configure_tableau_credentials.py`** - Interactive Tableau Server setup
- **`setup_complete_tableau_automation.py`** - Complete automation setup

### **📊 Data Creation Scripts**
- **`create_complete_materialized_tables.py`** - Create materialized tables
- **`create_merchant_data_sources.py`** - Create merchant data sources
- **`create_merchant_tableau_reports.py`** - Create merchant reports
- **`create_data_quality_framework.py`** - Set up data quality framework

### **🚀 Publishing & Automation Scripts**
- **`publish_merchant_data_sources.py`** - Publish to Tableau
- **`publish_merchant_only.py`** - Merchant-specific publishing
- **`automated_tableau_refresh.py`** - Automated refresh
- **`schedule_refresh.py`** - Refresh scheduling
- **`test_connection.py`** - Test Tableau connection

### **📈 Analytics & Analysis Scripts**
- **`did_event_study.py`** - Difference-in-Differences analysis
- **`uplift_tlearner.py`** - Uplift modeling
- **`notebook_output_handler.py`** - Jupyter notebook utilities

### **🔄 Orchestration Scripts**
- **`merchant_growth_daily.py`** - Daily analytics DAG
- **`merchant_materialized_refresh.py`** - Materialized table refresh
- **`tableau_automation_dag.py`** - Tableau automation DAG

### **🧪 Synthetic Data Scripts**
- **`generate_complete_dataset.py`** - Generate test data
- **`validate_data_quality.py`** - Validate data quality
- **`common.py`** - Common utilities

## 🚀 **Quick Start**

### **1. Set Up Environment**
```bash
# Copy example configuration files
cp envs/config.env.example envs/config.env
cp bi/tableau/config/tableau.env.example bi/tableau/config/tableau.env

# Edit with your actual credentials
nano envs/config.env
nano bi/tableau/config/tableau.env
```

### **2. Install Dependencies**
```bash
pip install -r requirements.txt
```

### **3. Configure Credentials**
```bash
# Set up Tableau credentials
python scripts/configure_tableau_credentials.py

# Test connection
python scripts/test_connection.py
```

### **4. Run Setup**
```bash
# Complete automation setup
python scripts/setup_complete_tableau_automation.py

# Create materialized tables
python scripts/create_complete_materialized_tables.py
```

## 🔧 **Environment Variables Required**

### **Snowflake Connection**
```bash
SNOWFLAKE_USER=your_username
SNOWFLAKE_PASSWORD=your_password
SNOWFLAKE_ACCOUNT=your_account
SNOWFLAKE_WAREHOUSE=TRANSFORM_WH
SNOWFLAKE_DATABASE=MERCHANT_GROWTH
```

### **Tableau Server**
```bash
TABLEAU_SERVER_URL=your_server_url
TABLEAU_SITE_ID=your_site_id
TABLEAU_PAT_NAME=your_pat_name
TABLEAU_PAT_SECRET=your_pat_secret
```

### **AWS Configuration**
```bash
AWS_ACCOUNT_ID=your_aws_account
AWS_REGION=us-east-1
AWS_S3_BUCKET=your_bucket_name
AWS_IAM_ROLE_ARN=your_role_arn
```

## 📋 **Usage Examples**

### **Generate Test Data**
```bash
python scripts/generate_complete_dataset.py --merchants 50 --users 2000 --days 30
```

### **Create Analytics Tables**
```bash
python scripts/create_complete_materialized_tables.py
```

### **Publish to Tableau**
```bash
python scripts/publish_merchant_data_sources.py
```

### **Set Up Automation**
```bash
python scripts/setup_complete_tableau_automation.py
```

## ⚠️ **Important Notes**

1. **Credentials**: All scripts use environment variables for credentials
2. **Dependencies**: Ensure all required packages are installed
3. **Permissions**: Verify you have appropriate access to Snowflake and Tableau
4. **Testing**: Always test in development environment first
5. **Monitoring**: Check logs for any errors or issues

## 🆘 **Troubleshooting**

### **Common Issues**
- **Connection Errors**: Verify credentials in config files
- **Permission Denied**: Check Snowflake role and Tableau permissions
- **Missing Dependencies**: Install required Python packages
- **File Not Found**: Ensure configuration files exist and are properly formatted

### **Getting Help**
- Check the main project README for detailed documentation
- Review the comprehensive deployment guide
- Verify all environment variables are set correctly
- Check script logs for detailed error messages

---

**🎯 All scripts are ready for use after proper credential configuration!**





