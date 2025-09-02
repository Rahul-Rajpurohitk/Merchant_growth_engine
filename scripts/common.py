import os, io, gzip, json, math, random, uuid
from datetime import datetime
from typing import Iterable, Dict, Any, List
import numpy as np
import pandas as pd
import yaml
from faker import Faker
import boto3
from dateutil import tz

fake = Faker()
Faker.seed(123)

def load_config(path="config.yaml") -> dict:
    with open(path, "r") as f:
        return yaml.safe_load(f)

def parquet_bytes(df: pd.DataFrame) -> bytes:
    import pyarrow as pa
    import pyarrow.parquet as pq
    table = pa.Table.from_pandas(df, preserve_index=False)
    out = io.BytesIO()
    pq.write_table(table, out, compression="snappy")
    return out.getvalue()

def jsonl_gzip_bytes(records: Iterable[Dict[str, Any]]) -> bytes:
    buf = io.BytesIO()
    with gzip.GzipFile(fileobj=buf, mode="wb") as gz:
        for r in records:
            gz.write((json.dumps(r, default=str) + "\n").encode("utf-8"))
    return buf.getvalue()

def s3_client(region: str):
    return boto3.client("s3", region_name=region)

def s3_put_bytes(s3, bucket: str, key: str, data: bytes, content_type="application/octet-stream"):
    s3.put_object(Bucket=bucket, Key=key, Body=data, ContentType=content_type)

def partition_key(table: str, dt: datetime, hour: int, file_stub: str, ext: str) -> str:
    return f"{table}/dt={dt.strftime('%Y-%m-%d')}/hour={hour:02d}/{file_stub}.{ext}"

def mid() -> str:  return f"m_{uuid.uuid4().hex[:10]}"
def iid() -> str:  return f"i_{uuid.uuid4().hex[:12]}"
def oid() -> str:  return f"o_{uuid.uuid4().hex[:14]}"
def rid() -> str:  return f"r_{uuid.uuid4().hex[:14]}"
def zid() -> str:  return f"z_{uuid.uuid4().hex[:10]}"

def hod_profile(hod: int) -> float:
    base = 0.4
    lunch = math.exp(-((hod-12.5)**2)/(2*1.2**2))
    dinner = math.exp(-((hod-19.0)**2)/(2*1.5**2))
    late = 0.3*math.exp(-((hod-23.5)**2)/(2*1.0**2))
    return base + 1.5*lunch + 1.8*dinner + late

def coerce_dtypes(table: str, df: pd.DataFrame) -> pd.DataFrame:
    ts_cols = [c for c in df.columns if c.endswith("_ts") or c in ("order_ts","event_ts","start_ts","end_ts","refund_ts","created_ts","updated_ts")]
    for c in ts_cols:
        if c in df.columns:
            df[c] = pd.to_datetime(df[c], errors="coerce")
    bool_cols = []
    if table == "orders": bool_cols = ["canceled"]
    elif table == "driver_events": bool_cols = ["delivered_after_sla"]
    elif table == "ratings": bool_cols = ["is_positive"]
    elif table == "menu_assets": bool_cols = ["has_photo","photo_compliant"]
    for c in bool_cols:
        if c in df.columns:
            df[c] = df[c].astype("bool")
    return df
