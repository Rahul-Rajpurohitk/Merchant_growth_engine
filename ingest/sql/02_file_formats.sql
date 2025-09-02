-- =====================================================
-- FILE FORMAT DEFINITIONS FOR SNOWPIPE INGESTION
-- =====================================================
-- This script defines file formats for different data types
-- Each format is optimized for the specific data structure and compression

-- Parquet file format for structured data (primary format)
-- Optimized for Parquet files with Snappy compression
CREATE OR REPLACE FILE FORMAT merchant_growth.raw.ff_parquet
  TYPE = PARQUET
  COMPRESSION = SNAPPY;

-- JSON file format for semi-structured data
-- Optimized for JSON files with consistent schema
CREATE OR REPLACE FILE FORMAT merchant_growth.raw.ff_json
  TYPE = JSON
  COMPRESSION = AUTO
  ENABLE_OCTAL = FALSE
  ALLOW_DUPLICATE = FALSE
  STRIP_OUTER_ARRAY = FALSE
  STRIP_NULL_VALUES = FALSE
  IGNORE_UTF8_ERRORS = FALSE;

-- CSV file format for structured data
-- Optimized for comma-separated values with header
CREATE OR REPLACE FILE FORMAT merchant_growth.raw.ff_csv
  TYPE = CSV
  COMPRESSION = AUTO
  FIELD_DELIMITER = ','
  RECORD_DELIMITER = '\n'
  SKIP_HEADER = 1
  FIELD_OPTIONALLY_ENCLOSED_BY = '"'
  NULL_IF = ('NULL', 'null')
  EMPTY_FIELD_AS_NULL = TRUE
  TRIM_SPACE = TRUE
  ERROR_ON_COLUMN_COUNT_MISMATCH = FALSE
  REPLACE_INVALID_CHARACTERS = TRUE
  VALIDATE_UTF8 = TRUE;
