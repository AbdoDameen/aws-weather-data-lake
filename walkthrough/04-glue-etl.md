# 04 — Glue ETL Job: Transforming the Data

## What is a Glue ETL Job?

ETL = Extract, Transform, Load.

Glue ETL is a **serverless Spark** job. You write code (PySpark), Glue spins up the compute, runs your code, and shuts down — all automatically.

For this project, the ETL job:
1. **Extracts** the CSV from S3 raw/
2. **Transforms** it (clean nulls, parse dates, convert columns)
3. **Loads** it to S3 staging/ (Parquet) and analytics/ (partitioned Parquet)

---

## The PySpark Script

The ETL script is at `src/etl/etl_weather_pyspark.py` in this repo. We need to upload it to S3 so Glue can use it.

### Step 1: Upload Script to S3

1. **Go to S3** in the AWS Console
2. Click your bucket: `aws-weather-data-lake-{yourname}-{random}`
3. Open the **`scripts/`** folder
4. Click **"Upload"** → **"Add files"**
5. Select `etl_weather_pyspark.py` from your local machine
6. Click **"Upload"**

**Expected result:** `s3://your-bucket/scripts/etl_weather_pyspark.py`

---

### Step 2: Understanding the Script (Section by Section)

Here's what the script does, broken into plain English:

#### Section 1: Initialisation
```python
args = getResolvedOptions(sys.argv, ['JOB_NAME', 'S3_INPUT_PATH', ...])
```
Glue passes parameters to the script. We'll set these when creating the job.

#### Section 2: Read Raw CSV
```python
raw_df = spark.read.option("header", "true").option("inferSchema", "true").csv(INPUT_PATH)
```
- Reads the CSV from S3
- `header=true` means the first row is column names
- `inferSchema=true` means Spark guesses column types (like the Crawler)
- `mode=PERMISSIVE` means null values on parse errors instead of crashing

#### Section 3: Clean and Transform
**Parse dates:**
```python
.withColumn("Date", to_date(col("Date"), "yyyy-MM-dd"))
```
Converts the string `"2008-12-05"` into an actual date type.

**Drop nulls:**
```python
.dropna(subset=["Date", "Location", "MinTemp", "MaxTemp", ...])
```
Removes rows where critical columns are missing. Weather data with no date or location is useless.

**Standardise text:**
```python
.withColumn("Location", trim(initcap(col("Location"))))
```
- `trim()` removes leading/trailing spaces
- `initcap()` = First Letter Capitalised (so "sydney" → "Sydney", "alice springs" → "Alice Springs")

**Convert Yes/No to integers:**
```python
.when(col("RainToday") == "Yes", 1).otherwise(0)
```
SQL can't easily compare strings. By converting to 1/0 integers, we can do `SUM(RainToday)` for counting rainy days.

**Extract date parts:**
```python
.withColumn("year", year(col("Date")))
.withColumn("month", month(col("Date")))
```
We extract year and month for **partitioning** — this makes Athena queries faster.

#### Section 4: Write to Staging (Parquet)
```python
clean_df.write.mode("overwrite").format("parquet").save(STAGING_PATH)
```
- **Parquet** is a columnar format — faster to query than CSV, compresses better
- `mode("overwrite")` replaces any existing staging data

#### Section 5: Write to Analytics (Partitioned)
```python
clean_df.write.partitionBy("year", "month").format("parquet").save(ANALYTICS_PATH)
```
- `partitionBy("year", "month")` creates folders like `year=2020/month=1/`
- Athena can skip irrelevant partitions — **partition pruning**

#### Section 6: Summary
Prints the row counts so you can verify everything worked.

---

### Why Parquet Instead of CSV?

| Format | CSV | Parquet |
|--------|-----|---------|
| Storage | ~30 MB | ~5-8 MB (compressed) |
| Read speed | Slow (row-by-row) | Fast (columnar, skip irrelevant columns) |
| Schema | No built-in schema | Schema embedded |
| Athena cost | Scans entire file | Scans only needed columns |

---

## Step 3: Create the Glue ETL Job

1. **Go to AWS Glue** → Left sidebar → **"Jobs"** (under "ETL")
2. Click the **"Create job"** button → Select **"Script editor"** → **"Create"**

### Job details:

**Name:** `weather-etl-job`

**IAM Role:** Select **`glue-data-lake-role`**

**Type:** Select **"Spark"**

**Glue version:** Select **"Glue 3.0 - Supports Spark 3.1, Scala 2, Python 3"** (or latest available)

**Language:** **Python**

**Script path:** `s3://aws-weather-data-lake-{yourname}-{random}/scripts/etl_weather_pyspark.py`

**Job bookmark:** Select **"Enable"**
- Bookmarks track which files have been processed
- When you add new CSVs in the future, only new files get processed
- **Important for incremental loading**

### Advanced properties:

**Worker type:** **G.1X** (standard, 1 DPU = 16 GB memory)

**Number of workers:** **2** (minimum for Spark)

**Requested number of workers:** 2

