# 01 — S3 Setup: Creating Your Data Lake

## What is Amazon S3?

S3 = Simple Storage Service. It's object storage — like Google Drive or Dropbox, but built for developers and machines.

Key things to know:
- **Buckets** are like top-level folders (must have globally unique names)
- **Objects** are files (each up to 5 TB)
- **Keys** are like file paths inside a bucket (e.g. `raw/weatherAUS.csv`)
- Everything in S3 is stored as **key-value pairs** with metadata

S3 is:
- **Durable** — 99.999999999% (11 nines) — your data won't disappear
- **Scalable** — from 1 byte to petabytes instantly
- **Serverless** — no servers to manage

---

## The 3-Zone Data Lake Pattern

This project uses a **three-zone data lake architecture**:

```
raw/      ─── Original CSV, exactly as downloaded (never modified)
staging/  ─── Cleaned Parquet files (after ETL processing)
analytics/ ── Partitioned, query-optimised Parquet (ready for Athena)
scripts/  ─── Athena query results and ETL scripts
```

Each zone is a folder (prefix) inside the same S3 bucket.

---

## Step 1: Navigate to S3 in the AWS Console

1. **Log into** the [AWS Console](https://console.aws.amazon.com)
2. **Make sure** you're in the **Sydney (ap-southeast-2)** region (top-right corner)
3. In the **"Find Services"** search bar at the top, type **"S3"**
4. Click on **"S3"** (the first result)

---

## Step 2: Create a Bucket

1. Click the **orange "Create bucket"** button

### Bucket configuration:

**Bucket name:** `aws-weather-data-lake-YOURNAME-RANDOM`
- Must be **globally unique** across all AWS accounts
- I used: `aws-weather-data-lake-abdo-2024`
- Pick your own: `aws-weather-data-lake-YOURNAME-1234`
- Lowercase only, no spaces, no underscores
- Example: `aws-weather-data-lake-sarah-8472`

**AWS Region:** `ap-southeast-2 (Sydney)`
- Make sure this matches your selected region

**Object Ownership:**
- Select **"ACLs disabled"** (recommended)
- Check **"Bucket owner enforced"**

**Block Public Access settings:**
- Check **ALL FOUR boxes** (this is the default and safest setting)
- This means: **no one can access your bucket publicly**
- The warning at the bottom will say: "Blocking all public access... this bucket and objects may not be accessible from the internet" — that's exactly what we want

**Bucket Versioning:**
- Leave as **"Disable"** (we don't need version history for this project)

**Default encryption:**
- Select **"Disable"** or leave default (SSE-S3 is fine)
- We don't need server-side encryption for this demo

**Advanced settings:**
- Leave everything as default
- Click the **orange "Create bucket"** button at the bottom

**Expected result:** You'll see a green banner: "Successfully created bucket"

---

## Common Mistakes When Creating Buckets

| Mistake | Fix |
|---------|-----|
| Bucket name already taken | Add more random characters at the end |
| Wrong region selected | Delete bucket, reselect region, create again |
| Spaces or capital letters in name | Lowercase only, use hyphens |
| Forgot to note bucket name | Open S3, you'll see all your buckets listed |

---

## Step 3: Create the 4 Folder Structure

After creating the bucket, you'll be on the bucket page.

1. Click **"Create folder"** (inside your new bucket)

**Create folder #1 — raw**
- Folder name: `raw/`
- Leave encryption settings as default
- Click **"Create folder"**

**Create folder #2 — staging**
- Folder name: `staging/`
- Click **"Create folder"**

**Create folder #3 — analytics**
- Folder name: `analytics/`
- Click **"Create folder"**

**Create folder #4 — scripts**
- Folder name: `scripts/`
- Click **"Create folder"**

**Expected result:** You'll see four folders listed in your bucket: `raw/`, `staging/`, `analytics/`, `scripts/`

---

## Step 4: Download and Upload the Kaggle CSV

### Download from Kaggle (if you haven't already)
1. Go to [https://www.kaggle.com/datasets/jsphyg/weather-dataset-rattle-package](https://www.kaggle.com/datasets/jsphyg/weather-dataset-rattle-package)
2. Click **"Download"**
3. Unzip the file — you'll see `weatherAUS.csv`

### Upload to S3 raw/ folder
1. Back in your S3 bucket, click on the **`raw/`** folder to open it
2. Click the **"Upload"** button (orange)
3. On the upload page:
   - Click **"Add files"**
   - Select `weatherAUS.csv` from your computer
   - Scroll down to **"Destination"** — it should show `s3://your-bucket-name/raw/`
4. Click the **"Upload"** button at the bottom
5. Wait for the upload to complete (the file is ~30 MB, a few seconds)

**Expected result:** Green banner: "Upload succeeded". You'll see `weatherAUS.csv` inside the `raw/` folder.

---

## Step 5: Verify the Upload

1. Click on `weatherAUS.csv` in the `raw/` folder
2. In the object overview page, check:
   - **Size:** Should be around 27-30 MB
   - **Type:** csv
   - **Last modified:** Just now
3. Click the **"Object actions"** dropdown → **"Query with S3 Select"**
   - This opens an S3 Select query window (a preview)
   - Click **"Run SQL query"** with the default `SELECT * FROM s3object LIMIT 10`
   - You should see the first 10 rows of weather data
   - This confirms the CSV is valid and accessible

**Alternative verification:**
1. Go to the bucket root
2. Click the **"Properties"** tab of your bucket
3. Look at **"Total objects"** — should show 4 (the four folders)
4. Look at **"Buckets size"** — should show ~30 MB

---

## S3 Folder Structure Summary

After completing this step, your bucket looks like this:

```
aws-weather-data-lake-{yourname}-{random}/
├── raw/
│   └── weatherAUS.csv          ← Uploaded Kaggle data
├── staging/                      ← Empty for now (ETL output goes here)
├── analytics/                    ← Empty for now (partitioned output goes here)
└── scripts/                      ← Empty for now
```

---

## Why Block Public Access?

You might wonder: "Why block public access if I want to query the data?"

You query the data through **Athena** (which uses Glue Data Catalog), not directly from S3. Athena has proper IAM authentication. S3 is just storage — the access goes through authorised AWS services.

Blocking public access means:
- Your bucket isn't accidentally exposed
- No one can guess your bucket URL and download your data
- AWS security best practice

---

## What You've Learned

✅ What S3 is and how buckets work
✅ Created an S3 bucket with proper naming
✅ Set up a 3-zone data lake folder structure
✅ Uploaded the weather CSV to the raw zone
✅ Verified the upload works

---

## Next Step

➡️ **[02-iam-roles.md](02-iam-roles.md)** — Creating IAM roles so AWS services can talk to each other
