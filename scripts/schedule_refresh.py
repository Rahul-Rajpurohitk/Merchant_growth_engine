#!/usr/bin/env python3
"""
Tableau Extract Refresh Scheduler for GrubHub Merchant Growth Platform
Schedules automated refresh of extract-based data sources
"""

import os
import sys
from pathlib import Path
from dotenv import load_dotenv
import tableauserverclient as TSC
import logging
from typing import List, Optional
from datetime import datetime, time

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler('tableau_refresh_scheduler.log'),
        logging.StreamHandler(sys.stdout)
    ]
)
logger = logging.getLogger(__name__)

class TableauRefreshScheduler:
    """Handles scheduling of Tableau extract refreshes"""
    
    def __init__(self, config_path: str = "bi/tableau/config/tableau.env"):
        """Initialize scheduler with configuration"""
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
        
        # Validate required configuration
        required_vars = [
            "TABLEAU_SERVER_URL", "TABLEAU_SITE_ID", "TABLEAU_PAT_NAME", 
            "TABLEAU_PAT_SECRET"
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
            
    def find_or_create_schedule(self, name: str, schedule_type: str = "Extract", 
                               execution_order: str = "Parallel", 
                               frequency: str = "Daily", 
                               start_time: time = time(6, 30)) -> TSC.ScheduleItem:
        """Find existing schedule or create new one"""
        try:
            schedules, _ = self.server.schedules.get()
            
            # Look for existing schedule
            for schedule in schedules:
                if schedule.name == name:
                    logger.info(f"Found existing schedule: {name}")
                    return schedule
                    
            # Create new schedule
            new_schedule = TSC.ScheduleItem(
                name=name,
                schedule_type=schedule_type,
                execution_order=execution_order,
                frequency=frequency,
                start_time=start_time
            )
            
            created_schedule = self.server.schedules.create(new_schedule)
            logger.info(f"Created new schedule: {name}")
            return created_schedule
            
        except Exception as e:
            logger.error(f"Failed to find or create schedule {name}: {e}")
            raise
            
    def find_data_sources(self, names: List[str]) -> List[TSC.DatasourceItem]:
        """Find data sources by name"""
        try:
            all_datasources, _ = self.server.datasources.get()
            found_datasources = []
            
            for name in names:
                datasource = next((ds for ds in all_datasources if ds.name == name), None)
                if datasource:
                    found_datasources.append(datasource)
                    logger.info(f"Found data source: {name}")
                else:
                    logger.warning(f"Data source not found: {name}")
                    
            return found_datasources
            
        except Exception as e:
            logger.error(f"Failed to find data sources: {e}")
            raise
            
    def schedule_extract_refresh(self, datasource_names: List[str], 
                               schedule_name: str = "Daily 6:30 AM",
                               schedule_type: str = "Extract",
                               execution_order: str = "Parallel",
                               frequency: str = "Daily",
                               start_time: time = time(6, 30)):
        """Schedule extract refresh for specified data sources"""
        try:
            # Find or create schedule
            schedule = self.find_or_create_schedule(
                schedule_name, 
                schedule_type, 
                execution_order, 
                frequency, 
                start_time
            )
            
            # Find data sources
            datasources = self.find_data_sources(datasource_names)
            
            if not datasources:
                logger.warning("No data sources found to schedule")
                return
                
            # Add data sources to schedule
            scheduled_count = 0
            for datasource in datasources:
                try:
                    self.server.schedules.add_to_schedule(schedule.id, datasource)
                    logger.info(f"Scheduled refresh for: {datasource.name}")
                    scheduled_count += 1
                except Exception as e:
                    logger.error(f"Failed to schedule {datasource.name}: {e}")
                    continue
                    
            logger.info(f"Successfully scheduled {scheduled_count} data sources for refresh")
            return scheduled_count
            
        except Exception as e:
            logger.error(f"Failed to schedule extract refresh: {e}")
            raise
            
    def list_scheduled_refreshes(self):
        """List all scheduled refreshes"""
        try:
            schedules, _ = self.server.schedules.get()
            
            print("\n" + "="*60)
            print("SCHEDULED REFRESHES")
            print("="*60)
            
            for schedule in schedules:
                print(f"\nSchedule: {schedule.name}")
                print(f"  Type: {schedule.schedule_type}")
                print(f"  Frequency: {schedule.frequency}")
                print(f"  Start Time: {schedule.start_time}")
                print(f"  Execution Order: {schedule.execution_order}")
                
                # Get tasks for this schedule
                try:
                    tasks, _ = self.server.tasks.get()
                    schedule_tasks = [task for task in tasks if task.schedule_id == schedule.id]
                    
                    if schedule_tasks:
                        print(f"  Scheduled Items:")
                        for task in schedule_tasks:
                            print(f"    - {task.target.name} ({task.target.type})")
                    else:
                        print(f"  No items scheduled")
                        
                except Exception as e:
                    logger.warning(f"Could not retrieve tasks for schedule {schedule.name}: {e}")
                    
        except Exception as e:
            logger.error(f"Failed to list scheduled refreshes: {e}")
            raise
            
    def remove_from_schedule(self, datasource_names: List[str], schedule_name: str = "Daily 6:30 AM"):
        """Remove data sources from schedule"""
        try:
            # Find schedule
            schedules, _ = self.server.schedules.get()
            schedule = next((s for s in schedules if s.name == schedule_name), None)
            
            if not schedule:
                logger.warning(f"Schedule not found: {schedule_name}")
                return
                
            # Find data sources
            datasources = self.find_data_sources(datasource_names)
            
            if not datasources:
                logger.warning("No data sources found to remove from schedule")
                return
                
            # Remove data sources from schedule
            removed_count = 0
            for datasource in datasources:
                try:
                    self.server.schedules.delete_from_schedule(schedule.id, datasource)
                    logger.info(f"Removed from schedule: {datasource.name}")
                    removed_count += 1
                except Exception as e:
                    logger.error(f"Failed to remove {datasource.name} from schedule: {e}")
                    continue
                    
            logger.info(f"Successfully removed {removed_count} data sources from schedule")
            return removed_count
            
        except Exception as e:
            logger.error(f"Failed to remove from schedule: {e}")
            raise

def main():
    """Main execution function"""
    try:
        scheduler = TableauRefreshScheduler()
        scheduler.connect_to_server()
        
        # Data sources that should be scheduled for refresh (if converted to extracts)
        target_datasources = [
            "MG – Item KPIs (Live)",
            "MG – Ops KPIs (Live)", 
            "MG – Daypart (Live)",
            "MG – Geo Zones (Live)",
            "MG – Promo ROI (Live)",
            "MG – Merchant Performance (Live)"
        ]
        
        # Schedule refresh for all data sources
        scheduled_count = scheduler.schedule_extract_refresh(
            target_datasources,
            schedule_name="Daily 6:30 AM",
            schedule_type="Extract",
            execution_order="Parallel",
            frequency="Daily",
            start_time=time(6, 30)
        )
        
        # List all scheduled refreshes
        scheduler.list_scheduled_refreshes()
        
        print(f"\nSuccessfully scheduled {scheduled_count} data sources for daily refresh at 6:30 AM")
        print("Note: These schedules will only be active if data sources are converted to extracts")
        
    except Exception as e:
        logger.error(f"Scheduling failed: {e}")
        sys.exit(1)
    finally:
        if scheduler.server and scheduler.auth:
            scheduler.server.auth.sign_out()

if __name__ == "__main__":
    main()
