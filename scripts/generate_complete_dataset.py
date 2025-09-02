#!/usr/bin/env python3
"""
Complete Dataset Generation for GrubHub Merchant Growth Platform
Generates ALL required tables for the complete pipeline
"""

import argparse, random
from datetime import datetime, timedelta
import numpy as np
import pandas as pd
import os
import json
from pathlib import Path
from common import *
from generate_reference_data import gen_merchants, gen_menu, gen_hours, gen_zones
import uuid
import boto3

def gen_users(n_users=1000, seed=42):
    """Generate user data"""
    random.seed(seed); np.random.seed(seed)
    users = []
    for _ in range(n_users):
        users.append({
            "user_id": f"user_{uuid.uuid4().hex[:12]}",
            "email": fake.email(),
            "phone": fake.phone_number(),
            "first_name": fake.first_name(),
            "last_name": fake.last_name(),
            "address_line1": fake.street_address(),
            "address_line2": fake.secondary_address() if np.random.rand() < 0.3 else None,
            "city": fake.city(),
            "state": fake.state(),
            "zip_code": fake.zipcode(),
            "country": "USA",
            "created_at": fake.date_time_between(start_date="-365d", end_date="-1d").isoformat(),
            "updated_at": fake.date_time_between(start_date="-30d", end_date="now").isoformat(),
            "is_active": bool(np.random.rand() < 0.95),
            "preferences": json.dumps({
                "cuisine_preferences": random.sample(["pizza", "asian", "mexican", "indian", "burgers"], k=np.random.randint(1, 4)),
                "dietary_restrictions": random.sample(["vegetarian", "vegan", "gluten_free", "dairy_free"], k=np.random.randint(0, 3)),
                "delivery_preferences": random.choice(["fastest", "cheapest", "highest_rated"])
            })
        })
    return users

