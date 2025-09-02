# 🎯 **TABLEAU SELF-SERVE BI IMPLEMENTATION GUIDE**

## 📋 **OVERVIEW**

This guide provides complete implementation of a self-serve Tableau BI system for the GrubHub Merchant Growth Platform. The system enables business users to build their own dashboards using certified, live data sources without writing SQL.

---

## 🏗️ **ARCHITECTURE**

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Snowflake     │    │   Tableau       │    │   Business      │
│   Analytics     │───▶│   Server        │───▶│   Users         │
│   Views         │    │   (Live)        │    │   (Self-Serve)  │
└─────────────────┘    └─────────────────┘    └─────────────────┘
         │                       │                       │
         ▼                       ▼                       ▼
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Row-Level     │    │   Certified     │    │   Automated     │
│   Security      │    │   Data Sources  │    │   Refresh       │
└─────────────────┘    └─────────────────┘    └─────────────────┘
```

---

## 📊 **DATA SOURCES**

### **Published Data Sources**

| Data Source | Analytics View | Purpose | Key Metrics |
|-------------|----------------|---------|-------------|
| **MG – Item KPIs (Live)** | `v_item_cvr` | Item performance analysis | Views, orders, conversion rates |
| **MG – Ops KPIs (Live)** | `v_prep_time_metrics` | Operational efficiency | Prep times, late rates, ETA accuracy |
| **MG – Daypart (Live)** | `v_daypart_heatmap` | Time-based analysis | Orders by hour/day, peak periods |
| **MG – Geo Zones (Live)** | `v_zone_metrics` | Geographic performance | Delivery times, cancel rates by zone |
| **MG – Promo ROI (Live)** | `v_promo_iroas` | Promotion effectiveness | iROAS, incremental revenue, promo spend |
| **MG – Merchant Performance (Live)** | `v_merchant_performance` | Merchant health | Revenue, orders, ratings, growth |

### **Data Source Characteristics**

- **Connection Type**: Live (real-time data)
- **Authentication**: Embedded credentials or SSO pass-through
- **Certification**: All sources certified by Growth Analytics Team
- **Tags**: Organized by category (item-analytics, operations, etc.)
- **Security**: Row-level security by merchant_id

---

## 🔐 **SECURITY IMPLEMENTATION**

### **Row-Level Security (RLS)**

```sql
-- User access mapping
CREATE TABLE merchant_growth.security.user_access (
  user_login STRING NOT NULL,
  merchant_id STRING NOT NULL,
  access_level STRING DEFAULT 'READ',
  granted_by STRING,
  granted_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
  expires_at TIMESTAMP_NTZ,
  is_active BOOLEAN DEFAULT TRUE
);

-- Row access policy
CREATE ROW ACCESS POLICY merchant_growth.security.rap_merchant
AS (merchant_id STRING) RETURNS BOOLEAN ->
  CURRENT_ROLE() IN ('ROLE_ADMIN', 'ACCOUNTADMIN') OR
  EXISTS (
    SELECT 1 FROM merchant_growth.security.user_access u
    WHERE UPPER(u.user_login) = UPPER(CURRENT_USER())
      AND u.merchant_id = merchant_id
      AND u.is_active = TRUE
      AND (u.expires_at IS NULL OR u.expires_at > CURRENT_TIMESTAMP())
  );
```

### **User Management**

```sql
-- Grant access to user
CALL merchant_growth.security.sp_grant_merchant_access(
  'john.doe@grubhub.com', 
  'M001', 
  'READ'
);

-- Revoke access
CALL merchant_growth.security.sp_revoke_merchant_access(
  'john.doe@grubhub.com', 
  'M001'
);
```

---

## 🚀 **DEPLOYMENT STEPS**

### **1. Prerequisites**

- [ ] Tableau Server/Cloud access with Personal Access Token (PAT)
- [ ] Snowflake connectivity from Tableau Server
- [ ] Python environment with required packages
- [ ] Snowflake driver installed on Tableau Server

### **2. Configuration Setup**

```bash
# Copy and configure environment file
cp bi/tableau/config/tableau.env.example bi/tableau/config/tableau.env

# Edit configuration
nano bi/tableau/config/tableau.env
```

**Required Configuration:**
```bash
# Tableau Server
TABLEAU_SERVER_URL=https://your-tableau-server
TABLEAU_SITE_ID=your_site_id
TABLEAU_PAT_NAME=your_pat_name
TABLEAU_PAT_SECRET=your_pat_secret
TABLEAU_PROJECT=Merchant Growth

