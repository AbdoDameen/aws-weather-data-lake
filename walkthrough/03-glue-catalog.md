# 03 — Glue Data Catalog & Crawler

## What is the Glue Data Catalog?

The Glue Data Catalog is a **central metadata repository**. Think of it as a card catalogue for a library — it tells you what books (data) exist, where they are (S3 path), and what format they're in (CSV, Parquet, JSON).

Without the Catalog, you'd have to manually create table schemas. With it, the Crawler does the work for you.

Key concepts:
- **Database** — A namespace (like a folder) that holds tables. We'll create `weather_db`.
- **Table** — A reference to data in S3. It stores the schema (column names, types) and location (S3 path).
- **Partition** — A way to split data by a column value (e.g. year=2020). Athena uses partitions to skip irrelevant data.
- **Crawler** — An automated tool that scans S3, infers the schema, and creates/updates tables.

---

## Step 1: Navigate to AWS Glue

1. In the AWS Console, type **"Glue"** in the search bar
2. Click **"AWS Glue"**
3. You'll land on the Glue console page

**Note:** If you see a "Welcome to AWS Glue" page, click **"Get started"** or **"Open Glue Studio"**.

---

## Step 2: Create a Database

1. In the left sidebar of Glue, click **"Databases"** (under "Data Catalog")
2. Click the **"Add database"** button

**Database name:** `weather_db`
- Lowercase with underscores
- No spaces, no hyphens

**Description (optional):** `Database for Australian weather data lake project`

**Location (optional):** Leave blank

**Click "Create database"**

**Expected result:** Green banner: "Database weather_db created". You'll see it in the databases list.

---

## Step 3: Create the Raw Crawler

A crawler scans your S3 data and creates tables in the Data Catalog.

1. In the left sidebar, click **"Crawlers"**
2. Click the **"Create crawler"** button

### Step 3a: Crawler details

**Name:** `weather-raw-crawler`
- Exact match — we'll reference this name in Step Functions later

**Description (optional):** `Crawls the raw/ folder in S3 to discover the weather CSV schema`

**Click "Next"**

### Step 3b: Choose data sources

**Add a data source → S3**
1. Click **"Add a data source"**
2. **Data source:** Select **"S3"**
3. **Crawl data in:** Select **"Specified path in my account"**
4. **Include path:** Paste your raw folder S3 path:
   ```
   s3://aws-weather-data-lake-{yourname}-{random}/raw/
   ```
   (Replace {yourname} and {random} with your actual bucket name)

5. **Crawl all sub-folders?** Checked (yes)
6. Click **"Add S3 path"**

**Click "Next"**

### Step 3c: Configure IAM role

**Choose an existing IAM role:** Select **"glue-data-lake-role"** from the dropdown
(It should appear in the list since we created it in Step 02)

**Click "Next"**

### Step 3d: Set output and scheduling

**Database:** Select **"weather_db"** from the dropdown

