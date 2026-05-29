# Architecture: AWS Weather Data Lake

## Overview

I designed a **three-zone serverless data lake** on AWS to process Australian weather data from Kaggle. The architecture follows medallion architecture principles (Bronze/Silver/Gold) adapted to AWS native services: Raw (Bronze), Staging (Silver), Analytics (Gold).

No servers to manage. No infrastructure to provision. Pure serverless.

---

## ASCII Architecture Diagram

```
                            ┌──────────────────────────────────┐
                            │         AWS CLOUD                │
                            │                                  │
  ┌──────────┐             │   ┌──────────────────────────┐   │
  │ Kaggle   │             │   │      Amazon S3           │   │
  │ Dataset  │─────────────┼──▶│                          │   │
  │ .csv     │    Upload   │   │  ┌────────────────────┐  │   │
  └──────────┘   via S3   │   │  │    RAW ZONE        │  │   │
                 Console   │   │  │                    │  │   │
                           │   │  │ s3://.../raw/      │  │   │
                           │   │  │  weatherAUS.csv    │  │   │
                           │   │  └─────────┬──────────┘  │   │
                           │   │            │             │   │
                           │   │            │ Glue        │   │
                           │   │            ▼ Crawler     │   │
                           │   │  ┌────────────────────┐  │   │
                           │   │  │  AWS Glue          │  │   │
                           │   │  │  Data Catalog      │  │   │
                           │   │  │                    │  │   │
                           │   │  │  weather_db        │  │   │
                           │   │  │  └─raw_weather     │  │   │
                           │   │  └─────────┬──────────┘  │   │
                           │   │            │             │   │
                           │   │            │ Glue        │   │
                           │   │            ▼ ETL Job    │   │
                           │   │  ┌────────────────────┐  │   │
                           │   │  │   STAGING ZONE     │  │   │
                           │   │  │                    │  │   │
                           │   │  │ s3://.../staging/  │  │   │
                           │   │  │  weather.parquet   │  │   │
                           │   │  └─────────┬──────────┘  │   │
                           │   │            │             │   │
                           │   │            │ Glue        │   │
                           │   │            ▼ Crawler     │   │
                           │   │  ┌────────────────────┐  │   │
                           │   │  │  ANALYTICS ZONE    │  │   │
                           │   │  │                    │  │   │
                           │   │  │ s3://.../analytics/│  │   │
                           │   │  │  year=2020/        │  │   │
                           │   │  │  year=2021/        │  │   │
                           │   │  └─────────┬──────────┘  │   │
                           │   │            │             │   │
                           │   │            ▼             │   │
                           │   │  ┌────────────────────┐  │   │
                           │   │  │   Amazon Athena    │  │   │
                           │   │  │                    │  │   │
                           │   │  │  SQL Analytics     │  │   │
                           │   │  │  Partition Pruning │  │   │
                           │   │  └────────────────────┘  │   │
                           │   │                          │   │
                           │   └──────────────────────────┘   │
                           │                                  │
                           │   ┌──────────────────────────┐   │
                           │   │  AWS Step Functions      │   │
                           │   │  ┌──────────────────┐    │   │
                           │   │  │ Orchestration    │    │   │
                           │   │  │                  │    │   │
                           │   │  │ Crawl → ETL →   │    │   │
                           │   │  │ Crawl → Query   │    │   │
                           │   │  └──────────────────┘    │   │
                           │   └──────────────────────────┘   │
                           │                                  │
                           │   ┌──────────────────────────┐   │
                           │   │  AWS Lake Formation      │   │
                           │   │  ┌──────────────────┐    │   │
                           │   │  │ Permissions      │    │   │
                           │   │  │ Governance       │    │   │
                           │   │  │ Resource Links   │    │   │
                           │   │  └──────────────────┘    │   │
                           │   └──────────────────────────┘   │
                           └──────────────────────────────────┘
```

---

## Data Flow

