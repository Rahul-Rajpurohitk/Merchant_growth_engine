# 🚀 **TABLEAU SELF-SERVE BI DEPLOYMENT CHECKLIST**

## 📋 **PRE-DEPLOYMENT PREREQUISITES**

### **Infrastructure Requirements**
- [ ] **Tableau Server/Cloud** access with admin privileges
- [ ] **Personal Access Token (PAT)** created with appropriate permissions
- [ ] **Snowflake** connectivity from Tableau Server
- [ ] **Python 3.8+** environment available
- [ ] **Snowflake driver** installed on Tableau Server
- [ ] **Network connectivity** between Tableau Server and Snowflake

### **Security Requirements**
- [ ] **Snowflake BI role** created with appropriate permissions
- [ ] **Tableau service user** created in Snowflake
- [ ] **Row-level security** policies defined
- [ ] **User access mapping** table created
- [ ] **SSL/TLS** encryption configured

### **Data Requirements**
- [ ] **Analytics views** created and populated in Snowflake
- [ ] **Data quality framework** implemented and tested
- [ ] **Sample data** available for testing
- [ ] **Data freshness** monitoring in place

---

## 🔧 **CONFIGURATION SETUP**

### **Environment Configuration**
- [ ] **Copy configuration template**
  ```bash
  cp bi/tableau/config/tableau.env.example bi/tableau/config/tableau.env
  ```
- [ ] **Configure Tableau Server settings**
  - [ ] `TABLEAU_SERVER_URL` - Server URL
  - [ ] `TABLEAU_SITE_ID` - Site identifier
  - [ ] `TABLEAU_PAT_NAME` - PAT name
  - [ ] `TABLEAU_PAT_SECRET` - PAT secret
  - [ ] `TABLEAU_PROJECT` - Project name

- [ ] **Configure Snowflake connection**
  - [ ] `SNOWFLAKE_SERVER` - Account URL
  - [ ] `SNOWFLAKE_WAREHOUSE` - BI warehouse
  - [ ] `SNOWFLAKE_DATABASE` - Database name
  - [ ] `SNOWFLAKE_SCHEMA` - Analytics schema
  - [ ] `SNOWFLAKE_ROLE` - BI role
  - [ ] `SNOWFLAKE_USER` - Service user
  - [ ] `SNOWFLAKE_PASSWORD` - Service password

### **Python Dependencies**
- [ ] **Install required packages**
  ```bash
  cd bi/tableau
  pip install -r requirements.txt
  ```
- [ ] **Verify installation**
  ```bash
  python -c "import tableauserverclient; print('TSC installed successfully')"
  ```

---

## 🗄️ **SNOWFLAKE SETUP**

### **Security Implementation**
- [ ] **Run security setup script**
  ```sql
  -- Execute warehouse/security/02_row_access_policies.sql
  ```
- [ ] **Create BI role and user**
  ```sql
  CREATE ROLE IF NOT EXISTS BI_ROLE;
  CREATE USER IF NOT EXISTS tableau_service PASSWORD = 'secure_password';
  GRANT ROLE BI_ROLE TO USER tableau_service;
  ```
- [ ] **Grant necessary permissions**
  ```sql
  GRANT USAGE ON DATABASE merchant_growth TO ROLE BI_ROLE;
  GRANT USAGE ON SCHEMA merchant_growth.analytics TO ROLE BI_ROLE;
  GRANT SELECT ON ALL VIEWS IN SCHEMA merchant_growth.analytics TO ROLE BI_ROLE;
  ```

### **Data Quality Framework**
- [ ] **Run data quality setup**
  ```sql
  -- Execute warehouse/dq/05_analytics_assertions.sql
  ```
- [ ] **Test data quality procedures**
  ```sql
  CALL merchant_growth.dq.sp_assert_analytics_ready();
  CALL merchant_growth.dq.sp_check_tableau_readiness();
  ```

### **User Access Setup**
- [ ] **Create initial user access**
  ```sql
  -- Add test users
  CALL merchant_growth.security.sp_grant_merchant_access(
    'test.user@grubhub.com', 'M001', 'READ'
  );
  ```
- [ ] **Verify access controls**
  ```sql
  SELECT * FROM merchant_growth.security.v_user_access_summary;
  ```

