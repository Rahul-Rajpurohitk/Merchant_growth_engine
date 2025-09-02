#!/usr/bin/env python3
"""
Tableau Connection Tester for GrubHub Merchant Growth Platform
Validates Tableau Server connectivity and Snowflake connection before publishing
"""

import os
import sys
from pathlib import Path
from dotenv import load_dotenv
import tableauserverclient as TSC
import logging
import snowflake.connector
from typing import Dict, List, Optional

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler('tableau_connection_test.log'),
        logging.StreamHandler(sys.stdout)
    ]
)
logger = logging.getLogger(__name__)

class TableauConnectionTester:
    """Tests Tableau Server and Snowflake connectivity"""
    
    def __init__(self, config_path: str = "bi/tableau/config/tableau.env"):
        """Initialize tester with configuration"""
        self.config_path = config_path
        self.load_config()
        self.server = None
        self.auth = None
        self.snowflake_conn = None
        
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
        
        # SSO configuration
        self.use_sso = os.getenv("TABLEAU_USE_SSO", "false").lower() == "true"
        
        logger.info("Configuration loaded successfully")
        
    def test_tableau_connection(self) -> bool:
        """Test connection to Tableau Server"""
        try:
            logger.info("Testing Tableau Server connection...")
            
            self.auth = TSC.PersonalAccessTokenAuth(
                self.pat_name, 
                self.pat_secret, 
                self.site_id
            )
            self.server = TSC.Server(self.server_url, use_server_version=True)
            self.server.auth.sign_in(self.auth)
            
            # Test basic operations
            projects, _ = self.server.projects.get()
            logger.info(f"Successfully connected to Tableau Server. Found {len(projects)} projects.")
            
            # Check if target project exists
            target_project = None
            for project in projects:
                if project.name == self.project_name:
                    target_project = project
                    break
                    
            if target_project:
                logger.info(f"Target project '{self.project_name}' found (ID: {target_project.id})")
            else:
                logger.info(f"Target project '{self.project_name}' will be created during publishing")
                
            return True
            
        except Exception as e:
            logger.error(f"Failed to connect to Tableau Server: {e}")
            return False
            
    def test_snowflake_connection(self) -> bool:
        """Test connection to Snowflake"""
        try:
            logger.info("Testing Snowflake connection...")
            
            # Connect to Snowflake
            self.snowflake_conn = snowflake.connector.connect(
                user=self.snowflake_user,
                password=self.snowflake_password,
                account=self.snowflake_server.replace('.snowflakecomputing.com', ''),
                warehouse=self.snowflake_warehouse,
                database=self.snowflake_database,
                schema=self.snowflake_schema,
                role=self.snowflake_role
            )
            
            # Test basic query
            cursor = self.snowflake_conn.cursor()
            cursor.execute("SELECT CURRENT_VERSION()")
            version = cursor.fetchone()[0]
            logger.info(f"Successfully connected to Snowflake. Version: {version}")
            
            # Test analytics views
            analytics_views = [
                'V_ITEM_CVR', 'V_PREP_TIME_METRICS', 'V_DAYPART_HEATMAP',
                'V_ZONE_METRICS', 'V_PROMO_IROAS', 'V_MERCHANT_PERFORMANCE'
            ]
            
            for view in analytics_views:
                try:
                    cursor.execute(f"SELECT COUNT(*) FROM {self.snowflake_schema}.{view}")
                    count = cursor.fetchone()[0]
                    logger.info(f"✓ {view}: {count} rows")
                except Exception as e:
                    logger.error(f"✗ {view}: {e}")
                    return False
                    
            cursor.close()
            return True
            
        except Exception as e:
            logger.error(f"Failed to connect to Snowflake: {e}")
            return False
            
    def test_data_quality(self) -> bool:
        """Test data quality procedures"""
        try:
            logger.info("Testing data quality procedures...")
            
            cursor = self.snowflake_conn.cursor()
            
            # Test analytics readiness check
            cursor.execute("CALL merchant_growth.dq.sp_check_tableau_readiness()")
            result = cursor.fetchall()
            
            logger.info("Analytics readiness check results:")
            for row in result:
                logger.info(f"  {row[0]}: {row[1]} - {row[2]}")
                
            # Check if all views are ready
            ready_views = [row for row in result if row[1] == 'READY']
            if len(ready_views) == len(result):
                logger.info("✓ All analytics views are ready for Tableau")
                return True
            else:
                logger.warning("⚠ Some analytics views are not ready")
                return False
                
        except Exception as e:
            logger.error(f"Failed to test data quality: {e}")
            return False
            
    def test_security_setup(self) -> bool:
        """Test security setup (RLS commented out for demo)"""
        try:
            logger.info("Testing security setup (RLS disabled for demo)...")
            
            cursor = self.snowflake_conn.cursor()
            
            # Test basic analytics view access (RLS commented out)
            cursor.execute("SELECT COUNT(*) FROM merchant_growth.analytics.v_merchant_performance")
            total_count = cursor.fetchone()[0]
            logger.info(f"✓ Analytics view accessible: {total_count} total records")
            
            cursor.close()
            return True
            
        except Exception as e:
            logger.error(f"Failed to test security setup: {e}")
            return False
            
    def run_all_tests(self) -> Dict[str, bool]:
        """Run all connection and validation tests"""
        results = {}
        
        print("\n" + "="*60)
        print("TABLEAU CONNECTION AND VALIDATION TESTS")
        print("="*60)
        
        # Test Tableau connection
        results['tableau_connection'] = self.test_tableau_connection()
        
        # Test Snowflake connection
        results['snowflake_connection'] = self.test_snowflake_connection()
        
        # Test data quality
        if results['snowflake_connection']:
            results['data_quality'] = self.test_data_quality()
            results['security_setup'] = self.test_security_setup()
        else:
            results['data_quality'] = False
            results['security_setup'] = False
            
        # Print summary
        print("\n" + "="*60)
        print("TEST RESULTS SUMMARY")
        print("="*60)
        
        for test_name, result in results.items():
            status = "✓ PASS" if result else "✗ FAIL"
            print(f"{test_name.replace('_', ' ').title()}: {status}")
            
        # Overall result
        all_passed = all(results.values())
        overall_status = "✓ ALL TESTS PASSED" if all_passed else "✗ SOME TESTS FAILED"
        print(f"\nOverall Result: {overall_status}")
        
        if all_passed:
            print("\n Ready to publish data sources!")
        else:
            print("\n  Please fix failed tests before publishing data sources.")
            
        return results
        
    def cleanup(self):
        """Clean up connections"""
        try:
            if self.server and self.auth:
                self.server.auth.sign_out()
                logger.info("Tableau Server connection closed")
                
            if self.snowflake_conn:
                self.snowflake_conn.close()
                logger.info("Snowflake connection closed")
                
        except Exception as e:
            logger.warning(f"Error during cleanup: {e}")

def main():
    """Main execution function"""
    tester = None
    try:
        tester = TableauConnectionTester()
        results = tester.run_all_tests()
        
        # Exit with appropriate code
        if all(results.values()):
            sys.exit(0)  # Success
        else:
            sys.exit(1)  # Failure
            
    except Exception as e:
        logger.error(f"Testing failed: {e}")
        sys.exit(1)
    finally:
        if tester:
            tester.cleanup()

if __name__ == "__main__":
    main()
