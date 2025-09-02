-- =====================================================
-- SCHEMA CREATION FOR GRUBHUB MERCHANT GROWTH DATA PLATFORM
-- =====================================================
-- This script creates the database and schemas for the Snowpipe ingestion system
-- Each schema serves a specific purpose in the data pipeline architecture

CREATE DATABASE IF NOT EXISTS merchant_growth;

-- Raw schema: Landing zone for data ingested via Snowpipe
-- Contains the initial data as it arrives from S3 without any transformations
CREATE SCHEMA IF NOT EXISTS merchant_growth.raw;   -- landing via Snowpipe

-- Staging schema: Intermediate processing layer
-- Contains data that has been ingested but not yet processed into the core tables
-- Includes metadata columns for tracking data lineage and processing status
CREATE SCHEMA IF NOT EXISTS merchant_growth.stg; -- staging

-- Core schema: Source of Truth for business data
-- Contains the final, cleaned, and validated data that serves as the authoritative source
-- This is where business logic and data quality rules are applied
CREATE SCHEMA IF NOT EXISTS merchant_growth.core;        -- Source of Truth

-- Analytics schema: Business intelligence and reporting layer
-- Contains aggregated data, metrics, and derived tables for analytics and reporting
CREATE SCHEMA IF NOT EXISTS merchant_growth.analytics; -- analytics

-- Analytics Out schema: External BI tool extracts and recommendations
-- Contains tables specifically designed for Tableau, PowerBI, and other external tools
CREATE SCHEMA IF NOT EXISTS merchant_growth.analytics_out;

-- Experimental schema: Testing and development environment
-- Used for testing new data models, transformations, and experimental features
-- Not used in production workflows
CREATE SCHEMA IF NOT EXISTS merchant_growth.exp; -- experimental/testing

-- Data Quality schema: Monitoring and governance
-- Contains tables and views for monitoring data quality, pipeline status, and operational metrics
CREATE SCHEMA IF NOT EXISTS merchant_growth.dq;

-- Security schema: Privacy and security controls
-- Contains masking policies, row access policies, and security configurations
CREATE SCHEMA IF NOT EXISTS merchant_growth.security;