---

## 📊 **DATA SOURCE CREATION**

### **TDS File Preparation**
- [ ] **Verify TDS files exist**
  - [ ] `mg_item_kpis_live.tds`
  - [ ] `mg_ops_kpis_live.tds`
  - [ ] `mg_daypart_live.tds`
  - [ ] `mg_geo_zones_live.tds`
  - [ ] `mg_promo_roi_live.tds`
  - [ ] `mg_merchant_perf_live.tds`

- [ ] **Validate TDS file content**
  - [ ] Check placeholder replacement logic
  - [ ] Verify connection parameters
  - [ ] Confirm view names match Snowflake

### **Test Publishing**
- [ ] **Run publisher in test mode**
  ```bash
  cd bi/tableau/automation
  python publish_data_sources.py
  ```
- [ ] **Verify data sources created**
  - [ ] Check Tableau Server for published sources
  - [ ] Verify certification and tags applied
  - [ ] Test connection to each data source

---

## 🔐 **SECURITY VALIDATION**

### **Row-Level Security Testing**
- [ ] **Test with different users**
  ```sql
  -- Test as admin user
  SELECT COUNT(*) FROM merchant_growth.analytics.v_merchant_performance;
  
  -- Test as restricted user
  -- Should only see authorized merchants
  ```
- [ ] **Verify access controls**
  - [ ] Users see only their authorized merchants
  - [ ] Admin users see all data
  - [ ] Expired access is properly restricted

### **Connection Security**
- [ ] **Test embedded credentials**
  - [ ] Verify connection works with embedded user/password
  - [ ] Check credential security in Tableau Server
- [ ] **Test SSO pass-through** (if applicable)
  - [ ] Verify OAuth configuration
  - [ ] Test user identity propagation

---

## 📈 **PERFORMANCE OPTIMIZATION**

### **Query Performance**
- [ ] **Test view performance**
  ```sql
  -- Check query execution times
  SELECT * FROM TABLE(INFORMATION_SCHEMA.QUERY_HISTORY())
  WHERE QUERY_TEXT LIKE '%v_merchant_performance%'
  ORDER BY START_TIME DESC LIMIT 10;
  ```
- [ ] **Optimize slow queries**
  - [ ] Add appropriate indexes
  - [ ] Optimize view definitions
  - [ ] Consider materialized views if needed

### **Resource Management**
- [ ] **Configure warehouse sizing**
  ```sql
  ALTER WAREHOUSE BI_WH SET WAREHOUSE_SIZE = 'MEDIUM';
  ```
- [ ] **Set up auto-suspend**
  ```sql
  ALTER WAREHOUSE BI_WH SET AUTO_SUSPEND = 300;
  ```

---

## 🔄 **AUTOMATION SETUP**

### **Extract Refresh Scheduling**
- [ ] **Set up refresh schedules**
  ```bash
  cd bi/tableau/automation
  python schedule_refresh.py
  ```
- [ ] **Verify schedule creation**
  - [ ] Check Tableau Server schedules
  - [ ] Verify data sources assigned
  - [ ] Test manual refresh

### **Airflow Integration**
- [ ] **Add data quality checks to DAG**
  ```python
  # Add to orchestration/airflow/dags/merchant_growth_daily.py
  check_analytics_ready = SnowflakeOperator(
      task_id="check_analytics_ready",
      snowflake_conn_id="snowflake",
      sql="CALL merchant_growth.dq.sp_assert_analytics_ready();",
  )
  ```
- [ ] **Test DAG execution**
  - [ ] Verify data quality checks pass
  - [ ] Confirm no blocking errors
  - [ ] Check log output

---

## 👥 **USER ONBOARDING**

### **Access Provisioning**
- [ ] **Create user access procedures**
  - [ ] Document access request process
  - [ ] Define approval workflow
  - [ ] Set up access expiration policies
- [ ] **Onboard initial users**
  ```sql
  -- Grant access to pilot users
  CALL merchant_growth.security.sp_grant_merchant_access(
    'pilot.user1@grubhub.com', 'M001', 'READ'
  );
  ```