### Step 1: Raw Data Ingestion
- **Source**: Kaggle weatherAUS.csv uploaded to S3 via AWS Console
- **Location**: `s3://aws-weather-data-lake-{name}-{random}/raw/`
- **Format**: Original CSV, exactly as downloaded — no modifications
- **Columns**: 23 columns including Date, Location, MinTemp, MaxTemp, Rainfall, WindGustDir, WindGustSpeed, Humidity9am, Humidity3pm, Pressure9am, Pressure3pm, RainToday, RainTomorrow

### Step 2: Glue Crawler — Schema Discovery
- Crawls the `raw/` prefix in S3
- Infers schema from CSV headers and data types
- Creates table `raw_weather` in Glue Data Catalog database `weather_db`
- Detects: STRING, DOUBLE, BIGINT, FLOAT columns
- Generates SerDe configuration for future reads

### Step 3: Glue ETL (PySpark) — Transformation
- Reads CSV from `raw/` using the Glue DynamicFrame API
- Applies transformations:
  - Parses `Date` string to proper date type (yyyy-MM-dd)
  - Handles null values: drops rows where critical columns are null
  - Standardises string fields (trim whitespace, title case for locations)
  - Calculates derived columns: `year`, `month`, `day` from Date
  - Converts `RainToday` and `RainTomorrow` from "Yes"/"No" to boolean
  - Converts staging output to **Parquet** format (columnar, compressed)
- Writes to `staging/` as a single clean Parquet file

### Step 4: Staging → Analytics (Second Crawler + Partitioning)
- Second Glue Crawler scans `staging/` to register the Parquet schema
- ETL job re-reads staging data and writes to `analytics/`
- Analytics zone is **partitioned by `year` and `month`** for query efficiency
- Partitions enable Athena **partition pruning** — only scans relevant files

### Step 5: Amazon Athena — SQL Analytics
- Queries the analytics zone with standard SQL
- Pay-per-query — no servers, no data loading
- Supports complex aggregations, window functions, CTEs
- Examples: rainfall averages, temperature trends, rain prediction analysis

### Step 6: AWS Step Functions — Orchestration
- State machine defines the pipeline order:
  1. Run first Crawler (`raw_weather`)
  2. Wait for crawler completion
  3. Run Glue ETL Job
  4. Wait for ETL completion
  5. Run second Crawler (`weather_analytics`)
  6. (Optional) Run Athena query
- Handles errors, retries, and timeout

---

## Partitioning Strategy

| Zone | Format | Partitioning | Purpose |
|------|--------|-------------|---------|
| Raw | CSV | None | Preserve original data |
| Staging | Parquet | None | Clean intermediate representation |
| Analytics | Parquet | `year`/`month` | Query performance via partition pruning |

---

## Security & Access Control

| Layer | Mechanism |
|-------|-----------|
| Storage | S3 bucket policies, block public access |
| Compute | IAM roles with least-privilege permissions |
| Catalog | Lake Formation fine-grained access |
| Query | Athena workgroup configuration |
| Logging | CloudWatch Logs for Glue and Step Functions |
| Encryption | SSE-S3 (server-side encryption) at rest |

---

## Cost Breakdown

| Service | Approx Cost |
|---------|-------------|
| S3 Storage (~1 MB) | < $0.001 |
| Glue Crawler (2 runs) | ~ $0.10 |
| Glue ETL (1 DPU × 10 min) | ~ $0.44 |
| Athena (5-10 queries) | ~ $0.02 |
| Step Functions | ~ $0.01 |
| **Total** | **~ $0.50 - $1.00** |

All services except S3 storage are eligible for AWS Free Tier.

---

## Services Used

| Service | Purpose |
|---------|---------|
| **Amazon S3** | Object storage for all data lake zones |
| **AWS Glue Crawler** | Automated schema discovery |
| **AWS Glue Data Catalog** | Central metadata repository |
| **AWS Glue ELT** (PySpark) | Serverless data transformation |
| **Amazon Athena** | Serverless interactive SQL queries |
| **AWS Step Functions** | Pipeline orchestration |
| **AWS Lake Formation** | Data lake governance |
| **AWS IAM** | Identity and access management |
| **Amazon CloudWatch** | Logging, monitoring, alerting |
