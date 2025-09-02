#!/usr/bin/env python3
"""
Publish ONLY Merchant Data Sources to Tableau Server
Uses existing working infrastructure
"""

import os
import sys
from pathlib import Path
from dotenv import load_dotenv
import tableauserverclient as TSC
import logging

# Configure logging
logging.basicConfig(level=logging.INFO, format='%(asctime)s - %(levelname)s - %(message)s')
logger = logging.getLogger(__name__)

def load_config():
    """Load configuration from environment file"""
    config_path = "bi/tableau/config/tableau.env"
    if not os.path.exists(config_path):
        raise FileNotFoundError(f"Configuration file not found: {config_path}")
    
    load_dotenv(config_path)
    
    config = {
        'server_url': os.getenv("TABLEAU_SERVER_URL"),
        'site_id': os.getenv("TABLEAU_SITE_ID"),
        'pat_name': os.getenv("TABLEAU_PAT_NAME"),
        'pat_secret': os.getenv("TABLEAU_PAT_SECRET"),
        'project_name': os.getenv("TABLEAU_PROJECT", "Merchant Growth")
    }
    
    logger.info("Configuration loaded successfully")
    return config

def connect_to_tableau(config):
    """Connect to Tableau Server"""
    try:
        auth = TSC.PersonalAccessTokenAuth(
            config['pat_name'], 
            config['pat_secret'], 
            config['site_id']
        )
        server = TSC.Server(config['server_url'], use_server_version=True)
        server.auth.sign_in(auth)
        logger.info(f"Connected to Tableau Server: {config['server_url']}")
        return server
    except Exception as e:
        logger.error(f"Failed to connect to Tableau Server: {e}")
        raise

def ensure_project(server, project_name):
    """Ensure project exists, create if it doesn't"""
    try:
        projects, _ = server.projects.get()
        for project in projects:
            if project.name == project_name:
                logger.info(f"Using existing project: {project_name}")
                return project
                
        # Create new project
        new_project = TSC.ProjectItem(
            name=project_name, 
            content_permissions="ManagedByOwner",
            description="Merchant Growth Analytics - Self-Serve Data Sources"
        )
        server.projects.create(new_project)
        logger.info(f"Created new project: {project_name}")
        return new_project
        
    except Exception as e:
        logger.error(f"Failed to ensure project: {e}")
        raise

def publish_merchant_data_sources():
    """Publish ONLY merchant data sources"""
    print("🚀 PUBLISHING MERCHANT DATA SOURCES TO TABLEAU")
    print("=" * 60)
    print("📊 Publishing ONLY merchant analytics - no other data sources")
    print("=" * 60)
    
    # Load configuration
    config = load_config()
    
    # Connect to Tableau
    server = connect_to_tableau(config)
    
    # Ensure project exists
    project = ensure_project(server, config['project_name'])
    
    # Merchant data sources configuration
    merchant_data_sources = {
        "v_merchant_dashboard_overview_live.tds": {
            "name": "MG - Merchant Dashboard Overview (Live)",
            "tags": ["merchant-analytics", "self-serve", "live", "certified", "dashboard"]
        },
        "v_merchant_financial_analytics_live.tds": {
            "name": "MG - Merchant Financial Analytics (Live)",
            "tags": ["merchant-analytics", "self-serve", "live", "certified", "financial"]
        },
        "v_merchant_customer_insights_live.tds": {
            "name": "MG - Merchant Customer Insights (Live)",
            "tags": ["merchant-analytics", "self-serve", "live", "certified", "customer"]
        },
        "v_merchant_operational_excellence_live.tds": {
            "name": "MG - Merchant Operational Excellence (Live)",
            "tags": ["merchant-analytics", "self-serve", "live", "certified", "operational"]
        },
        "v_merchant_menu_optimization_live.tds": {
            "name": "MG - Merchant Menu Optimization (Live)",
            "tags": ["merchant-analytics", "self-serve", "live", "certified", "menu"]
        },
        "v_merchant_competitive_intelligence_live.tds": {
            "name": "MG - Merchant Competitive Intelligence (Live)",
            "tags": ["merchant-analytics", "self-serve", "live", "certified", "competitive"]
        }
    }
    
    # Publish each merchant data source
    ds_dir = Path("bi/tableau/merchant_data_sources_only")
    published_sources = []
    
    for filename, config_info in merchant_data_sources.items():
        file_path = ds_dir / filename
        
        if not file_path.exists():
            logger.warning(f"TDS file not found: {file_path}")
            continue
            
        try:
            logger.info(f"Publishing {config_info['name']} from {filename}...")
            
            # Create datasource item
            ds_item = TSC.DatasourceItem(
                project_id=project.id, 
                name=config_info['name']
            )
            
            # Publish with overwrite mode
            published_ds = server.datasources.publish(
                ds_item, 
                str(file_path), 
                TSC.Server.PublishMode.Overwrite
            )
            
            # Add tags
            published_ds.tags = set(config_info['tags'])
            server.datasources.update(published_ds)
            
            # Mark as certified
            published_ds.certified = True
            server.datasources.update(published_ds)
            
            published_sources.append((config_info['name'], published_ds.id))
            logger.info(f"Successfully published: {config_info['name']} (ID: {published_ds.id})")
            
        except Exception as e:
            logger.error(f"Failed to publish {config_info['name']}: {e}")
            continue
    
    # Summary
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
    server.auth.sign_out()
    logger.info("Tableau Server connection closed")

if __name__ == "__main__":
    publish_merchant_data_sources()