# Snowflake Connection
SNOWFLAKE_SERVER=your_account.snowflakecomputing.com
SNOWFLAKE_WAREHOUSE=BI_WH
SNOWFLAKE_DATABASE=MERCHANT_GROWTH
SNOWFLAKE_SCHEMA=ANALYTICS
SNOWFLAKE_ROLE=BI_ROLE
SNOWFLAKE_USER=tableau_service
SNOWFLAKE_PASSWORD=your_password
```

### **3. Install Dependencies**

```bash
cd bi/tableau
pip install -r requirements.txt
```

### **4. Deploy Snowflake Security**

```sql
-- Run security setup
-- warehouse/security/02_row_access_policies.sql

-- Create BI role and user
CREATE ROLE IF NOT EXISTS BI_ROLE;
CREATE USER IF NOT EXISTS tableau_service PASSWORD = 'secure_password';
GRANT ROLE BI_ROLE TO USER tableau_service;

-- Grant necessary permissions
GRANT USAGE ON DATABASE merchant_growth TO ROLE BI_ROLE;
GRANT USAGE ON SCHEMA merchant_growth.analytics TO ROLE BI_ROLE;
GRANT SELECT ON ALL VIEWS IN SCHEMA merchant_growth.analytics TO ROLE BI_ROLE;
```

### **5. Publish Data Sources**

```bash
# Run the publisher script
cd bi/tableau/automation
python publish_data_sources.py
```

**Expected Output:**
```
============================================================
TABLEAU DATA SOURCE PUBLISHING COMPLETE
============================================================
Successfully published 6 data sources:
  ✓ MG – Item KPIs (Live) (ID: abc123)
  ✓ MG – Ops KPIs (Live) (ID: def456)
  ✓ MG – Daypart (Live) (ID: ghi789)
  ✓ MG – Geo Zones (Live) (ID: jkl012)
  ✓ MG – Promo ROI (Live) (ID: mno345)
  ✓ MG – Merchant Performance (Live) (ID: pqr678)

Data sources are now available for self-serve analytics!
```

### **6. Schedule Extract Refreshes (Optional)**

```bash
# If converting to extracts for performance
python schedule_refresh.py
```

---

## 📈 **USAGE GUIDE**

### **For Business Users**

#### **Connecting to Data Sources**

1. **Open Tableau Desktop**
2. **Connect to Tableau Server**
3. **Browse to "Merchant Growth" project**
4. **Select certified data source** (e.g., "MG – Item KPIs (Live)")
5. **Start building visualizations**

#### **Available Fields by Data Source**

**MG – Item KPIs (Live)**
- `merchant_id`, `item_id`, `dt`
- `views`, `orders`, `item_cvr`, `preperiod_cvr`
- `category`, `price`, `is_popular`

**MG – Ops KPIs (Live)**
- `merchant_id`, `dt`
- `late_rate`, `eta_error_avg`, `prep_p80`
- `total_orders`, `on_time_rate`

**MG – Daypart (Live)**
- `merchant_id`, `dow`, `hod`
- `orders`, `revenue`, `avg_order_value`
- `day_name`, `hour_label`

**MG – Geo Zones (Live)**
- `zone_id`, `zone_name`, `city`, `state`
- `eta`, `cancel_rate`, `orders_per_km2`
- `base_delivery_fee`, `peak_delivery_fee`

**MG – Promo ROI (Live)**
- `merchant_id`, `promotion_id`, `dt`
- `iroas`, `incremental_cm`, `promo_spend`
- `promotion_name`, `promotion_type`

**MG – Merchant Performance (Live)**
- `merchant_id`, `merchant_name`, `dt`
- `total_orders`, `total_revenue`, `avg_order_value`
- `customer_count`, `rating_avg`, `growth_rate`

### **For Administrators**

#### **Monitoring Data Quality**

```sql
-- Check analytics health
SELECT * FROM merchant_growth.dq.v_analytics_health;

-- Check Tableau readiness
CALL merchant_growth.dq.sp_check_tableau_readiness();

-- Monitor user access
SELECT * FROM merchant_growth.security.v_user_access_summary;
```

#### **Managing User Access**

```sql
-- Grant access to new user
CALL merchant_growth.security.sp_grant_merchant_access(
  'new.user@grubhub.com', 
  'M001', 
  'READ',
  DATEADD(month, 6, CURRENT_DATE())  -- 6-month access
);

-- Check user's current access
SELECT * FROM merchant_growth.security.v_my_access;
```

---

## 🔧 **AUTOMATION & INTEGRATION**

### **Airflow Integration**

Add to your Airflow DAG before Tableau refresh:

```python
# Data quality check before Tableau refresh
check_analytics_ready = SnowflakeOperator(
    task_id="check_analytics_ready",
    snowflake_conn_id="snowflake",
    sql="CALL merchant_growth.dq.sp_assert_analytics_ready();",
)

