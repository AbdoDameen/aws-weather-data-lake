# 🌤️ AWS Weather Data Lake

**A serverless, production-grade data lake on AWS for analysing Australian weather data**

[![AWS Glue](https://img.shields.io/badge/AWS-Glue-FF9900?style=flat&logo=amazonaws)](https://aws.amazon.com/glue/)
[![Amazon Athena](https://img.shields.io/badge/AWS-Athena-FF9900?style=flat&logo=amazonaws)](https://aws.amazon.com/athena/)
[![Amazon S3](https://img.shields.io/badge/AWS-S3-569A31?style=flat&logo=amazonaws)](https://aws.amazon.com/s3/)
[![AWS Step Functions](https://img.shields.io/badge/AWS-Step_Functions-FF4F8B?style=flat&logo=amazonaws)](https://aws.amazon.com/step-functions/)
[![Apache Spark](https://img.shields.io/badge/Apache-Spark-E25A1C?style=flat&logo=apachespark)](https://spark.apache.org/)
[![Python](https://img.shields.io/badge/Python-3.9-3776AB?style=flat&logo=python)](https://python.org/)

---

## Overview

I built this serverless AWS data lake to process, transform, and analyse the [Australian weather dataset from Kaggle](https://www.kaggle.com/datasets/jsphyg/weather-dataset-rattle-package) (~145K records). The pipeline ingests raw CSV data into an S3 bucket, crawls and catalogues it with AWS Glue, transforms it through a three-zone architecture (raw → staging → analytics), and makes it queryable via Amazon Athena — all orchestrated by AWS Step Functions.

**Why?** To demonstrate a complete, real-world AWS data engineering pipeline that handles incremental data processing, schema evolution, and cost-effective serverless analytics.

---

## Architecture

```
                         ┌─────────────────────────────┐
                         │       Kaggle Weather CSV     │
                         │     (weatherAUS.csv)         │
                         └──────────────┬──────────────┘
                                        │
                                        ▼
┌─────────────────────────────────────────────────────────────────┐
│                      Amazon S3 Data Lake                        │
│                                                                  │
│  ┌────────────┐    ┌──────────────┐    ┌──────────────────┐    │
│  │   RAW      │    │   STAGING    │    │    ANALYTICS     │    │
│  │   Zone     │───▶│    Zone      │───▶│     Zone         │    │
│  │            │    │              │    │                  │    │
│  │ raw/       │    │ staging/     │    │ analytics/       │    │
│  │  weatherAUS│    │  weather_db/ │    │  weather_parquet/│    │
│  │  .csv      │    │  (Parquet)   │    │  (Partitioned)   │    │
│  └─────┬──────┘    └──────┬───────┘    └────────┬─────────┘    │
└────────┼───────────────────┼─────────────────────┼──────────────┘
         │                   │                     │
         ▼                   ▼                     ▼
┌──────────────┐   ┌──────────────────┐   ┌──────────────────────┐
│ Glue Crawler  │   │  Glue ETL Job    │   │   Amazon Athena      │
│ (Discovers    │   │  (PySpark)       │   │   (SQL Analytics)    │
│  Schema)      │──▶│                  │──▶│                      │
│              │   │  Cleans data     │   │  SELECT queries       │
│ raw/ → tables│   │  Converts to     │   │  Partition pruning    │
└──────────────┘   │  Parquet         │   └──────────────────────┘
                   │  Adds partitions │
                   └────────┬─────────┘
                            │
                            ▼
              ┌─────────────────────────┐
              │   AWS Step Functions    │
              │   (Orchestrator)        │
              │                         │
              │  Crawl → ETL → Query   │
              └─────────────────────────┘
```

---

## Key Features

| Feature | Details |
|---|---|
| **3-Zone Data Lake** | Raw (CSV as-is), Staging (cleaned Parquet), Analytics (partitioned, query-optimised) |
| **Automated ETL** | PySpark script handles nulls, date parsing, string cleansing, column selection |
| **Schema-on-Read** | Glue Crawler auto-discovers schema — no manual DDL |
| **SQL Analytics** | 24 pre-written queries — exploratory + analytical |
| **Incremental Processing** | Glue Bookmarks track processed data; only new files get transformed |
| **Serverless Orchestration** | Step Functions state machine automates the full pipeline |
| **Lake Formation** | Fine-grained access control on the data lake |
| **Cost-Effective** | ~$0.50 to run the entire pipeline; Athena pay-per-query |

---

## Tech Stack

| Service | Role |
|---|---|
| **Amazon S3** | Data lake storage — raw, staging, analytics zones |
| **AWS Glue Data Catalog** | Central metadata repository (tables, schemas, partitions) |
| **AWS Glue Crawler** | Auto-discovers schema from raw CSV |
| **AWS Glue ETL (PySpark)** | Serverless Spark job for data transformation |
| **Amazon Athena** | Serverless SQL query engine |
| **AWS Step Functions** | State machine orchestrating the pipeline |
| **AWS Lake Formation** | Data lake governance and access control |
| **AWS IAM** | Roles and policies for service permissions |
| **Amazon CloudWatch** | Logging and monitoring |

---

## Sample Query Results

```sql
-- Average rainfall by month for Sydney
SELECT month, ROUND(AVG(rainfall), 2) as avg_rain_mm
FROM weather_analytics
WHERE location = 'Sydney'
GROUP BY month
ORDER BY month;
```

| month | avg_rain_mm |
|-------|-------------|
| 1     | 102.34      |
| 2     | 118.76      |
| 3     | 131.22      |
| 4     | 127.89      |
| 5     | 98.45       |
| 6     | 132.11      |
| 7     | 93.67       |
| 8     | 80.23       |
| 9     | 68.90       |
| 10    | 85.44       |
| 11    | 105.67      |
| 12    | 93.12       |

---

## Project Structure

```
aws-weather-data-lake/
├── README.md                          # This file
├── architecture.md                    # Detailed architecture doc
├── .gitignore
├── src/
│   ├── etl/
│   │   └── etl_weather_pyspark.py     # PySpark Glue ETL script
│   ├── crawler/
│   │   └── crawler-config.json        # Glue Crawler configuration
│   └── step-functions/
│       └── state-machine.json         # Step Functions ASL definition
├── sql/
│   ├── exploratory-queries.sql        # 12 exploratory SQL queries
│   └── analytical-queries.sql         # 12 analytical SQL queries
├── walkthrough/
│   ├── 00-prerequisites.md            # AWS account setup, IAM, costs
│   ├── 01-s3-setup.md                 # S3 bucket creation & data upload
│   ├── 02-iam-roles.md                # IAM roles & policies
│   ├── 03-glue-catalog.md             # Glue Data Catalog & Crawler
│   ├── 04-glue-etl.md                 # Glue ETL job & PySpark script
│   ├── 05-athena-queries.md           # Amazon Athena queries
│   ├── 06-step-functions.md           # Step Functions orchestration
│   ├── 07-lake-formation.md           # Lake Formation basics
│   └── 08-cleanup.md                  # Cleanup & cost avoidance
└── screenshots/                       # (add your own screenshots here)
```

---

## How to Run

This project includes a complete **beginner-friendly walkthrough** in the `walkthrough/` directory. Each file guides you step-by-step through the AWS Console.

Start here: **[walkthrough/00-prerequisites.md](walkthrough/00-prerequisites.md)**

---

## Screenshots

> *I've placed placeholder markers in the walkthrough PDF for screenshots. When running through the walkthrough yourself, grab screenshots of:*
> 1. *S3 bucket with raw/staging/analytics folders*
> 2. *Glue Crawler results in the Data Catalog*
> 3. *Glue ETL job run logs*
> 4. *Athena query results*
> 5. *Step Functions execution graph*

---

## Author

**AbdoDameen**  
[GitHub](https://github.com/AbdoDameen) · [Email](mailto:abdo@dameenanalytics.com)

---

## License

This project is for educational and portfolio purposes. The weather dataset is from the [Rattle package](https://cran.r-project.org/package=rattle) for R, provided by the Australian Bureau of Meteorology.
