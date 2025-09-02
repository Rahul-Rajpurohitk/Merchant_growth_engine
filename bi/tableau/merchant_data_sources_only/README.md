# 📊 Tableau Data Source Files (.tds)

## ⚠️ **Important Notice**

The `.tds` files in this directory contain **connection information** that needs to be updated with your actual Snowflake credentials before use.

## 🔒 **Security Information**

These files contain:
- Snowflake server connection details
- Database and schema references
- Warehouse and role information
- **DO NOT** commit these files with real credentials to version control

## 📁 **Files in This Directory**

### **Live Connection Data Sources**
- `v_merchant_customer_insights_live.tds`
- `v_merchant_competitive_intelligence_live.tds`
- `v_merchant_financial_analytics_live.tds`
- `v_merchant_operational_excellence_live.tds`
- `v_merchant_menu_optimization_live.tds`
- `v_merchant_dashboard_overview_live.tds`

### **Stored Credentials Data Sources**
- `v_merchant_dashboard_overview_stored_creds.tds`
- `merchant_dashboard_base_fast.tds`

### **Server-Ready Data Sources**
- `v_merchant_dashboard_overview_server_ready.tds`

## 🔧 **Before Using These Files**

1. **Update Connection Details**: Replace `YOUR_SNOWFLAKE_ACCOUNT` with your actual Snowflake account
2. **Update Credentials**: Replace placeholder credentials with your actual Snowflake username/password
3. **Verify Permissions**: Ensure your Snowflake role has access to the required schemas
4. **Test Connections**: Verify the data sources can connect to your Snowflake instance

## 📋 **Required Updates**

### **Snowflake Connection**
```xml
<connection class="snowflake" 
           server="YOUR_SNOWFLAKE_ACCOUNT.snowflakecomputing.com" 
           dbname="MERCHANT_GROWTH" 
           schema="ANALYTICS" 
           warehouse="TRANSFORM_WH" 
           role="YOUR_ROLE">
```

### **Credentials (if embedded)**
```xml
<credentials embedded="false" 
            name="YOUR_USERNAME" 
            password="YOUR_PASSWORD"/>
```

## 🚀 **Usage Instructions**

1. **Copy the .tds files** to your Tableau Desktop/Server
2. **Update connection details** with your actual Snowflake credentials
3. **Test the connection** to ensure it works
4. **Publish to Tableau Server** if needed
5. **Set up refresh schedules** for automated data updates

## ⚠️ **Security Best Practices**

- **Never commit** .tds files with real credentials to version control
- **Use environment variables** or Tableau Server credential management
- **Rotate credentials** regularly
- **Limit access** to only necessary users
- **Monitor connections** for unusual activity

## 🔍 **Troubleshooting**

### **Connection Issues**
- Verify Snowflake account URL is correct
- Check username and password are valid
- Ensure the role has necessary permissions
- Verify the warehouse is running and accessible

### **Permission Issues**
- Check if your role can access the database/schema
- Verify warehouse usage permissions
- Ensure you can query the underlying views

---

**🎯 These data source files provide the foundation for your merchant analytics dashboards. Update them with your credentials and you'll be ready to build comprehensive merchant insights!**