**Job timeout (minutes):** **20** (the job takes ~5-10 minutes)

**Job parameters (under "Advanced properties" → "Job parameters"):**

Click **"Add job parameter"** for each:

| Key | Value |
|-----|-------|
| `--S3_INPUT_PATH` | `s3://aws-weather-data-lake-{you}/{random}/raw/` |
| `--S3_STAGING_PATH` | `s3://aws-weather-data-lake-{you}/{random}/staging/` |
| `--S3_ANALYTICS_PATH` | `s3://aws-weather-data-lake-{you}/{random}/analytics/` |

**Note:** The double-dash `--` is important. Glue passes these as arguments to the script.

**Maximum concurrency:** 1 (we only run one at a time)

**Temporary directory:** `s3://aws-weather-data-lake-{yourname}-{random}/scripts/tmp/`

**Continuous logging:** **Enable** (so you can see real-time logs in CloudWatch)

---

## Step 4: Save the Job

1. Click **"Save"** at the top right (not "Run" yet)

**Expected result:** Green banner: "Job weather-etl-job saved successfully"

---

## Step 5: Run the Job

1. With the job open, click **"Run"** (the orange button at the top)
2. A confirmation dialog appears — click **"Run"** again

**What happens now:**
- Glue spins up a Spark cluster (2 workers × G.1X = 2 DPU)
- Downloads the PySpark script from S3
- Executes the script step by step
- Writes output to staging/ and analytics/ folders
- Writes logs to CloudWatch
- Shuts down the cluster

**How long:** ~5-10 minutes (first run takes longer because Glue needs to provision the Spark container)

---

## Step 6: Monitor the Job Run

1. Back on the Jobs page, click on **`weather-etl-job`**
2. Go to the **"Runs"** tab
3. You'll see your job run with status:
   - **Starting** → **Running** → **Succeeding** → **Stopping** → **Completed**

**To see logs:**
1. Click on the **job run ID** (looks like `jr_abc123`)
2. Scroll to **"Logs"** section
3. Click **"View CloudWatch logs"** link
4. You'll see the driver log with our print statements:
   ```
   📥 Reading raw CSV from: s3://bucket/raw/
      → 145,460 rows loaded
      → 23 columns detected
   🧹 Cleaning and transforming data...
      → 142,193 rows after cleaning
   💾 Writing staging Parquet to: s3://bucket/staging/
      ✅ Staging write complete
   ...
   ```

---

## Step 7: Verify the Output

### Check staging/ folder:
1. Go to S3 → your bucket → **staging/** folder
2. You should see Parquet files (`.snappy.parquet`)
3. Parquet is a binary format — you can't read it as text, but you can see the file size (~5-8 MB)

### Check analytics/ folder:
1. Go to S3 → your bucket → **analytics/** folder
2. You should see partition folders:
   ```
   analytics/
   ├── year=2008/
   │   └── month=12/
   │       └── *.snappy.parquet
   ├── year=2009/
   │   ├── month=1/
   │   ├── month=2/
   │   ...
   ├── year=2010/
   ...
   └── year=2017/
   ```

---

## About Glue Bookmarks

**What are bookmarks?**
Bookmarks are a checkpoint system. They track which files have been processed so that on subsequent runs, only NEW files are processed.

**Why use them?**
- **Idempotency** — running the job twice doesn't create duplicate data
- **Incremental processing** — daily new CSVs? Only new ones get processed
- **Cost savings** — don't re-process the same data

**How to enable:**
- Set **"Job bookmark"** to **"Enable"** during job creation (we did this)

**Important:** For our first run with existing data, bookmarks won't skip anything. On the second run (if you add new CSVs), they'll only process the new files.

**To reset bookmarks:** Go to Job → "Runs" tab → "Reset job bookmark" button

---

## Troubleshooting

### Job fails with "Access Denied"
- IAM role doesn't have S3 or Glue permissions
- Verify `glue-data-lake-role` has the correct policies

### Job fails with "No such file or directory"
- The S3 path in job parameters is wrong
- Check the paths in your job parameters match your actual bucket

### Job runs but writes 0 rows to output
- The `.dropna()` might have removed all rows
- Check what columns have null values: run `SELECT count(*) FROM weather_db.raw WHERE Date IS NULL`

### Job times out after 20 minutes
- Increase the timeout to 30 minutes
- Or reduce to 1 worker (G.0X) if you're fine with slower processing

### Parquet files are tiny (many small files)
- This is normal for small datasets
- For production, you'd use `coalesce()` or `repartition()` to control file count

---

## What You've Learned

✅ What Glue ETL is and how serverless Spark works
✅ Uploaded the PySpark script to S3
✅ Created a Glue ETL job with the correct configuration
✅ Understood every section of the PySpark script
✅ Ran the ETL job and monitored its progress
✅ Verified the Parquet output in staging/ and analytics/
✅ Learned about Glue Bookmarks for incremental processing

---

## Next Step

➡️ **[05-athena-queries.md](05-athena-queries.md)** — Querying the processed data with Amazon Athena
