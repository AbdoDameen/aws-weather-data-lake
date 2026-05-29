# 07 — Lake Formation: Data Lake Governance

## What is AWS Lake Formation?

Lake Formation is a **data lake governance service**. Think of it as a security gate for your data lake — it controls who can access which data and what they can do with it.

Without Lake Formation:
- Any IAM user with S3 permissions can read any file
- Any IAM user with Glue permissions can query any table

With Lake Formation:
- You define **fine-grained permissions** per table, per column, per user
- S3 access is managed through Lake Formation (not directly)
- You can restrict access to specific columns (e.g. hide salary data)

**Note:** Lake Formation is optional for this project. The IAM role approach works fine for a demo. Lake Formation adds an extra layer of security for production data lakes.

---

## Step 1: Navigate to Lake Formation

1. Type **"Lake Formation"** in the AWS search bar
2. Click **"AWS Lake Formation"**

**First-time setup:**
If this is your first time using Lake Formation, you'll see a welcome page. Click **"Get started"** or **"Create data lake"**.

---

## Step 2: Register the S3 Bucket with Lake Formation

Lake Formation needs to know about your S3 bucket. This is called **registering** the location.

1. In the left sidebar, click **"Data lake locations"** (under "Register and ingest")
2. Click the **"Register location"** button

### Register location form:

**Amazon S3 path:** 
```
s3://aws-weather-data-lake-{yourname}-{random}/
```
(Your entire bucket — all zones)

**IAM role:**
- Select **"Use existing role"**
- Choose **"glue-data-lake-role"** from the dropdown

**Permission mode:**
- Select **"Lake Formation"**
- This means Lake Formation manages permissions (instead of raw IAM policies)

**Click "Register"**

**Expected result:** Your bucket is now visible under "Data lake locations"

---

## Step 3: Create a Resource Link

A resource link is like a database shortcut — you can create a friendly name for your data.

1. In the left sidebar, click **"Databases"**
2. Click the **"Create database"** button
3. Select **"Resource link"**

**Database name:** `weather_data_lake_shortcut`
(Just an alias — not the actual database)

**Resource type:** Select **"Catalog table"** or **"Database"**

**Target database:** Select **"weather_db"**

**Click "Create"**

**Why create a resource link?**
- Lets you share data with other teams without giving them direct access
- The link points to the same data, but permissions are managed separately

---

## Step 4: Grant Permissions

Lake Formation uses **LF-Tags** or **Named Resources** for permissions.

### Option A: Grant access to the database

1. In the left sidebar, click **"Databases"**
2. Check the box next to **`weather_db`**
3. Click **"Actions"** → **"Grant"**

**Principals:**
- Select **"IAM users and roles"**
- Search for and select **`glue-data-lake-role`**

**LF-Tags or catalog resources:**
- Select **"Named Data Catalog resources"**
- Make sure **"Databases"** is selected for `weather_db`

**Database permissions:**
- Check **"Describe"**
- Check **"Create table"** (allows Glue to create tables when crawling)

**Click "Grant"**

### Option B: Grant access to specific tables

1. In the left sidebar, click **"Tables"**
2. Check the boxes next to the tables you want to share (e.g. `raw`, `weather_analytics`)
3. Click **"Actions"** → **"Grant"**

**Principals:** Select `<your IAM user>` (the user you log in as)

**Table permissions:**
- **"Select"** — allows SELECT queries
- **"Describe"** — allows DESCRIBE TABLE

**Data permissions:**
- **"Select permission"** with column-level control (if needed)
- You can grant access to ALL columns or specific columns

**Click "Grant"**

---

## Understanding Lake Formation Permissions

### Permission hierarchy:

```
Database level:
  ├─ Describe (can see the database exists)
  └─ Create table (can create new tables in the DB)

Table level:
  ├─ Describe (can see table schema)
  ├─ Select (can query the table)
  ├─ Insert (can add data)
  ├─ Alter (can change table schema)
  └─ Drop (can delete the table)

Column level:
  └─ Select on specific columns (e.g. can see Location but not Rainfall)
```

### How Lake Formation integrates with Athena

When you query in Athena:
1. Athena checks Lake Formation for table permissions
2. Lake Formation verifies you have "Select" permission on the table
3. If allowed, Athena queries the data in S3
4. If denied, Athena returns "Access Denied"

This works **regardless of raw S3 permissions**. Even if someone has `s3:GetObject` on the bucket, Lake Formation can still deny access at the table level.

---

## Common Mistakes

| Mistake | Fix |
|---------|-----|
| "Access Denied" in Athena after enabling Lake Formation | You need to grant SELECT permission on the table to your IAM user |
| "Location already registered" error | Go to "Data lake locations" and check if your bucket is already there |
| Glue Crawler can't create tables | Grant "Create table" permission on the database to the crawler's IAM role |

---

## Is Lake Formation Required?

**No.** This project works perfectly fine without Lake Formation. The IAM role (`glue-data-lake-role`) handles all the permissions we need.

**When to use Lake Formation:**
- **Multi-team environments** — different teams need different access
- **Compliance requirements** — GDPR, HIPAA, SOC2
- **Column-level security** — hiding sensitive columns
- **Fine-grained auditing** — who queried what tables

**For this demo project:** You can skip Lake Formation entirely and everything will still work. If you want to learn it, follow the steps above.

---

## What You've Learned

✅ Registered an S3 bucket with Lake Formation
✅ Created a resource link (database shortcut)
✅ Granted database and table permissions
✅ Understood the permission hierarchy
✅ Learned when to use Lake Formation vs simple IAM roles

---

## Next Step

➡️ **[08-cleanup.md](08-cleanup.md)** — Deleting everything to avoid ongoing charges