def simulate_day(dt: datetime, merchants, menu_items, menu_assets, users, cfg, seed=4242):
    """Simulate one day of events with ALL tables"""
    random.seed(seed + int(dt.strftime("%Y%m%d"))); np.random.seed(seed + int(dt.strftime("%Y%m%d")))
    
    # Build lookup tables
    items_by_merchant, hero_by_item, photo_compliant_by_item = {}, {}, {}
    for it in menu_items:
        items_by_merchant.setdefault(it["merchant_id"], []).append(it)
        hero_by_item[it["item_id"]] = it["is_popular"]
    for a in menu_assets:
        photo_compliant_by_item[a["item_id"]] = a["is_active"]

    # Daily promotions
    promo_merchants = set([m["merchant_id"] for m in random.sample(merchants, k=max(1, len(merchants)//8))])
    promotions_daily = [{
        "promotion_id": f"promo_{uuid.uuid4().hex[:12]}",
        "promotion_name": f"Daily Deal {fake.word().title()}",
        "promotion_type": "discount",
        "merchant_id": mid_, 
        "discount_percentage": round(np.clip(np.random.normal(0.15,0.07), 0.05, 0.40), 3),
        "discount_amount": 0,
        "minimum_order_amount": 0,
        "maximum_discount": 0,
        "start_date": dt.date().isoformat(),
        "end_date": (dt + timedelta(days=1)).date().isoformat(),
        "is_active": True,
        "applicable_merchants": f'["{mid_}"]',
        "created_at": dt.isoformat(),
        "updated_at": dt.isoformat()
    } for mid_ in promo_merchants]

    # Daily pricing events
    pricing_daily = [{
        "merchant_id": m["merchant_id"], 
        "event_ts": (dt + timedelta(hours=np.random.randint(10,21))).isoformat(),
        "pct_change": round(np.clip(np.random.normal(0.02, 0.01), -0.04, 0.06), 3),
        "reason": random.choice(["food_cost","competitor","seasonal"])
    } for m in random.sample(merchants, k=max(1, len(merchants)//10))]

    # Daily merchant actions
    actions_daily = [{
        "log_id": f"log_{uuid.uuid4().hex[:12]}",
        "merchant_id": m["merchant_id"], 
        "action_type": "photo_upload",
        "action_category": "menu_update",
        "action_description": "Uploaded menu photos",
        "action_data": '{"items_updated": ' + str(np.random.randint(3, 15)) + '}',
        "user_id": None,
        "ip_address": fake.ipv4(),
        "user_agent": fake.user_agent(),
        "action_timestamp": (dt + timedelta(hours=np.random.randint(9,19))).isoformat(),
        "created_at": dt.isoformat()
    } for m in random.sample(merchants, k=max(1, len(merchants)//12))]

    yield 0, {"promotions": promotions_daily, "pricing_events": pricing_daily, "merchant_action_log": actions_daily}

    # Hourly events
    for hour in range(24):
        recs = {k: [] for k in ["orders","order_items","driver_events","ratings","refunds"]}
        hour_ts = dt + timedelta(hours=hour)
        
        for m in merchants:
            m_id = m["merchant_id"]
            base = 1.2 if m["cuisine_type"] in ("pizza","asian","mexican") else 1.0
            cuisine_pop = 1.2 if m["cuisine_type"] in ("pizza","asian","mexican") else 1.0
            hod_mult = hod_profile(hour)
            promo_mult = 1.0 + (0.12 if m_id in promo_merchants else 0.0)
            exposure = 1.0
            lam_orders = 0.45 * base * cuisine_pop * hod_mult * promo_mult * exposure
            n_orders = poisson_with_floor(lam_orders)
            
            for _ in range(n_orders):
                order_id = oid()
                cand = items_by_merchant.get(m_id, [])
                if not cand: continue
                
                # Select random user
                user = random.choice(users)
                
                item = random.choices(cand, weights=[(2.5 if it["is_popular"] else 1.0) for it in cand], k=1)[0]
                n_items = 1 if np.random.rand()<0.7 else 2
                chosen = [item] + random.sample(cand, k=max(0, n_items-1))
                subtotal = sum([it["price"] for it in chosen])

                photo_uplift = (1.0 + 0.06) if all(photo_compliant_by_item.get(it["item_id"], False) for it in chosen if hero_by_item.get(it["item_id"], False)) else 1.0
                subtotal *= photo_uplift
                delivery_fee = round(np.random.uniform(2.0, 5.0), 2)
                tax = round(subtotal * 0.08, 2)
                total = round(subtotal + delivery_fee + tax, 2)
                cm_value = round(subtotal * np.random.uniform(0.25, 0.45) - np.random.uniform(0.2, 0.8), 2)

                quoted_prep = int(np.random.normal(14, 4))
                actual_prep = max(5, int(np.random.normal(quoted_prep + np.random.normal(0,2), 4)))
                quoted_delivery = int(np.random.normal(18, 5))
                actual_delivery = max(6, int(np.random.normal(quoted_delivery + np.random.normal(0,3), 6)))
                delivered_after_sla = (actual_prep + actual_delivery) > (quoted_prep + quoted_delivery + 5)
                canceled = bool(np.random.rand() < (0.03 + 0.04*delivered_after_sla))

                recs["orders"].append({
                    "order_id": order_id, 
                    "merchant_id": m_id,
                    "user_id": user["user_id"],
                    "order_ts": hour_ts.isoformat(),
                    "subtotal": round(subtotal,2), 
                    "discount": round(total * (random.choice(promotions_daily)["discount_percentage"] if (m_id in promo_merchants and np.random.rand()<0.55) else 0.0),2),
                    "delivery_fee": delivery_fee,
                    "tax": tax,
                    "total": total, 
                    "cm_value": cm_value,
                    "zone_id": f"zone_{uuid.uuid4().hex[:8]}",
                    "canceled": canceled
                })
                
                for seq, it in enumerate(chosen):
                    recs["order_items"].append({
                        "order_id": order_id, 
                        "item_seq": seq,
                        "item_id": it["item_id"], 
                        "qty": 1, 
                        "price": it["price"]
                    })
                
                start = hour_ts + timedelta(minutes=np.random.randint(0, 55))
                pickup_ts = start + timedelta(minutes=actual_prep)
                delivery_ts = pickup_ts + timedelta(minutes=actual_delivery)
                
                # Driver events
                recs["driver_events"].append({
                    "event_id": f"event_{uuid.uuid4().hex[:12]}",
                    "driver_id": f"driver_{uuid.uuid4().hex[:8]}",
                    "order_id": order_id, 
                    "merchant_id": m_id,
                    "event_type": "pickup", 
                    "event_timestamp": pickup_ts.isoformat(),
                    "location_lat": float(fake.latitude()),
                    "location_lng": float(fake.longitude()),
                    "delivery_time_minutes": actual_delivery,
                    "distance_miles": round(np.random.uniform(1.0, 8.0), 2),
                    "status": "completed",
                    "notes": "Pickup completed",
                    "created_at": pickup_ts.isoformat()
                })
                
                recs["driver_events"].append({
                    "event_id": f"event_{uuid.uuid4().hex[:12]}",
                    "driver_id": f"driver_{uuid.uuid4().hex[:8]}",
                    "order_id": order_id, 
                    "merchant_id": m_id,
                    "event_type": "delivery", 
                    "event_timestamp": delivery_ts.isoformat(),
                    "location_lat": float(fake.latitude()),
                    "location_lng": float(fake.longitude()),
                    "delivery_time_minutes": actual_delivery,
                    "distance_miles": round(np.random.uniform(1.0, 8.0), 2),
                    "status": "completed",
                    "notes": "Delivery completed",
                    "created_at": delivery_ts.isoformat()
                })
                
                if not canceled and np.random.rand() < 0.45:
                    bad = delivered_after_sla or (np.random.rand()<0.05)
                    rating = int(np.clip(np.random.normal(4.5 - (1.6 if bad else 0.2), 0.6), 1, 5))
                    recs["ratings"].append({
                        "rating_id": rid(), 
                        "order_id": order_id, 
                        "merchant_id": m_id,
                        "user_id": user["user_id"],
                        "rating_score": rating,
                        "rating_category": "overall",
                        "review_text": fake.text(max_nb_chars=200) if np.random.rand() < 0.3 else None,
                        "is_positive": rating >= 4, 
                        "rating_date": delivery_ts.isoformat(),
                        "created_at": delivery_ts.isoformat()
                    })
                
                if delivered_after_sla and (np.random.rand() < 0.05):
                    recs["refunds"].append({
                        "order_id": order_id, 
                        "merchant_id": m_id,
                        "refund_ts": (delivery_ts + timedelta(minutes=np.random.randint(15,180))).isoformat(),
                        "amount": round(min(total, np.random.uniform(2.0, total*0.6)),2),
                        "reason": random.choice(["late_delivery","item_missing","cold_food"])
                    })
        
        yield hour, recs

def poisson_with_floor(lam, floor=0):
    x = np.random.poisson(max(lam, 0.001))
    return max(int(x), floor)

def save_to_parquet(data, output_path):
    """Save data to Parquet file"""
    df = pd.DataFrame.from_records(data)
    df.to_parquet(output_path, index=False, compression='snappy')
    return len(df)

def stream_to_s3(data, table_name, dt, hour, cfg, s3_client):
    """Stream data directly to S3"""
    if not data:
        return 0
    
    df = pd.DataFrame.from_records(data)
    # Use common.parquet_bytes to get in-memory parquet binary
    data_bytes = parquet_bytes(df)
    
    # Create S3 key
    key = f"{cfg['aws']['s3_prefix']}/{table_name}/dt={dt.strftime('%Y-%m-%d')}/hour={hour:02d}/{table_name}_{dt.strftime('%Y%m%d')}_{hour:02d}.parquet"
    
    # Upload to S3
    s3_client.put_object(
        Bucket=cfg['aws']['s3_bucket'],
        Key=key,
        Body=data_bytes,
        ContentType='application/octet-stream'
    )
    
    print(f"  📤 Streamed {len(data)} {table_name} records to S3: {key}")
    return len(data)

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--start", required=True, help="YYYY-MM-DD")
    parser.add_argument("--days", type=int, default=30)
    parser.add_argument("--merchants", type=int, default=100)
    parser.add_argument("--users", type=int, default=1000)
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--output-dir", default="complete_dataset")
    parser.add_argument("--stream-to-s3", action="store_true", help="Stream events directly to S3")
    args = parser.parse_args()

    print("🎯 GENERATING COMPLETE DATASET FOR GRUBHUB MERCHANT GROWTH")
    print("=" * 60)
    print(f"📊 Configuration: {args.merchants} merchants, {args.days} days, {args.users} users")
    print(f"🚀 S3 Streaming: {'Enabled' if args.stream_to_s3 else 'Disabled'}")

    # Load configuration
    cfg = load_config("synthetic/config.yaml")
    
    # Initialize S3 client if streaming
    s3_client = None
    if args.stream_to_s3:
        s3_client = boto3.client('s3', region_name=cfg['aws']['region'])
        print(f"✅ S3 client initialized for bucket: {cfg['aws']['s3_bucket']}")
    
    # Create output directory
    output_dir = Path(args.output_dir)
    output_dir.mkdir(exist_ok=True)
    
    # Generate reference data (7 days worth)
    print(f"\n📋 GENERATING REFERENCE DATA (7 days)")
    print("-" * 40)
    merchants = gen_merchants(args.merchants, cfg["data"]["cuisines"], cfg["data"]["price_tiers"], cfg["data"]["markets"], seed=args.seed)
    menu_items, menu_assets = gen_menu(merchants, cfg["data"]["max_menu_items_per_merchant"], cfg["data"]["hero_items_top_k"], seed=args.seed)
    business_hours = gen_hours(merchants)
    delivery_zones = gen_zones(merchants)
    users = gen_users(args.users, seed=args.seed)
    
    # Save reference data
    print(f"\n💾 SAVING REFERENCE DATA")
    print("-" * 40)
    ref_dir = output_dir / "reference"
    ref_dir.mkdir(exist_ok=True)
    
    save_to_parquet(merchants, ref_dir / "merchants.parquet")
    save_to_parquet(menu_items, ref_dir / "menu_items.parquet")
    save_to_parquet(menu_assets, ref_dir / "menu_assets.parquet")
    save_to_parquet(business_hours, ref_dir / "business_hours.parquet")
    save_to_parquet(delivery_zones, ref_dir / "delivery_zones.parquet")
    save_to_parquet(users, ref_dir / "users.parquet")
    
    print(f"✅ Reference data saved to {ref_dir}")

    # Generate daily events (30 days total)
    print(f"\n📈 GENERATING DAILY EVENTS ({args.days} days)")
    print("-" * 40)
    
    start_dt = datetime.fromisoformat(args.start)
    total_orders = 0
    total_ratings = 0
    total_refunds = 0
    total_promotions = 0
    total_pricing_events = 0
    total_merchant_actions = 0
    
    for d in range(args.days):
        dt = start_dt + timedelta(days=d)
        print(f"🔄 Simulating {dt.date()} ...")
        
        # Create date directory (for local backup if not streaming)
        if not args.stream_to_s3:
            date_dir = output_dir / "daily" / dt.strftime("%Y-%m-%d")
            date_dir.mkdir(parents=True, exist_ok=True)
        
        daily_stats = {
            "orders": 0,
            "order_items": 0,
            "driver_events": 0,
            "ratings": 0,
            "refunds": 0,
            "promotions": 0,
            "pricing_events": 0,
            "merchant_action_log": 0
        }
        
        for hour, recs in simulate_day(dt, merchants, menu_items, menu_assets, users, cfg, seed=args.seed):
            # Save hourly data
            for table, records in recs.items():
                if records:
                    if args.stream_to_s3:
                        # Stream directly to S3
                        stream_to_s3(records, table, dt, hour, cfg, s3_client)
                    else:
                        # Save locally
                        hourly_file = date_dir / f"{table}_hour_{hour:02d}.parquet"
                        save_to_parquet(records, hourly_file)
                    
                    daily_stats[table] += len(records)
                    total_orders += len(records) if table == "orders" else 0
                    total_ratings += len(records) if table == "ratings" else 0
                    total_refunds += len(records) if table == "refunds" else 0
                    total_promotions += len(records) if table == "promotions" else 0
                    total_pricing_events += len(records) if table == "pricing_events" else 0
                    total_merchant_actions += len(records) if table == "merchant_action_log" else 0
        
        print(f"   📊 {dt.date()}: {daily_stats['orders']} orders, {daily_stats['ratings']} ratings, {daily_stats['refunds']} refunds")

    print(f"\n🎉 COMPLETE DATASET GENERATION COMPLETED!")
    print("=" * 60)
    print(f"📁 Data saved to: {output_dir}")
    print(f"📊 SUMMARY:")
    print(f"   - Reference Data: {len(merchants)} merchants, {len(menu_items)} items, {len(users)} users")
    print(f"   - Daily Events: {args.days} days")
    print(f"   - Total Orders: {total_orders}")
    print(f"   - Total Ratings: {total_ratings}")
    print(f"   - Total Refunds: {total_refunds}")
    print(f"   - Total Promotions: {total_promotions}")
    print(f"   - Total Pricing Events: {total_pricing_events}")
    print(f"   - Total Merchant Actions: {total_merchant_actions}")
    
    # Create metadata file
    metadata = {
        "generated_at": datetime.now().isoformat(),
        "start_date": args.start,
        "days": args.days,
        "merchants": len(merchants),
        "menu_items": len(menu_items),
        "menu_assets": len(menu_assets),
        "business_hours": len(business_hours),
        "delivery_zones": len(delivery_zones),
        "users": len(users),
        "total_orders": total_orders,
        "total_ratings": total_ratings,
        "total_refunds": total_refunds,
        "total_promotions": total_promotions,
        "total_pricing_events": total_pricing_events,
        "total_merchant_actions": total_merchant_actions,
        "seed": args.seed,
        "streamed_to_s3": args.stream_to_s3
    }
    
    with open(output_dir / "metadata.json", "w") as f:
        json.dump(metadata, f, indent=2)
    
    print(f"\n📄 Metadata saved to: {output_dir}/metadata.json")
    print(f"\n🚀 Next Steps:")
    if args.stream_to_s3:
        print(f"   1. Data already streamed to S3 bucket: {cfg['aws']['s3_bucket']}")
        print(f"   2. Monitor Snowflake ingestion")
        print(f"   3. Test analytics views")
    else:
        print(f"   1. Review generated data in {output_dir}")
        print(f"   2. Upload to S3 when ready")
        print(f"   3. Monitor Snowflake ingestion")
        print(f"   4. Test analytics views")