**Table name prefix (optional):** Leave blank — but note that Glue will name the table based on the folder name (it'll be `raw`)

**Configuration options:**
- Check **"Create partition indexes automatically"** — leave this unselected for now
- **Schema updates:** Select **"Update all new and existing partitions with metadata from the table"**
- **Crawler schedule:** Leave as **"On demand"** (we'll trigger it manually)

**Click "Next"**

### Step 3e: Review and create

Check that everything looks right:
- Name: weather-raw-crawler
- S3 path: s3://your-bucket/raw/
- IAM role: glue-data-lake-role
- Database: weather_db

**Click "Create crawler"**

**Expected result:** Green banner: "Crawler weather-raw-crawler created successfully"

---

## Step 4: Run the Crawler

1. On the Crawlers page, you'll see `weather-raw-crawler` listed with **State: Ready**
2. **Select the checkbox** next to `weather-raw-crawler`
3. Click the **"Run"** button (under "Actions" dropdown, or the blue button at top)

**What happens now:**
- The crawler starts and its state changes to **"Starting"** → **"Running"**
- It scans the CSV in your `raw/` folder
- It infers the schema by reading the header row and sampling data
- It creates a table named `raw` in the `weather_db` database
- This takes about **30 seconds to 2 minutes**

**Monitor progress:**
- Click on the crawler name to see details
- Look at the **"Crawler runs"** tab
- You'll see the run state: **Running** → **Completed** (or **Failed** if something went wrong)

---

## Step 5: View the Discovered Table

1. After the crawler completes, go to the left sidebar and click **"Tables"** (under "Data Catalog")
2. You should see a table named **`raw`** (or `weather_db.raw`)
3. Click on the table name to see its details

### What you'll see:

**Table details:**
- **Name:** `raw`
- **Database:** `weather_db`
- **Location:** `s3://your-bucket/raw/`
- **Classification:** `csv`
- **Serde:** `org.apache.hadoop.hive.serde2.OpenCSVSerde`

**Schema (23 columns):**

| Column Name | Data Type | Comment |
|-------------|-----------|---------|
| date | string | Date of observation (yyyy-MM-dd) |
| location | string | City/town name |
| mintemp | double | Minimum temperature (°C) |
| maxtemp | double | Maximum temperature (°C) |
| rainfall | double | Rainfall amount (mm) |
| evaporation | string | (may be missing) |
| sunshine | string | (may be missing) |
| windgustdir | string | Direction of strongest wind gust |
| windgustspeed | double | Speed of strongest wind gust (km/h) |
| winddir9am | string | Wind direction at 9am |
| winddir3pm | string | Wind direction at 3pm |
| windspeed9am | double | Wind speed at 9am (km/h) |
| windspeed3pm | double | Wind speed at 3pm (km/h) |
| humidity9am | double | Humidity at 9am (%) |
| humidity3pm | double | Humidity at 3pm (%) |
| pressure9am | double | Atmospheric pressure at 9am (hPa) |
| pressure3pm | double | Atmospheric pressure at 3pm (hPa) |
| cloud9am | string | Cloud cover at 9am (octas) |
| cloud3pm | string | Cloud cover at 3pm (octas) |
| temp9am | double | Temperature at 9am (°C) |
| temp3pm | double | Temperature at 3pm (°C) |
| raintoday | string | "Yes" or "No" — rain today |
| raintomorrow | string | "Yes" or "No" — rain tomorrow |

**Note:** The crawler inferred all columns as lowercase. Column names in the CSV header are case-insensitive for Athena queries.

---

## Step 6: Understanding the Schema

### Data type meanings:

| Type | Meaning | Example values |
|------|---------|----------------|
| `string` | Text | "Sydney", "Yes", "2008-12-05" |
| `double` | Decimal number | 22.5, -3.4, 0.0 |
| `bigint` | Whole number | 37, 145000 |
| `int` | Whole number (smaller range) | 1, 2, 3 |

### Why some columns are `string` instead of `double`:

The Crawler sampled data and found some columns with mixed content (numbers + text + missing). The columns `evaporation`, `sunshine`, `cloud9am`, `cloud3pm` have many missing values (`NA`), so the Crawler couldn't confidently type them as numbers.

That's fine — our ETL script handles this. The script explicitly casts and cleans these columns.

### Why `date` is `string`:

The Crawler doesn't auto-detect date types from CSV. It sees `2008-12-05` and treats it as a string. Our ETL script will handle the conversion to proper date type.

---

## Step 7: Test the Table with Athena (Preview)

You can quickly test that the table works:

1. Go to **Athena** (type "Athena" in the search bar)
2. In the Query Editor, select **`weather_db`** from the Database dropdown
3. You should see table `raw` in the Tables list
4. Run a quick test:
   ```sql
   SELECT * FROM weather_db.raw LIMIT 10;
   ```
5. You should see the first 10 rows of weather data

**Note:** If this is your first time using Athena, you'll need to set a query result location. More on that in walkthrough 05.

---

## Troubleshooting

### Crawler fails with "Access Denied"
- Your IAM role doesn't have S3 permissions
- Go back to Step 02 and verify `glue-data-lake-role` has `AmazonS3FullAccess`

### Crawler runs but creates no tables
- Check the S3 path in the crawler configuration
- The path should end with `/` (e.g. `s3://bucket/raw/`)
- Make sure the CSV file is actually in that folder

### Crawler creates table with wrong column types
- The Crawler samples the first ~200 MB of data
- If the first rows have empty cells, the Crawler may mis-type columns
- You can manually edit the schema in Glue → Tables → Edit schema
- Or let our ETL script handle the casting (which it does)

### Table name is not `raw`
- The Crawler names the table after the last folder in the S3 path
- If your folder is `raw-data/`, the table will be `raw_data`
- This is fine — just use the correct table name in your queries

---

## What You've Learned

✅ What Glue Data Catalog is and how it works
✅ Created a database (`weather_db`)
✅ Created and ran a Glue Crawler on raw CSV data
✅ Viewed the discovered table schema (23 columns)
✅ Understood the data types the Crawler assigned
✅ Tested the table with a quick Athena query

---

## Next Step

➡️ **[04-glue-etl.md](04-glue-etl.md)** — Creating the Glue ETL job to transform data
