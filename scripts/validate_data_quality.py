#!/usr/bin/env python3
"""
Data Quality Validation for GrubHub Merchant Growth Platform
Validates generated data for business logic, schema alignment, and decision-making quality
"""

import pandas as pd
import numpy as np
import json
import os
from datetime import datetime, timedelta
from pathlib import Path

class DataQualityValidator:
    def __init__(self, data_dir="synthetic_data"):
        self.data_dir = data_dir
        self.validation_results = {}
        
    def validate_reference_data(self):
        """Validate reference data quality and business logic"""
        print("🔍 VALIDATING REFERENCE DATA QUALITY")
        print("=" * 50)
        
        # Load reference data
        reference_files = [
            "merchants.parquet", "menu_items.parquet", "menu_assets.parquet",
            "users.parquet", "business_hours.parquet", "delivery_zones.parquet"
        ]
        
        for file in reference_files:
            file_path = os.path.join(self.data_dir, file)
            if os.path.exists(file_path):
                df = pd.read_parquet(file_path)
                table_name = file.replace(".parquet", "")
                print(f"\n📋 Validating {table_name} ({len(df)} records)")
                
                if table_name == "merchants":
                    self.validate_merchants(df)
                elif table_name == "menu_items":
                    self.validate_menu_items(df)
                elif table_name == "menu_assets":
                    self.validate_menu_assets(df)
                elif table_name == "users":
                    self.validate_users(df)
                elif table_name == "business_hours":
                    self.validate_business_hours(df)
                elif table_name == "delivery_zones":
                    self.validate_delivery_zones(df)
            else:
                print(f"⚠️  {file} not found")
    
    def validate_merchants(self, df):
        """Validate merchant data quality"""
        issues = []
        
        # Check required columns
        required_cols = ["merchant_id", "merchant_name", "cuisine_type", "city", "state", "rating"]
        for col in required_cols:
            if col not in df.columns:
                issues.append(f"Missing required column: {col}")
        
        # Validate rating range
        if "rating" in df.columns:
            invalid_ratings = df[(df["rating"] < 3.0) | (df["rating"] > 5.0)]
            if len(invalid_ratings) > 0:
                issues.append(f"Invalid ratings found: {len(invalid_ratings)} records")
        
        # Validate cuisine types
        valid_cuisines = ["pizza", "asian", "mexican", "indian", "burgers", "italian", 
                         "mediterranean", "thai", "japanese", "american"]
        if "cuisine_type" in df.columns:
            invalid_cuisines = df[~df["cuisine_type"].isin(valid_cuisines)]
            if len(invalid_cuisines) > 0:
                issues.append(f"Invalid cuisine types: {invalid_cuisines['cuisine_type'].unique()}")
        
        # Check for duplicates
        if df["merchant_id"].duplicated().any():
            issues.append("Duplicate merchant IDs found")
        
        # Validate business logic
        if "delivery_radius_miles" in df.columns:
            invalid_radius = df[(df["delivery_radius_miles"] < 1.0) | (df["delivery_radius_miles"] > 15.0)]
            if len(invalid_radius) > 0:
                issues.append(f"Invalid delivery radius: {len(invalid_radius)} records")
        
        self.report_validation("merchants", issues, df)
    
    def validate_menu_items(self, df):
        """Validate menu items data quality"""
        issues = []
        
        # Check required columns
        required_cols = ["item_id", "merchant_id", "item_name", "category", "price"]
        for col in required_cols:
            if col not in df.columns:
                issues.append(f"Missing required column: {col}")
        
        # Validate price range
        if "price" in df.columns:
            invalid_prices = df[(df["price"] <= 0) | (df["price"] > 100)]
            if len(invalid_prices) > 0:
                issues.append(f"Invalid prices found: {len(invalid_prices)} records")
        
        # Validate categories
        valid_categories = ["Pizza", "Main", "Sides", "Appetizers", "Desserts", "Salads", "Soups", 
                           "Tacos", "Burritos", "Burgers", "Pasta", "Seafood", "Chicken", "Beef"]
        if "category" in df.columns:
            invalid_categories = df[~df["category"].isin(valid_categories)]
            if len(invalid_categories) > 0:
                issues.append(f"Invalid categories: {invalid_categories['category'].unique()}")
        
        # Check for duplicates
        if df["item_id"].duplicated().any():
            issues.append("Duplicate item IDs found")
        
        # Validate business logic
        if "prep_time_minutes" in df.columns:
            invalid_prep = df[(df["prep_time_minutes"] < 5) | (df["prep_time_minutes"] > 60)]
            if len(invalid_prep) > 0:
                issues.append(f"Invalid prep times: {len(invalid_prep)} records")
        
        self.report_validation("menu_items", issues, df)
    
    def validate_menu_assets(self, df):
        """Validate menu assets data quality"""
        issues = []
        
        # Check required columns
        required_cols = ["asset_id", "item_id", "merchant_id", "asset_type"]
        for col in required_cols:
            if col not in df.columns:
                issues.append(f"Missing required column: {col}")
        
        # Validate asset types
        if "asset_type" in df.columns:
            invalid_types = df[df["asset_type"] != "photo"]
            if len(invalid_types) > 0:
                issues.append(f"Invalid asset types: {invalid_types['asset_type'].unique()}")
        
        # Check for duplicates
        if df["asset_id"].duplicated().any():
            issues.append("Duplicate asset IDs found")
        
        # Validate photo quality
        if "photo_quality" in df.columns:
            valid_qualities = ["high", "medium", "low"]
            invalid_qualities = df[~df["photo_quality"].isin(valid_qualities)]
            if len(invalid_qualities) > 0:
                issues.append(f"Invalid photo qualities: {invalid_qualities['photo_quality'].unique()}")
        
        self.report_validation("menu_assets", issues, df)
    
    def validate_users(self, df):
        """Validate user data quality"""
        issues = []
        
        # Check required columns
        required_cols = ["user_id", "email", "first_name", "last_name", "city", "state"]
        for col in required_cols:
            if col not in df.columns:
                issues.append(f"Missing required column: {col}")
        
        # Validate email format
        if "email" in df.columns:
            invalid_emails = df[~df["email"].str.contains("@", na=False)]
            if len(invalid_emails) > 0:
                issues.append(f"Invalid email formats: {len(invalid_emails)} records")
        
        # Check for duplicates
        if df["user_id"].duplicated().any():
            issues.append("Duplicate user IDs found")
        
        # Validate user segments
        if "user_segment" in df.columns:
            valid_segments = ["frequent", "regular", "occasional", "new"]
            invalid_segments = df[~df["user_segment"].isin(valid_segments)]
            if len(invalid_segments) > 0:
                issues.append(f"Invalid user segments: {invalid_segments['user_segment'].unique()}")
        
        self.report_validation("users", issues, df)
    
    def validate_business_hours(self, df):
        """Validate business hours data quality"""
        issues = []
        
        # Check required columns
        required_cols = ["merchant_id", "day_of_week", "open_time", "close_time"]
        for col in required_cols:
            if col not in df.columns:
                issues.append(f"Missing required column: {col}")
        
        # Validate day of week
        if "day_of_week" in df.columns:
            invalid_days = df[(df["day_of_week"] < 0) | (df["day_of_week"] > 6)]
            if len(invalid_days) > 0:
                issues.append(f"Invalid day of week: {len(invalid_days)} records")
        
        # Validate time format
        if "open_time" in df.columns and "close_time" in df.columns:
            try:
                df["open_time"].apply(lambda x: datetime.strptime(x, "%H:%M:%S"))
                df["close_time"].apply(lambda x: datetime.strptime(x, "%H:%M:%S"))
            except:
                issues.append("Invalid time format in open_time or close_time")
        
        self.report_validation("business_hours", issues, df)
    
    def validate_delivery_zones(self, df):
        """Validate delivery zones data quality"""
        issues = []
        
        # Check required columns
        required_cols = ["zone_id", "merchant_id", "zone_name", "delivery_fee"]
        for col in required_cols:
            if col not in df.columns:
                issues.append(f"Missing required column: {col}")
        
        # Validate delivery fee
        if "delivery_fee" in df.columns:
            invalid_fees = df[(df["delivery_fee"] < 0) | (df["delivery_fee"] > 15)]
            if len(invalid_fees) > 0:
                issues.append(f"Invalid delivery fees: {len(invalid_fees)} records")
        
        # Validate minimum order amount
        if "min_order_amount" in df.columns:
            invalid_min = df[df["min_order_amount"] < 0]
            if len(invalid_min) > 0:
                issues.append(f"Invalid minimum order amounts: {len(invalid_min)} records")
        
        # Check for duplicates
        if df["zone_id"].duplicated().any():
            issues.append("Duplicate zone IDs found")
        
        self.report_validation("delivery_zones", issues, df)
    
    def validate_event_data(self):
        """Validate event data quality and business logic"""
        print("\n🔍 VALIDATING EVENT DATA QUALITY")
        print("=" * 50)
        
        events_dir = os.path.join(self.data_dir, "events")
        if not os.path.exists(events_dir):
            print("⚠️  Events directory not found")
            return
        
        event_files = ["orders.parquet", "order_items.parquet", "driver_events.parquet", 
                      "ratings.parquet", "refunds.parquet", "promotions.parquet", 
                      "pricing_events.parquet", "merchant_action_log.parquet"]
        
        total_events = {}
        
        for file in event_files:
            total_events[file.replace(".parquet", "")] = 0
        
        # Process each day's events
        for day_dir in sorted(os.listdir(events_dir)):
            day_path = os.path.join(events_dir, day_dir)
            if os.path.isdir(day_path):
                print(f"\n📅 Validating {day_dir}")
                
                for file in event_files:
                    file_path = os.path.join(day_path, file)
                    if os.path.exists(file_path):
                        df = pd.read_parquet(file_path)
                        table_name = file.replace(".parquet", "")
                        total_events[table_name] += len(df)
                        
                        print(f"  📊 {table_name}: {len(df)} records")
                        
                        # Validate specific event types
                        if table_name == "orders":
                            self.validate_orders(df)
                        elif table_name == "ratings":
                            self.validate_ratings(df)
                        elif table_name == "refunds":
                            self.validate_refunds(df)
        
        # Report totals
        print(f"\n📊 EVENT DATA SUMMARY")
        print("=" * 30)
        for table, count in total_events.items():
            print(f"  {table}: {count:,} total records")
    
    def validate_orders(self, df):
        """Validate order data quality"""
        issues = []
        
        # Check required columns
        required_cols = ["order_id", "merchant_id", "user_id", "order_ts", "total"]
        for col in required_cols:
            if col not in df.columns:
                issues.append(f"Missing required column: {col}")
        
        # Validate order values
        if "total" in df.columns:
            invalid_totals = df[df["total"] <= 0]
            if len(invalid_totals) > 0:
                issues.append(f"Invalid order totals: {len(invalid_totals)} records")
        
        # Validate discount logic
        if "discount" in df.columns and "subtotal" in df.columns:
            invalid_discounts = df[df["discount"] > df["subtotal"]]
            if len(invalid_discounts) > 0:
                issues.append(f"Discounts greater than subtotal: {len(invalid_discounts)} records")
        
        # Check for duplicates
        if df["order_id"].duplicated().any():
            issues.append("Duplicate order IDs found")
        
        if len(issues) > 0:
            print(f"    ⚠️  Issues found: {len(issues)}")
    
    def validate_ratings(self, df):
        """Validate rating data quality"""
        issues = []
        
        # Check required columns
        required_cols = ["rating_id", "order_id", "rating_score", "is_positive"]
        for col in required_cols:
            if col not in df.columns:
                issues.append(f"Missing required column: {col}")
        
        # Validate rating scores
        if "rating_score" in df.columns:
            invalid_scores = df[(df["rating_score"] < 1) | (df["rating_score"] > 5)]
            if len(invalid_scores) > 0:
                issues.append(f"Invalid rating scores: {len(invalid_scores)} records")
        
        # Validate rating logic
        if "rating_score" in df.columns and "is_positive" in df.columns:
            logic_errors = df[
                ((df["rating_score"] >= 4) & (df["is_positive"] == False)) |
                ((df["rating_score"] < 4) & (df["is_positive"] == True))
            ]
            if len(logic_errors) > 0:
                issues.append(f"Rating logic errors: {len(logic_errors)} records")
        
        if len(issues) > 0:
            print(f"    ⚠️  Issues found: {len(issues)}")
    
    def validate_refunds(self, df):
        """Validate refund data quality"""
        issues = []
        
        # Check required columns
        required_cols = ["refund_id", "order_id", "refund_amount", "reason"]
        for col in required_cols:
            if col not in df.columns:
                issues.append(f"Missing required column: {col}")
        
        # Validate refund amounts
        if "refund_amount" in df.columns:
            invalid_amounts = df[df["refund_amount"] <= 0]
            if len(invalid_amounts) > 0:
                issues.append(f"Invalid refund amounts: {len(invalid_amounts)} records")
        
        # Validate refund reasons
        valid_reasons = ["late_delivery", "wrong_order", "cold_food", "damaged_items", "customer_request"]
        if "reason" in df.columns:
            invalid_reasons = df[~df["reason"].isin(valid_reasons)]
            if len(invalid_reasons) > 0:
                issues.append(f"Invalid refund reasons: {invalid_reasons['reason'].unique()}")
        
        if len(issues) > 0:
            print(f"    ⚠️  Issues found: {len(issues)}")
    
    def validate_business_insights(self):
        """Validate business insights and patterns"""
        print("\n🔍 VALIDATING BUSINESS INSIGHTS")
        print("=" * 50)
        
        # Load merchants data
        merchants_file = os.path.join(self.data_dir, "merchants.parquet")
        if os.path.exists(merchants_file):
            merchants_df = pd.read_parquet(merchants_file)
            
            print(f"\n📊 MERCHANT INSIGHTS")
            print(f"  Total Merchants: {len(merchants_df)}")
            print(f"  Average Rating: {merchants_df['rating'].mean():.2f}")
            print(f"  Rating Distribution:")
            for rating in [3, 4, 5]:
                count = len(merchants_df[merchants_df['rating'] >= rating])
                pct = (count / len(merchants_df)) * 100
                print(f"    {rating}+ stars: {count} ({pct:.1f}%)")
            
            print(f"\n  Cuisine Distribution:")
            cuisine_counts = merchants_df['cuisine_type'].value_counts()
            for cuisine, count in cuisine_counts.items():
                pct = (count / len(merchants_df)) * 100
                print(f"    {cuisine}: {count} ({pct:.1f}%)")
        
        # Load menu items data
        menu_file = os.path.join(self.data_dir, "menu_items.parquet")
        if os.path.exists(menu_file):
            menu_df = pd.read_parquet(menu_file)
            
            print(f"\n📊 MENU INSIGHTS")
            print(f"  Total Menu Items: {len(menu_df)}")
            print(f"  Average Price: ${menu_df['price'].mean():.2f}")
            print(f"  Price Range: ${menu_df['price'].min():.2f} - ${menu_df['price'].max():.2f}")
            print(f"  Popular Items: {len(menu_df[menu_df['is_popular'] == True])}")
        
        # Load users data
        users_file = os.path.join(self.data_dir, "users.parquet")
        if os.path.exists(users_file):
            users_df = pd.read_parquet(users_file)
            
            print(f"\n📊 USER INSIGHTS")
            print(f"  Total Users: {len(users_df)}")
            print(f"  Active Users: {len(users_df[users_df['is_active'] == True])}")
            print(f"  User Segments:")
            segment_counts = users_df['user_segment'].value_counts()
            for segment, count in segment_counts.items():
                pct = (count / len(users_df)) * 100
                print(f"    {segment}: {count} ({pct:.1f}%)")
    
    def report_validation(self, table_name, issues, df):
        """Report validation results"""
        if len(issues) == 0:
            print(f"  ✅ All validations passed")
        else:
            print(f"  ❌ {len(issues)} issues found:")
            for issue in issues[:3]:  # Show first 3 issues
                print(f"    - {issue}")
            if len(issues) > 3:
                print(f"    ... and {len(issues) - 3} more issues")
        
        self.validation_results[table_name] = {
            "total_records": len(df),
            "issues": issues,
            "status": "PASS" if len(issues) == 0 else "FAIL"
        }
    
    def generate_quality_report(self):
        """Generate comprehensive quality report"""
        print("\n📋 DATA QUALITY REPORT")
        print("=" * 50)
        
        total_tables = len(self.validation_results)
        passed_tables = sum(1 for result in self.validation_results.values() if result["status"] == "PASS")
        failed_tables = total_tables - passed_tables
        
        print(f"📊 Overall Status: {passed_tables}/{total_tables} tables passed validation")
        
        if failed_tables > 0:
            print(f"\n❌ Tables with issues:")
            for table, result in self.validation_results.items():
                if result["status"] == "FAIL":
                    print(f"  - {table}: {len(result['issues'])} issues")
        else:
            print(f"\n🎉 All tables passed validation!")
        
        # Summary statistics
        total_records = sum(result["total_records"] for result in self.validation_results.values())
        total_issues = sum(len(result["issues"]) for result in self.validation_results.values())
        
        print(f"\n📈 SUMMARY STATISTICS")
        print(f"  Total Records: {total_records:,}")
        print(f"  Total Issues: {total_issues}")
        print(f"  Quality Score: {((total_records - total_issues) / total_records * 100):.2f}%")
        
        return {
            "total_tables": total_tables,
            "passed_tables": passed_tables,
            "failed_tables": failed_tables,
            "total_records": total_records,
            "total_issues": total_issues,
            "quality_score": ((total_records - total_issues) / total_records * 100) if total_records > 0 else 0
        }

def main():
    validator = DataQualityValidator()
    
    # Validate reference data
    validator.validate_reference_data()
    
    # Validate event data
    validator.validate_event_data()
    
    # Validate business insights
    validator.validate_business_insights()
    
    # Generate final report
    report = validator.generate_quality_report()
    
    # Save report
    with open("data_quality_report.json", "w") as f:
        json.dump(report, f, indent=2)
    
    print(f"\n💾 Quality report saved to data_quality_report.json")
    
    if report["failed_tables"] == 0:
        print(f"\n🎉 DATA QUALITY VALIDATION PASSED!")
        print(f"✅ Ready for production use")
    else:
        print(f"\n⚠️  DATA QUALITY VALIDATION FAILED!")
        print(f"❌ Please fix issues before proceeding")

if __name__ == "__main__":
    main()