# Tableau refresh task (if using extracts)
refresh_tableau_extracts = BashOperator(
    task_id="refresh_tableau_extracts",
    bash_command="cd bi/tableau/automation && python schedule_refresh.py",
)
```

### **Automated Publishing**

```bash
# Set up cron job for automated publishing
0 7 * * * cd /path/to/grubhub_growth/bi/tableau/automation && python publish_data_sources.py
```

---

## 📊 **DASHBOARD TEMPLATES**

### **Recommended Starter Dashboards**

#### **1. Merchant Readiness & Playbook**
- **Data Source**: MG – Merchant Performance (Live)
- **Key Sheets**:
  - Merchant Health Scorecard
  - Performance Rankings
  - Growth Trends
  - Action Items

#### **2. Action Impact Explorer**
- **Data Sources**: MG – Item KPIs (Live), MG – Promo ROI (Live)
- **Key Sheets**:
  - Item Performance Analysis
  - Promotion Effectiveness
  - ROI by Category
  - Optimization Opportunities

#### **3. Operational Excellence**
- **Data Sources**: MG – Ops KPIs (Live), MG – Daypart (Live)
- **Key Sheets**:
  - Prep Time Performance
  - Daypart Optimization
  - Delivery Efficiency
  - SLA Compliance

---

## 🛠️ **TROUBLESHOOTING**

### **Common Issues**

#### **1. Connection Errors**
```bash
# Check Snowflake connectivity
snowsql -a your_account -u tableau_service -d merchant_growth -s analytics

# Verify role permissions
SHOW GRANTS TO ROLE BI_ROLE;
```

#### **2. Data Not Appearing**
```sql
-- Check row-level security
SELECT * FROM merchant_growth.security.v_my_access;

-- Verify data exists
SELECT COUNT(*) FROM merchant_growth.analytics.v_merchant_performance;
```

#### **3. Performance Issues**
```sql
-- Check query performance
SELECT * FROM TABLE(INFORMATION_SCHEMA.QUERY_HISTORY())
WHERE QUERY_TEXT LIKE '%v_merchant_performance%'
ORDER BY START_TIME DESC LIMIT 10;
```

### **Log Files**

- **Publisher Log**: `tableau_publisher.log`
- **Scheduler Log**: `tableau_refresh_scheduler.log`
- **Airflow Logs**: Check Airflow UI for task logs

---

## 📈 **BEST PRACTICES**

### **For Data Source Design**

1. **Keep Views Denormalized**: Pre-join related data for easier consumption
2. **Use Meaningful Field Names**: Business-friendly column names
3. **Include Calculated Fields**: Pre-calculate common metrics
4. **Optimize for Performance**: Use appropriate data types and indexing

### **For User Management**

1. **Principle of Least Privilege**: Grant only necessary access
2. **Regular Access Reviews**: Audit user access quarterly
3. **Temporary Access**: Set expiration dates for temporary access
4. **Documentation**: Maintain access request procedures

### **For Monitoring**

1. **Data Quality Checks**: Run before Tableau refresh
2. **Performance Monitoring**: Track query performance
3. **Usage Analytics**: Monitor data source usage
4. **Alerting**: Set up alerts for data quality issues

---

## 🔄 **MAINTENANCE**

### **Regular Tasks**

#### **Weekly**
- Review data quality metrics
- Check analytics view performance
- Monitor user access patterns

#### **Monthly**
- Audit user access permissions
- Review and update data source documentation
- Performance optimization analysis

#### **Quarterly**
- User access review and cleanup
- Data source usage analysis
- Security policy updates

### **Updates and Upgrades**

```bash
# Update Tableau Server Client
pip install --upgrade tableauserverclient

# Update data sources
python publish_data_sources.py

# Refresh schedules
python schedule_refresh.py
```

---

## 📞 **SUPPORT**

### **Contact Information**

- **Analytics Team**: analytics@grubhub.com
- **Data Engineering**: data-eng@grubhub.com
- **Tableau Admin**: tableau-admin@grubhub.com

### **Documentation**

- **Technical Docs**: `/bi/docs/`
- **User Guides**: `/bi/docs/user_guides/`
- **API Reference**: `/bi/docs/api/`

---

## 🎯 **SUCCESS METRICS**

### **Adoption Metrics**
- Number of active users
- Data source usage frequency
- Dashboard creation rate
- User satisfaction scores

### **Performance Metrics**
- Query response times
- Data freshness
- System uptime
- Error rates

### **Business Impact**
- Time to insight
- Self-serve adoption rate
- Reduction in ad-hoc requests
- Data-driven decision making

---

*This guide provides a complete framework for self-serve Tableau BI implementation. For questions or support, contact the Analytics Team.*
