# 08 — Cleanup: Deleting Everything to Avoid Charges

## Why Cleanup?

AWS charges for resources that exist, even if you're not using them.

After finishing this project, you should delete everything to avoid any ongoing costs. The total cost is tiny (~$0.50), but if you leave resources running for months, it adds up.

**The #1 cost risk:** S3 storage and Glue Data Catalog are cheap, but if someone accidentally sets up a production-scale resource, costs can spike. Delete everything to be safe.

---

## Step 1: Delete the S3 Bucket

S3 charges for storage. For ~30 MB, it's basically free ($0.001/month). But it's good practice to clean up.

1. **Go to S3** → **Buckets**
2. Find your bucket: `aws-weather-data-lake-{yourname}-{random}`
3. **Empty the bucket first** (you can't delete a bucket that has files):
   - Click the **checkbox** next to your bucket
   - Click **"Empty"** button
   - Type `permanently delete` in the confirmation box
   - Click **"Empty"**
4. **Delete the bucket:**
   - Click **"Delete"** button
   - Type your bucket name in the confirmation
   - Click **"Delete bucket"**

**Warning:** This is permanent. You cannot recover deleted S3 objects.

---

## Step 2: Delete Glue Resources

### Delete Crawlers:
1. **Go to AWS Glue** → **Crawlers**
2. Check the box next to `weather-raw-crawler`
3. Click **"Actions"** → **"Delete crawler"**
4. Confirm deletion
5. Repeat for `weather-analytics-crawler` (if you created it)

### Delete the ETL job:
1. **Go to AWS Glue** → **Jobs**
2. Check the box next to `weather-etl-job`
3. Click **"Actions"** → **"Delete job"**
4. Confirm

### Delete the database:
1. **Go to AWS Glue** → **Databases**
2. Select `weather_db`
3. Click **"Delete database"**
4. Confirm

### Delete tables (if database delete doesn't cascade):
1. **Go to AWS Glue** → **Tables**
2. Check all tables (`raw`, `staging`, `weather_analytics`, etc.)
3. Click **"Actions"** → **"Delete"**
4. Confirm

---

## Step 3: Delete Step Functions State Machine

1. **Go to AWS Step Functions** → **State machines**
2. Find `weather-data-lake-pipeline`
3. Click on the name to open it
4. Click **"Actions"** → **"Delete"**
5. Check the box to confirm
6. Click **"Delete"**

---

## Step 4: Delete Lake Formation Resources (if used)

1. **Go to AWS Lake Formation**
2. **Databases:** Delete any resource links you created
3. **Data lake locations:** 
   - Go to "Data lake locations"
   - Check your bucket
   - Click "Deregister"
4. **Permissions:** Go to "Permissions" → "Data lake permissions"
   - Revoke any grants you made (select → "Revoke")

---

## Step 5: Delete IAM Role

1. **Go to IAM** → **Roles**
2. Search for `glue-data-lake-role`
3. Check the box next to it
4. Click **"Delete role"**
5. Type the role name to confirm
6. Click **"Delete"**

**Note:** If you plan to run this project again, you can keep the role. It costs nothing to have IAM roles sitting around.

---

## Step 6: Verify Everything is Gone

### Quick checklist:

| Resource | Status | How to verify |
|----------|--------|---------------|
| S3 bucket | ✅ Deleted | S3 → Buckets — not listed |
| Glue Crawlers | ✅ Deleted | Glue → Crawlers — empty |
| Glue Job | ✅ Deleted | Glue → Jobs — empty |
| Glue Database | ✅ Deleted | Glue → Databases — no `weather_db` |
| Step Functions | ✅ Deleted | Step Functions → State machines — empty |
| Lake Formation | ✅ Deregistered | Lake Formation → Data lake locations — empty |
| IAM Role | ✅ Deleted | IAM → Roles — no `glue-data-lake-role` |

---

## What Happens If You Don't Delete Things

| Resource | Monthly cost if left running |
|----------|------------------------------|
| S3 bucket (30 MB) | ~$0.001 |
| Glue Data Catalog (1 DB, 3 tables) | Free |
| Glue Crawler (idle) | Free (only pay when running) |
| Glue ETL Job (not running) | Free (only pay when running) |
| Step Functions | Free (only pay for transitions) |
| Lake Formation | $0.001 per table per month |
| IAM Role | Free |

**Total if left idle:** ~$0.01/month — effectively nothing.

**BUT** the risk is not in leaving things idle. The risk is:
- Someone accidentally runs the Glue ETL job 100 times → ~$44
- Someone sets up a large crawler on a big dataset → dollars per hour
- Someone uses the IAM role for something expensive

**Bottom line:** Delete if you're done. Keep if you plan to revisit within a week.

---

## How to Avoid Surprise Charges (General AWS Advice)

### Set a billing alarm:
1. **AWS Console** → Click your account name (top-right)
2. **Billing Dashboard** → **Budgets** → **Create budget**
3. Type: **"Cost budget"**
4. Name: `$1 monthly budget`
5. Amount: **$1**
6. Email alerts: **Send to your email**
7. Click **"Create"**

### Use the AWS Free Tier dashboard:
- Go to: AWS Console → Billing → Free Tier
- Check your Free Tier usage monthly

### Avoid these common cost traps:
- **Don't** leave EC2 instances running (this project doesn't use any)
- **Don't** upload terabytes of data to S3
- **Don't** run Glue ETL on large datasets without checking costs first
- **Don't** create resources in the wrong region (US East is cheapest, but still)

---

## Final Summary

### What you built:

```
Kaggle CSV ──▶ S3 Raw ──▶ Glue Crawler ──▶ Glue ETL ──▶ S3 Analytics ──▶ Athena SQL
                              │                              │
                              └── Step Functions orchestrates everything
```

### What you learned:

| Walkthrough | Skill |
|-------------|-------|
| 00 — Prerequisites | AWS account setup, IAM basics, cost awareness |
| 01 — S3 Setup | Creating buckets, 3-zone architecture, uploading data |
| 02 — IAM Roles | Creating roles, policies, trust relationships |
| 03 — Glue Catalog | Crawlers, schema discovery, Data Catalog |
| 04 — Glue ETL | PySpark script, Parquet conversion, partitioning |
| 05 — Athena Queries | SQL on data lake, partition pruning |
| 06 — Step Functions | State machines, orchestration, polling loops |
| 07 — Lake Formation | Governance, permissions, resource links |
| 08 — Cleanup | Deleting resources, cost avoidance |

### Total cost: ~$0.50 - $1.00

### Total time: ~1-2 hours

---

## Well done! You've built a production-grade serverless data lake on AWS.

### What next?

- **Add more data:** Upload new CSVs to raw/ and re-run the pipeline
- **Add visualisation:** Connect Athena to Amazon QuickSight for dashboards
- **Add CI/CD:** Use AWS CodePipeline to deploy changes automatically
- **Add monitoring:** Set up CloudWatch alarms for job failures
- **Add more transformations:** Extend the PySpark script
- **Connect to ML:** Use SageMaker to train a rainfall prediction model
