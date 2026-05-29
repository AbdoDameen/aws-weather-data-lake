# 05 — Athena Queries: SQL Analytics on Your Data Lake

## What is Amazon Athena?

Athena is a **serverless SQL query engine**. You give it SQL, it reads data directly from S3, and returns results. No servers to set up, no data to load — just write SQL and get answers.

Key facts:
- **Pay-per-query** — you pay only for the data scanned (about $5 per TB)
- **Standard SQL** — uses Presto/PrestoDB under the hood
- **Reads from S3** — no data loading required
- **Integrates with Glue Catalog** — queries the tables we already created

---

## Step 1: Navigate to Athena

1. Type **"Athena"** in the AWS search bar
2. Click **"Amazon Athena"**
3. If you see a "Welcome to Amazon Athena" page, click **"Get started"** or **"Open Query Editor"**

---

## Step 2: Set Up Query Results Location

Before you can run queries, Athena needs a place to store results (a CSV file per query).

1. In Athena, go to **"Settings"** (top-right tab or menu)
2. Click the **"Manage"** button
3. In **"Query result location"**, enter:
   ```
   s3://aws-weather-data-lake-{yourname}-{random}/scripts/athena-results/
   ```
4. **Encryption:** Leave as "None"
5. Click **"Save"**

**Why do we need this?**
- Each query generates a CSV result file
- Athena stores it in this S3 path
- You can download or view results later

---

## Step 3: Explore the Tables

1. In the left sidebar of the Query Editor, you'll see a **Database** dropdown
2. Select **`weather_db`**
3. Below, you'll see **Tables** listed — you should see:
   - `raw` (from the first crawler)
   - `staging` (if you ran a second crawler on staging/)
   - `weather_analytics` or `analytics` (if you ran a crawler on analytics/)

4. Click the **three dots** next to a table name → **"Preview Table"**
   - This auto-generates: `SELECT * FROM weather_db.raw LIMIT 10;`
   - Click **"Run"** to execute

---

## Step 4: Run Sample Queries

### Query 1: Count total records
```sql
SELECT COUNT(*) AS total_rows FROM weather_db.raw;
```

**Expected result:** ~145,460 rows

### Query 2: List all locations
```sql
SELECT DISTINCT location FROM weather_db.raw ORDER BY location;
```

**Expected result:** 49 Australian locations (Adelaide, Albany, Alice Springs, ...)

### Query 3: Average rainfall by location (top 10 wettest)
```sql
SELECT location, ROUND(AVG(rainfall), 2) AS avg_rainfall_mm
FROM weather_db.raw
WHERE rainfall IS NOT NULL
GROUP BY location
ORDER BY avg_rainfall_mm DESC
LIMIT 10;
```

### Query 4: Days with rain tomorrow (percentage)
```sql
SELECT location,
  COUNT(*) AS total_days,
  SUM(CASE WHEN raintomorrow = 'Yes' THEN 1 ELSE 0 END) AS rainy_days,
  ROUND(100.0 * SUM(CASE WHEN raintomorrow = 'Yes' THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_rain_tomorrow
FROM weather_db.raw
GROUP BY location
ORDER BY pct_rain_tomorrow DESC
LIMIT 10;
```

---

## Step 5: Query the Analytics Zone (Partitioned)

If you ran the second crawler on `analytics/`, you can query the partitioned data:

### Query 5: Monthly rainfall trend for Sydney
```sql
SELECT year, month, ROUND(AVG(Rainfall), 2) AS avg_rainfall_mm
FROM weather_db.weather_analytics
WHERE location = 'Sydney'
GROUP BY year, month
ORDER BY year, month;
```

**This query is faster than querying raw/ because:**
- It only reads Sydney data
- Partition pruning skips irrelevant year/month folders

### Query 6: Partition pruning in action
```sql
SELECT location, ROUND(AVG(Rainfall), 2) AS avg_rain
FROM weather_db.weather_analytics
WHERE year = 2016 AND month = 6
GROUP BY location
ORDER BY avg_rain DESC;
```

Athena only scans the `year=2016/month=6/` folder — not the entire dataset.

---

## Step 6: Understanding Partition Pruning

Without partitions:
```
Athena reads ALL files in analytics/
Even if you only want 2016 data
Wastes time and costs money
```

With partitions:
```
Athena reads analytics/year=2016/month=6/ only
Skips year=2008, year=2009, ..., year=2015, year=2017
Less data scanned = faster queries = lower cost
```

**How to verify:**
1. Run a query and look at **"Query statistics"** tab (below the results)
2. Check **"Data scanned"** — a partition-pruned query scans fewer MB

---

## Step 7: Run the Exploratory Queries

The repo includes 12 exploratory queries in `sql/exploratory-queries.sql`. Copy and paste any of them into the Athena Query Editor.

**Suggested order:**
1. Start with simple counts (`SELECT COUNT(*)`)
2. Move to GROUP BY queries
3. Try the null value analysis
4. Experiment with different locations

---

## Step 8: Run the Analytical Queries

The repo includes 12 analytical queries in `sql/analytical-queries.sql`. These are more advanced:

**Notable queries:**
- **Query 6:** Humidity buckets vs rainfall — shows how humidity correlates with rain
- **Query 7:** Temperature swing (max-min) by location — shows which locations have wild temperature changes
- **Query 8:** Wind direction on rainy days — which wind directions bring rain?
- **Query 11:** Rolling 7-day average rainfall — uses window functions

---

## Common Athena Mistakes

### "No results" or empty result set

| Possible cause | Fix |
|---------------|-----|
| Wrong table name | Check table name in Glue → Tables. Use exact case. |
| Wrong database | Select `weather_db` from the dropdown |
| Data not partitioned correctly | Check that `year` and `month` columns exist in the table schema |
| WHERE clause too restrictive | Try without WHERE clause first |
| ETL job hasn't been run | Run the ETL job first to populate staging/ and analytics/ |

### "Column not found" error

Athena is case-insensitive for column names, but the column must exist. Check the table schema in Glue → Tables.

### Query takes too long

| Cause | Fix |
|-------|-----|
| Querying raw CSV (full scan) | Use the analytics zone with partition pruning |
| No LIMIT clause | Add `LIMIT 100` during exploration |
| Complex window functions | Add WHERE clause to reduce data scanned |

### "Access Denied" error

- The IAM role or user doesn't have Athena permissions
- The query result location S3 path doesn't exist
- Check Athena Settings → Query result location

---

## Cost of Athena Queries

Athena charges by **data scanned** (not by execution time).

| Query type | Data scanned | Cost |
|------------|-------------|------|
| COUNT(*) on raw CSV | ~30 MB | ~$0.00015 |
| GROUP BY on all data | ~30 MB | ~$0.00015 |
| Partitioned query (1 month) | ~100 KB | ~$0.0000005 |
| Heavy aggregation | ~30 MB | ~$0.00015 |

Running 10-20 queries costs about **$0.01 to $0.03**.

**Tip:** Always add `LIMIT` during exploration. It doesn't reduce data scanned but it stops sending millions of rows to your browser.

---

## What You've Learned

✅ Set up Athena query result location
✅ Queried raw data directly from S3
✅ Queried partitioned analytics data
✅ Understood partition pruning
✅ Learned common Athena troubleshooting
✅ Confirmed cost-effectiveness (~$0.02 for 10 queries)

---

## Next Step

➡️ **[06-step-functions.md](06-step-functions.md)** — Automating the pipeline with AWS Step Functions
