#!/usr/bin/env python3
"""
Tableau Data Source Publisher for GrubHub Merchant Growth Platform
Automates the publishing of certified, self-serve data sources to Tableau Server
"""

import os
import sys
from pathlib import Path
from dotenv import load_dotenv
import tableauserverclient as TSC
import logging
from typing import Dict, List, Optional

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler('tableau_publisher.log'),
        logging.StreamHandler(sys.stdout)
    ]
)
logger = logging.getLogger(__name__)

class TableauPublisher:
    """Handles publishing of Tableau data sources with automation"""
    
    def __init__(self, config_path: str = "bi/tableau/config/tableau.env"):
        """Initialize publisher with configuration"""
        self.config_path = config_path
        self.load_config()
        self.server = None
        self.auth = None
        
    def load_config(self):
        """Load configuration from environment file"""
        if not os.path.exists(self.config_path):
            raise FileNotFoundError(f"Configuration file not found: {self.config_path}")
        
        load_dotenv(self.config_path)
        
        # Required configuration
        self.server_url = os.getenv("TABLEAU_SERVER_URL")
        self.site_id = os.getenv("TABLEAU_SITE_ID")
        self.pat_name = os.getenv("TABLEAU_PAT_NAME")
        self.pat_secret = os.getenv("TABLEAU_PAT_SECRET")
        self.project_name = os.getenv("TABLEAU_PROJECT", "Merchant Growth")
        
        # Snowflake configuration
        self.snowflake_server = os.getenv("SNOWFLAKE_SERVER")
        self.snowflake_warehouse = os.getenv("SNOWFLAKE_WAREHOUSE")
        self.snowflake_database = os.getenv("SNOWFLAKE_DATABASE")
        self.snowflake_schema = os.getenv("SNOWFLAKE_SCHEMA")
        self.snowflake_role = os.getenv("SNOWFLAKE_ROLE")
        self.snowflake_user = os.getenv("SNOWFLAKE_USER")
        self.snowflake_password = os.getenv("SNOWFLAKE_PASSWORD")
        
        # Validate required configuration
        required_vars = [
            "TABLEAU_SERVER_URL", "TABLEAU_SITE_ID", "TABLEAU_PAT_NAME", 
            "TABLEAU_PAT_SECRET", "SNOWFLAKE_SERVER", "SNOWFLAKE_WAREHOUSE",
            "SNOWFLAKE_DATABASE", "SNOWFLAKE_SCHEMA", "SNOWFLAKE_ROLE"
        ]
        
        missing_vars = [var for var in required_vars if not os.getenv(var)]
        if missing_vars:
            raise ValueError(f"Missing required configuration: {missing_vars}")
        
        logger.info("Configuration loaded successfully")
        
    def connect_to_server(self):
        """Establish connection to Tableau Server"""
        try:
            self.auth = TSC.PersonalAccessTokenAuth(
                self.pat_name, 
                self.pat_secret, 
                self.site_id
            )
            self.server = TSC.Server(self.server_url, use_server_version=True)
            self.server.auth.sign_in(self.auth)
            logger.info(f"Connected to Tableau Server: {self.server_url}")
        except Exception as e:
            logger.error(f"Failed to connect to Tableau Server: {e}")
            raise
            
    def ensure_project(self, name: str) -> TSC.ProjectItem:
        """Ensure project exists, create if it doesn't"""
        try:
            projects, _ = self.server.projects.get()
            for project in projects:
                if project.name == name:
                    logger.info(f"Found existing project: {name}")
                    return project
                    
            # Create new project
            new_project = TSC.ProjectItem(
                name=name, 
                content_permissions="ManagedByOwner",
                description="Merchant Growth Analytics - Self-Serve Data Sources"
            )
            created_project = self.server.projects.create(new_project)
            logger.info(f"Created new project: {name}")
            return created_project
            
        except Exception as e:
            logger.error(f"Failed to ensure project {name}: {e}")
            raise
            
    def process_tds_file(self, file_path: Path) -> str:
        """Process TDS file and replace placeholders with actual values"""
        try:
            content = file_path.read_text()
            
            # Replace placeholders with actual values
            replacements = {
                '<SNOWFLAKE_SERVER>': self.snowflake_server,
                '<SNOWFLAKE_WAREHOUSE>': self.snowflake_warehouse,
                '<SNOWFLAKE_ROLE>': self.snowflake_role,
                '<SNOWFLAKE_USER>': self.snowflake_user or '',
                '<SNOWFLAKE_PASSWORD>': self.snowflake_password or ''
            }
            
            for placeholder, value in replacements.items():
                content = content.replace(placeholder, value)
                
            # Create temporary processed file
            temp_file = file_path.parent / f"temp_{file_path.name}"
            temp_file.write_text(content)
            
            return str(temp_file)
            
        except Exception as e:
            logger.error(f"Failed to process TDS file {file_path}: {e}")
            raise
            
    def certify_and_tag(self, datasource: TSC.DatasourceItem, tags: List[str] = None) -> TSC.DatasourceItem:
        """Certify data source and apply tags"""
        try:
            if tags is None:
                tags = ["certified", "merchant-growth", "self-serve", "live"]
                
            datasource.certified = True
            datasource.certification_note = "Certified by Growth Analytics Team - Self-Serve Ready"
            datasource.tags = set(tags)
            
            updated_ds = self.server.datasources.update(datasource)
            logger.info(f"Certified and tagged data source: {datasource.name}")
            return updated_ds
            
        except Exception as e:
            logger.error(f"Failed to certify data source {datasource.name}: {e}")
            raise
            
    def publish_data_source(self, file_path: Path, project: TSC.ProjectItem, 
                           publish_name: str, tags: List[str] = None) -> TSC.DatasourceItem:
        """Publish a single data source"""
        try:
            if not file_path.exists():
                logger.warning(f"TDS file not found: {file_path}")
                return None
                
            # Process TDS file with actual values
            processed_file = self.process_tds_file(file_path)
            
            # Create datasource item
            ds_item = TSC.DatasourceItem(
                project_id=project.id, 
                name=publish_name
            )
            
            logger.info(f"Publishing {publish_name} from {file_path.name}...")
            
            # Publish with overwrite mode
            published_ds = self.server.datasources.publish(
                ds_item, 
                processed_file, 
                TSC.Server.PublishMode.Overwrite
            )
            
            # Certify and tag
            certified_ds = self.certify_and_tag(published_ds, tags)
            
            # Clean up temporary file
            Path(processed_file).unlink(missing_ok=True)
            
            logger.info(f"Successfully published: {publish_name} (ID: {certified_ds.id})")
            return certified_ds
            
        except Exception as e:
            logger.error(f"Failed to publish {publish_name}: {e}")
            # Clean up temporary file on error
            Path(processed_file).unlink(missing_ok=True)
            raise
            
    def publish_all_data_sources(self):
        """Publish all configured data sources"""
        # Data source configuration
        data_sources = {
            "mg_item_kpis_live.tds": {
                "name": "MG – Item KPIs (Live)",
                "tags": ["certified", "merchant-growth", "self-serve", "live", "item-analytics"]
            },
            "mg_ops_kpis_live.tds": {
                "name": "MG – Ops KPIs (Live)",
                "tags": ["certified", "merchant-growth", "self-serve", "live", "operations"]
            },
            "mg_daypart_live.tds": {
                "name": "MG – Daypart (Live)",
                "tags": ["certified", "merchant-growth", "self-serve", "live", "daypart"]
            },
            "mg_geo_zones_live.tds": {
                "name": "MG – Geo Zones (Live)",
                "tags": ["certified", "merchant-growth", "self-serve", "live", "geography"]
            },
            "mg_promo_roi_live.tds": {
                "name": "MG – Promo ROI (Live)",
                "tags": ["certified", "merchant-growth", "self-serve", "live", "promotions"]
            },
            "mg_merchant_perf_live.tds": {
                "name": "MG – Merchant Performance (Live)",
                "tags": ["certified", "merchant-growth", "self-serve", "live", "performance"]
            }
        }
        
        try:
            # Connect to server
            self.connect_to_server()
            
            # Ensure project exists
            project = self.ensure_project(self.project_name)
            
            # Publish each data source
            ds_dir = Path("bi/tableau/data_sources")
            published_sources = []
            
            for filename, config in data_sources.items():
                file_path = ds_dir / filename
                try:
                    published_ds = self.publish_data_source(
                        file_path, 
                        project, 
                        config["name"], 
                        config["tags"]
                    )
                    if published_ds:
                        published_sources.append(published_ds)
                except Exception as e:
                    logger.error(f"Failed to publish {filename}: {e}")
                    continue
                    
            logger.info(f"Successfully published {len(published_sources)} data sources")
            return published_sources
            
        except Exception as e:
            logger.error(f"Failed to publish data sources: {e}")
            raise
        finally:
            if self.server and self.auth:
                self.server.auth.sign_out()

def main():
    """Main execution function"""
    try:
        publisher = TableauPublisher()
        published_sources = publisher.publish_all_data_sources()
        
        print("\n" + "="*60)
        print("TABLEAU DATA SOURCE PUBLISHING COMPLETE")
        print("="*60)
        print(f"Successfully published {len(published_sources)} data sources:")
        for ds in published_sources:
            print(f"  ✓ {ds.name} (ID: {ds.id})")
        print("\nData sources are now available for self-serve analytics!")
        print("Users can connect to these certified sources in Tableau.")
        
    except Exception as e:
        logger.error(f"Publishing failed: {e}")
        sys.exit(1)

if __name__ == "__main__":
    main()
