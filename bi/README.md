# 🎯 **GRUBHUB MERCHANT GROWTH - BUSINESS INTELLIGENCE LAYER**

## 📋 **OVERVIEW**

The Business Intelligence (BI) layer provides a complete self-serve analytics solution for the GrubHub Merchant Growth Platform. This implementation enables business users to build their own dashboards using certified, live data sources without writing SQL.

---

## 🏗️ **ARCHITECTURE**

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Snowflake     │    ┌─────────────────┐    │   Business      │
│   Analytics     │───▶│   Tableau       │───▶│   Users         │
│   Views         │    │   Server        │    │   (Self-Serve)  │
└─────────────────┘    │   (Live)        │    └─────────────────┘
         │              └─────────────────┘             │
         ▼                       │                       ▼
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Row-Level     │    │   Certified     │    │   Automated     │
│   Security      │    │   Data Sources  │    │   Refresh       │
└─────────────────┘    └─────────────────┘    └─────────────────┘
```

---

## 📊 **IMPLEMENTED COMPONENTS**

### **1. Tableau Data Sources (6 Certified Sources)**

| Data Source | Analytics View | Purpose | Key Metrics |
|-------------|----------------|---------|-------------|
| **MG – Item KPIs (Live)** | `v_item_cvr` | Item performance analysis | Views, orders, conversion rates |
| **MG – Ops KPIs (Live)** | `v_prep_time_metrics` | Operational efficiency | Prep times, late rates, ETA accuracy |
| **MG – Daypart (Live)** | `v_daypart_heatmap` | Time-based analysis | Orders by hour/day, peak periods |
| **MG – Geo Zones (Live)** | `v_zone_metrics` | Geographic performance | Delivery times, cancel rates by zone |
| **MG – Promo ROI (Live)** | `v_promo_iroas` | Promotion effectiveness | iROAS, incremental revenue, promo spend |
| **MG – Merchant Performance (Live)** | `v_merchant_performance` | Merchant health | Revenue, orders, ratings, growth |

### **2. Security Framework**

- **Row-Level Security (RLS)**: Automatic merchant-based data filtering
- **User Access Management**: Granular access control with expiration
- **Audit Trail**: Complete access logging and monitoring
- **SSO Integration**: Support for OAuth pass-through authentication

### **3. Automation System**

- **Data Source Publisher**: Automated publishing with certification
- **Extract Refresh Scheduler**: Automated refresh management
- **Data Quality Guardrails**: Pre-refresh quality checks
- **Airflow Integration**: Seamless orchestration integration

---

## 📁 **PROJECT STRUCTURE**

```
bi/
├── tableau/
│   ├── config/
│   │   └── tableau.env                 # Environment configuration
│   ├── data_sources/
│   │   ├── mg_item_kpis_live.tds      # Item KPIs data source
│   │   ├── mg_ops_kpis_live.tds       # Operations KPIs data source
│   │   ├── mg_daypart_live.tds        # Daypart analysis data source
│   │   ├── mg_geo_zones_live.tds      # Geographic zones data source
│   │   ├── mg_promo_roi_live.tds      # Promotion ROI data source
│   │   └── mg_merchant_perf_live.tds  # Merchant performance data source
│   ├── automation/
│   │   ├── publish_data_sources.py    # Data source publisher
│   │   └── schedule_refresh.py        # Extract refresh scheduler
│   ├── requirements.txt               # Python dependencies
│   └── DEPLOYMENT_CHECKLIST.md        # Deployment checklist
└── docs/
    └── tableau_self_serve_guide.md    # Comprehensive user guide
```

---

## 🚀 **QUICK START**

### **1. Prerequisites**

- Tableau Server/Cloud access with Personal Access Token (PAT)
- Snowflake connectivity from Tableau Server
- Python 3.8+ environment
- Snowflake driver installed on Tableau Server

### **2. Configuration**

```bash
# Copy and configure environment file
cp bi/tableau/config/tableau.env.example bi/tableau/config/tableau.env

# Edit configuration with your settings
nano bi/tableau/config/tableau.env
```

### **3. Install Dependencies**

```bash
cd bi/tableau
pip install -r requirements.txt
```

### **4. Deploy Security (RLS Commented Out for Demo)**

```sql
-- Run security setup (RLS components commented out for demo)
-- warehouse/security/02_row_access_policies.sql

-- Create BI role and user
CREATE ROLE IF NOT EXISTS BI_ROLE;
CREATE USER IF NOT EXISTS tableau_service PASSWORD = 'secure_password';
GRANT ROLE BI_ROLE TO USER tableau_service;
```

### **5. Publish Data Sources**

```bash
cd bi/tableau/automation
python publish_data_sources.py
```

---

## 🔐 **SECURITY FEATURES (RLS Commented Out for Demo)**

### **Row-Level Security (Available but Commented Out)**

```sql
-- Grant access to user (RLS commented out for demo)
-- CALL merchant_growth.security.sp_grant_merchant_access(
--   'user@grubhub.com', 'M001', 'READ'
-- );

