#!/usr/bin/env python3
"""
Automated Tableau Data Source Refresh
Keeps all merchant growth data sources fresh and up-to-date
"""

import os
import sys
import time
import schedule
import logging
from pathlib import Path
from datetime import datetime
import tableauserverclient as TSC
from dotenv import load_dotenv

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler('tableau_refresh.log'),
        logging.StreamHandler(sys.stdout)
    ]
)
logger = logging.getLogger(__name__)

class AutomatedTableauRefresher:
    """Automated refresher for all Tableau data sources"""
    
    def __init__(self):
        """Initialize the automated refresher"""
        self.load_config()
        self.server = None
        self.auth = None
        
    def load_config(self):
        """Load configuration"""
        load_dotenv("bi/tableau/config/tableau.env")
        
        self.server_url = os.getenv("TABLEAU_SERVER_URL")
        self.site_id = os.getenv("TABLEAU_SITE_ID")
        self.pat_name = os.getenv("TABLEAU_PAT_NAME")
        self.pat_secret = os.getenv("TABLEAU_PAT_SECRET")
        self.project_name = os.getenv("TABLEAU_PROJECT", "Merchant Growth")
        
    def connect_to_server(self):
        """Connect to Tableau Server"""
        try:
            self.auth = TSC.PersonalAccessTokenAuth(
                self.pat_name, 
                self.pat_secret, 
                self.site_id
            )
            self.server = TSC.Server(self.server_url, use_server_version=True)
            self.server.auth.sign_in(self.auth)
            logger.info("Connected to Tableau Server")
        except Exception as e:
            logger.error(f"Failed to connect: {e}")
            raise
    
    def refresh_all_data_sources(self):
        """Refresh all data sources"""
        logger.info("Starting automated refresh of all data sources")
        
        try:
            # Get all data sources in the project
            project = self.get_project()
            all_datasources = self.server.datasources.get()
            
            # Filter for merchant growth data sources
            mg_datasources = [ds for ds in all_datasources if ds.project_id == project.id]
            
            for datasource in mg_datasources:
                try:
                    self.refresh_data_source(datasource)
                    logger.info(f"Refreshed: {datasource.name}")
                except Exception as e:
                    logger.error(f"Failed to refresh {datasource.name}: {e}")
                    
        except Exception as e:
            logger.error(f"Refresh failed: {e}")
    
    def refresh_data_source(self, datasource):
        """Refresh individual data source"""
        # Implementation for refreshing individual data source
        pass
    
    def get_project(self):
        """Get the merchant growth project"""
        # Implementation to get project
        pass
    
    def schedule_refresh(self, interval_minutes=15):
        """Schedule automatic refresh"""
        schedule.every(interval_minutes).minutes.do(self.refresh_all_data_sources)
        logger.info(f"Scheduled refresh every {interval_minutes} minutes")
        
        while True:
            schedule.run_pending()
            time.sleep(60)

def main():
    """Main execution"""
    try:
        refresher = AutomatedTableauRefresher()
        refresher.connect_to_server()
        refresher.schedule_refresh(15)  # Refresh every 15 minutes
    except Exception as e:
        logger.error(f"Automation failed: {e}")
        sys.exit(1)

if __name__ == "__main__":
    main()
