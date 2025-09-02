#!/usr/bin/env python3
"""
Publish Merchant Data Sources to Tableau Server - MERCHANT ONLY
"""

import os
import sys
import logging
from tableau_api_lib import TableauServerConnection
from tableau_api_lib.utils import querying
import snowflake.connector

# Configure logging
logging.basicConfig(level=logging.INFO, format='%(asctime)s - %(levelname)s - %(message)s')
logger = logging.getLogger(__name__)

def load_config():
    """Load Tableau configuration from environment file"""
    config = {}
    config_file = "bi/tableau/config/tableau.env"
    
    if os.path.exists(config_file):
        with open(config_file, 'r') as f:
            for line in f:
                line = line.strip()
                if line and not line.startswith('#') and '=' in line:
                    key, value = line.split('=', 1)
                    config[key] = value
        logger.info("Configuration loaded successfully")
    else:
        logger.error(f"Configuration file not found: {config_file}")
        sys.exit(1)
    
    return config

def connect_to_tableau(config):
    """Connect to Tableau Server"""
    try:
        tableau_config = {
            'tableau_prod': {
                'server': config['TABLEAU_SERVER_URL'],
                'api_version': '3.26',
                'username': config.get('TABLEAU_USERNAME', ''),
                'password': config.get('TABLEAU_PASSWORD', ''),
                'site_name': config['TABLEAU_SITE_ID'],
                'personal_access_token_name': config['TABLEAU_PAT_NAME'],
                'personal_access_token_secret': config['TABLEAU_PAT_SECRET']
            }
        }
        
        conn = TableauServerConnection(tableau_config, env='tableau_prod')
        conn.sign_in()
        logger.info(f"Signed into {config['TABLEAU_SERVER_URL']} as user with id {conn.user_id}")
        return conn
    except Exception as e:
        logger.error(f"Failed to connect to Tableau: {e}")
        sys.exit(1)

def connect_to_snowflake(config):
    """Connect to Snowflake to verify data"""
    try:
        conn = snowflake.connector.connect(
            user=config['SNOWFLAKE_USER'],
            password=config['SNOWFLAKE_PASSWORD'],
            account=config['SNOWFLAKE_SERVER'].replace('.snowflakecomputing.com', ''),
            warehouse=config['SNOWFLAKE_WAREHOUSE'],
            database=config['SNOWFLAKE_DATABASE']
        )
        logger.info("Successfully connected to Snowflake")
        return conn
    except Exception as e:
        logger.error(f"Failed to connect to Snowflake: {e}")
        sys.exit(1)

def verify_merchant_views(snowflake_conn):
    """Verify that merchant views exist and have data"""
    logger.info("Verifying merchant views in Snowflake...")
    
    merchant_views = [
        'V_MERCHANT_DASHBOARD_OVERVIEW',
        'V_MERCHANT_FINANCIAL_ANALYTICS',
        'V_MERCHANT_CUSTOMER_INSIGHTS',
        'V_MERCHANT_OPERATIONAL_EXCELLENCE',
        'V_MERCHANT_MENU_OPTIMIZATION',
        'V_MERCHANT_COMPETITIVE_INTELLIGENCE'
    ]
    
    cursor = snowflake_conn.cursor()
    
    for view in merchant_views:
        try:
            cursor.execute(f"SELECT COUNT(*) FROM MERCHANT_GROWTH.ANALYTICS.{view}")
            count = cursor.fetchone()[0]
            logger.info(f"✓ {view}: {count} rows")
        except Exception as e:
            logger.error(f"✗ {view}: {e}")
            return False
    
    cursor.close()
    return True

def publish_merchant_data_sources(tableau_conn, config):
    """Publish merchant data sources to Tableau"""
    logger.info("Publishing merchant data sources to Tableau...")
    
    # Get or create project
    projects = querying.get_projects_dataframe(tableau_conn)
    project_name = config['TABLEAU_PROJECT']
    
    if project_name in projects['name'].values:
        project_id = projects[projects['name'] == project_name]['id'].iloc[0]
        logger.info(f"Using existing project: {project_name}")
    else:
        # Create new project
        project_response = tableau_conn.create_project(project_name)
        project_id = project_response.json()['project']['id']
        logger.info(f"Created new project: {project_name}")
    
    # Data sources directory
    data_sources_dir = "bi/tableau/merchant_data_sources_only"
    
    if not os.path.exists(data_sources_dir):
        logger.error(f"Data sources directory not found: {data_sources_dir}")
        return False
    
    published_sources = []
    
    # Publish each merchant data source
    for filename in os.listdir(data_sources_dir):
        if filename.endswith('.tds'):
            filepath = os.path.join(data_sources_dir, filename)
            
            # Extract display name from filename
            display_name = filename.replace('_live.tds', '').replace('v_', '').replace('_', ' ').title()
            display_name = f"MG - {display_name} (Live)"
            
            logger.info(f"Publishing {display_name} from {filename}...")
            
            try:
                # Publish the data source
                with open(filepath, 'rb') as f:
                    publish_response = tableau_conn.publish_data_source(
                        file_path=filepath,
                        datasource_name=display_name,
                        project_id=project_id,
                        connection_credentials=None,
                        overwrite=True
                    )
                
                datasource_id = publish_response.json()['datasource']['id']
                
                # Add tags for organization
                tags = ['merchant-analytics', 'self-serve', 'live', 'certified']
                tableau_conn.update_data_source(datasource_id, tags=tags)
                
                # Mark as certified
                tableau_conn.update_data_source(datasource_id, certified=True)
                
                published_sources.append((display_name, datasource_id))
                logger.info(f"Successfully published: {display_name} (ID: {datasource_id})")
                
            except Exception as e:
                logger.error(f"Failed to publish {display_name}: {e}")
    
    return published_sources

def main():
    """Main function to publish merchant data sources"""
    print("🚀 PUBLISHING MERCHANT DATA SOURCES TO TABLEAU")
    print("=" * 60)
    print("📊 Publishing ONLY merchant analytics - no other data sources")
    print("=" * 60)
    
    # Load configuration
    config = load_config()
    
    # Connect to Snowflake and verify data
    snowflake_conn = connect_to_snowflake(config)
    if not verify_merchant_views(snowflake_conn):
        logger.error("Merchant views verification failed")
        sys.exit(1)
    snowflake_conn.close()
    
    # Connect to Tableau
    tableau_conn = connect_to_tableau(config)
    
    # Publish data sources
    published_sources = publish_merchant_data_sources(tableau_conn, config)
    
    if published_sources:
        print(f"\n🎯 SUCCESSFULLY PUBLISHED {len(published_sources)} MERCHANT DATA SOURCES")
        print("=" * 60)
        
        for display_name, datasource_id in published_sources:
            print(f"✅ {display_name} (ID: {datasource_id})")
        
        print(f"\n📊 All merchant analytics are now available in Tableau!")
        print("🔗 Users can connect to these certified data sources")
        print("📈 Ready for self-serve merchant analytics!")
    else:
        logger.error("No data sources were published successfully")
        sys.exit(1)
    
    # Sign out
    tableau_conn.sign_out()
    logger.info("Tableau Server connection closed")

if __name__ == "__main__":
    main()