### **Training and Documentation**
- [ ] **Create user documentation**
  - [ ] Connection guide
  - [ ] Field reference
  - [ ] Best practices
- [ ] **Conduct training sessions**
  - [ ] Data source overview
  - [ ] Security policies
  - [ ] Troubleshooting guide

---

## 📊 **MONITORING AND ALERTING**

### **Data Quality Monitoring**
- [ ] **Set up automated checks**
  ```sql
  -- Create monitoring dashboard
  SELECT * FROM merchant_growth.dq.v_analytics_health;
  ```
- [ ] **Configure alerts**
  - [ ] Data freshness alerts
  - [ ] Quality violation notifications
  - [ ] Performance degradation warnings

### **Usage Analytics**
- [ ] **Track data source usage**
  - [ ] Monitor connection frequency
  - [ ] Track user adoption
  - [ ] Measure query performance
- [ ] **Set up reporting**
  - [ ] Weekly usage reports
  - [ ] Monthly adoption metrics
  - [ ] Quarterly performance reviews

---

## 🧪 **TESTING AND VALIDATION**

### **End-to-End Testing**
- [ ] **Test complete workflow**
  - [ ] Data ingestion → Analytics views → Tableau
  - [ ] User access → Data visibility → Dashboard creation
  - [ ] Data quality checks → Alert generation → Resolution
- [ ] **Performance testing**
  - [ ] Load testing with multiple users
  - [ ] Concurrent query testing
  - [ ] Peak usage simulation

### **Security Testing**
- [ ] **Penetration testing**
  - [ ] Test access controls
  - [ ] Verify data isolation
  - [ ] Check audit logging
- [ ] **Compliance validation**
  - [ ] Data privacy requirements
  - [ ] Security standards compliance
  - [ ] Audit trail completeness

---

## 📋 **GO-LIVE CHECKLIST**

### **Final Validation**
- [ ] **All prerequisites completed**
- [ ] **Configuration verified**
- [ ] **Security tested**
- [ ] **Performance validated**
- [ ] **Users onboarded**
- [ ] **Monitoring active**
- [ ] **Documentation complete**

### **Launch Sequence**
1. [ ] **Announce go-live**
2. [ ] **Enable user access**
3. [ ] **Monitor system health**
4. [ ] **Collect user feedback**
5. [ ] **Address initial issues**
6. [ ] **Scale to full user base**

---

## 🔄 **POST-DEPLOYMENT**

### **Ongoing Maintenance**
- [ ] **Weekly health checks**
  - [ ] Data quality review
  - [ ] Performance monitoring
  - [ ] User access audit
- [ ] **Monthly optimization**
  - [ ] Query performance analysis
  - [ ] User adoption review
  - [ ] Security policy updates
- [ ] **Quarterly review**
  - [ ] System performance assessment
  - [ ] User satisfaction survey
  - [ ] Feature enhancement planning

### **Continuous Improvement**
- [ ] **Gather user feedback**
- [ ] **Identify optimization opportunities**
- [ ] **Plan feature enhancements**
- [ ] **Update documentation**
- [ ] **Expand user base**

---

## 📞 **SUPPORT AND ESCALATION**

### **Support Contacts**
- [ ] **Primary support**: Analytics Team
- [ ] **Technical support**: Data Engineering
- [ ] **Tableau admin**: Tableau Administrator
- [ ] **Security issues**: Security Team

### **Escalation Procedures**
- [ ] **Define escalation matrix**
- [ ] **Document issue resolution procedures**
- [ ] **Set up on-call rotation**
- [ ] **Establish communication channels**

---

## ✅ **DEPLOYMENT SIGN-OFF**

### **Stakeholder Approvals**
- [ ] **Data Engineering**: Technical implementation
- [ ] **Analytics Team**: Business requirements
- [ ] **Security Team**: Security validation
- [ ] **Business Users**: User acceptance testing
- [ ] **Project Sponsor**: Final approval

### **Documentation**
- [ ] **Deployment report completed**
- [ ] **Lessons learned documented**
- [ ] **Support procedures finalized**
- [ ] **Training materials archived**

---

*This checklist ensures comprehensive deployment of the Tableau self-serve BI system. Complete all items before go-live and maintain ongoing compliance post-deployment.*