-- Check user access (RLS commented out for demo)
-- SELECT * FROM merchant_growth.security.v_my_access;
```

### **Data Quality Guardrails**

```sql
-- Check analytics readiness
CALL merchant_growth.dq.sp_assert_analytics_ready();

-- Monitor health
SELECT * FROM merchant_growth.dq.v_analytics_health;
```

---

## 📈 **USAGE FOR BUSINESS USERS**

### **Connecting to Data Sources**

1. **Open Tableau Desktop**
2. **Connect to Tableau Server**
3. **Browse to "Merchant Growth" project**
4. **Select certified data source**
5. **Start building visualizations**

### **Available Fields**

**MG – Item KPIs (Live)**
- `merchant_id`, `item_id`, `dt`
- `views`, `orders`, `item_cvr`, `preperiod_cvr`
- `category`, `price`, `is_popular`

**MG – Merchant Performance (Live)**
- `merchant_id`, `merchant_name`, `dt`
- `total_orders`, `total_revenue`, `avg_order_value`
- `customer_count`, `rating_avg`, `growth_rate`

*See full documentation for complete field reference*

---

## 🔧 **AUTOMATION & INTEGRATION**

### **Airflow Integration**

```python
# Add to your Airflow DAG
check_analytics_ready = SnowflakeOperator(
    task_id="check_analytics_ready",
    snowflake_conn_id="snowflake",
    sql="CALL merchant_growth.dq.sp_assert_analytics_ready();",
)
```

### **Automated Publishing**

```bash
# Set up cron job for automated publishing
0 7 * * * cd /path/to/grubhub_growth/bi/tableau/automation && python publish_data_sources.py
```

---

## 📊 **RECOMMENDED DASHBOARDS**

### **1. Merchant Readiness & Playbook**
- **Data Source**: MG – Merchant Performance (Live)
- **Purpose**: Merchant health monitoring and action planning

### **2. Action Impact Explorer**
- **Data Sources**: MG – Item KPIs (Live), MG – Promo ROI (Live)
- **Purpose**: Optimization opportunity identification

### **3. Operational Excellence**
- **Data Sources**: MG – Ops KPIs (Live), MG – Daypart (Live)
- **Purpose**: Operational efficiency monitoring

---

## 🛠️ **TROUBLESHOOTING**

### **Common Issues**

#### **Connection Errors**
```bash
# Check Snowflake connectivity
snowsql -a your_account -u tableau_service -d merchant_growth -s analytics
```

#### **Data Not Appearing**
```sql
-- Check row-level security
SELECT * FROM merchant_growth.security.v_my_access;
```

#### **Performance Issues**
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

## 📚 **DOCUMENTATION**

### **User Guides**

- **[Tableau Self-Serve Guide](docs/tableau_self_serve_guide.md)**: Comprehensive implementation guide
- **[Deployment Checklist](tableau/DEPLOYMENT_CHECKLIST.md)**: Step-by-step deployment guide

### **Technical Documentation**

- **Data Source Specifications**: Field definitions and business logic
- **Security Implementation**: RLS policies and user management
- **Automation Scripts**: Publisher and scheduler documentation

---

## 📈 **MONITORING & METRICS**

### **Key Metrics**

- **Adoption**: Number of active users, data source usage
- **Performance**: Query response times, system uptime
- **Quality**: Data freshness, error rates
- **Business Impact**: Time to insight, self-serve adoption

### **Monitoring Views**

```sql
-- Analytics health monitoring
SELECT * FROM merchant_growth.dq.v_analytics_health;

-- User access monitoring
SELECT * FROM merchant_growth.security.v_user_access_summary;

-- Tableau readiness check
CALL merchant_growth.dq.sp_check_tableau_readiness();
```

---

## 🔄 **MAINTENANCE**

### **Regular Tasks**

#### **Weekly**
- Review data quality metrics
- Check analytics view performance
- Monitor user access patterns

#### **Monthly**
- Audit user access permissions
- Review and update documentation
- Performance optimization analysis

#### **Quarterly**
- User access review and cleanup
- Data source usage analysis
- Security policy updates

---

## 📞 **SUPPORT**

### **Contact Information**

- **Analytics Team**: analytics@grubhub.com
- **Data Engineering**: data-eng@grubhub.com
- **Tableau Admin**: tableau-admin@grubhub.com

### **Escalation Procedures**

1. **Check documentation** for common solutions
2. **Review log files** for error details
3. **Contact Analytics Team** for technical support
4. **Escalate to Data Engineering** for infrastructure issues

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

## 🚀 **NEXT STEPS**

### **Immediate Actions**

1. **Configure environment** with your Tableau Server details
2. **Deploy security framework** in Snowflake
3. **Publish data sources** using automation scripts
4. **Onboard pilot users** for testing
5. **Monitor system health** and performance

### **Future Enhancements**

- **Additional data sources** for new business needs
- **Advanced analytics** integration
- **Mobile optimization** for dashboards
- **AI-powered insights** and recommendations

---

*This BI layer provides a complete self-serve analytics solution. For questions or support, contact the Analytics Team.*
