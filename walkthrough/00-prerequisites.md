# 00 — Prerequisites

## What is AWS?

AWS (Amazon Web Services) is a cloud computing platform. Think of it as a giant data centre you can rent by the minute. Instead of buying physical servers, you spin up virtual ones with a few clicks.

For this project, you'll use:
- **S3** — storage (like Google Drive for developers)
- **Glue** — data processing (cleaning and transforming data)
- **Athena** — querying (running SQL on your data)
- **Step Functions** — orchestration (making services talk to each other)
- **Lake Formation** — security (controlling who sees what)

You do NOT need to know how to manage servers. Everything here is **serverless** — AWS handles the infrastructure.

---

## What is an AWS Account?

An AWS account is your identity on AWS. It has:
- A **root user** (the email you sign up with — full access, use sparingly)
- **IAM users** (people or services you create inside the account — use these day-to-day)
- A **billing method** (credit card)

---

## How to Create an AWS Account

1. Go to [https://aws.amazon.com](https://aws.amazon.com)
2. Click the orange **"Create an AWS Account"** button
3. Enter your email address and a password
4. Choose **"Personal"** account type
5. Enter your details (name, phone number, address)
6. Enter a credit card number — AWS needs this even for the Free Tier
7. Verify your identity via SMS phone call
8. Choose the **Basic (free)** support plan

**Total time:** ~10 minutes

**You will NOT be charged** if you stick to Free Tier services (which this project does).

---

## IAM Basics Explained Simply

**IAM** = Identity and Access Management. It's the security guard for your AWS account.

### Key concepts:

**User** — A person who logs into AWS (you, your colleague). Has a username, password, and access keys.

**Group** — A collection of users. Put users in groups, then attach permissions to the group. E.g. "DataEngineers" group gets S3 access.

**Role** — Like a user, but for AWS services. A role is assumed by an AWS service (e.g. Glue) to do things on your behalf. Roles have temporary credentials — no long-term passwords.

**Policy** — A JSON document that says what is allowed or denied. E.g. `{"Effect": "Allow", "Action": "s3:GetObject", "Resource": "*"}` means "allowed to read any S3 object."

**Policy example (plain English):**
- Effect: Allow
- Action: List all buckets, Read objects, Write objects
- Resource: This specific bucket
- Who: The Glue service

### The principle of least privilege
Only give the minimum permissions needed. If Glue only needs to read from S3, don't give it S3 admin. This project follows this principle.

---

## Cost Expectations

Running this entire project from start to finish will cost approximately **$0.50 to $1.00**.

| Service | What you'll use | Approx cost |
|---------|----------------|-------------|
| S3 | Storing the CSV + Parquet files (~1 MB) | < $0.001 |
| Glue Crawler | 1-2 crawler runs (a few minutes each) | ~ $0.10 |
| Glue ETL | 1 DPU × ~10 minutes | ~ $0.44 |
| Athena | 5-10 queries | ~ $0.02 |
| Step Functions | 1-2 state machine executions | ~ $0.01 |
| **Total** | | **~ $0.50 - $1.00** |

Most of this is covered by the **AWS Free Tier** — more on that below.

---

## AWS Free Tier Explained

AWS Free Tier gives you limited free usage for the first 12 months after you create your account.

### What's free (relevant to this project):

| Service | Free Tier Limit | What we use |
|---------|----------------|-------------|
| S3 | 5 GB storage, 20,000 GET requests, 2,000 PUT requests | ~1 MB storage, single-digit requests |
| Glue Crawler | 1 million objects crawled per month | ~150K objects |
| Glue ETL | 1 million DPU-hours per month (first 10 jobs) | ~0.17 DPU-hours |
| Athena | 1 TB of data scanned per month | ~10 MB per query |
| Step Functions | 4,000 state transitions per month | ~50 transitions |

**We stay well within Free Tier limits for a single run.**

### What costs money
- Data transfer **out** of AWS to the internet
- Exceeding Free Tier limits (run the pipeline 100 times in a day)

### How to avoid surprise bills
- Follow the **cleanup guide** (walkthrough/08-cleanup.md) when you're done
- Set a **billing alarm** in AWS → Billing → Budgets → Create budget ($1 monthly)
- Delete the S3 bucket when finished — this is the #1 way to avoid charges

---

## What You'll Need

Before starting:

1. ✅ An AWS account (with credit card verified)
2. ✅ A web browser (Chrome, Firefox, Edge — all work)
3. ✅ The weatherAUS.csv dataset from Kaggle (instructions below if you don't have it)
4. ✅ About 1-2 hours total (most of that is waiting for crawlers/ETL to run)

---

## Downloading the Dataset

This project uses the Australian weather dataset from Kaggle.

**If you already have the CSV:** Great, keep it handy.

**If you don't:**
1. Go to [https://www.kaggle.com/datasets/jsphyg/weather-dataset-rattle-package](https://www.kaggle.com/datasets/jsphyg/weather-dataset-rattle-package)
2. Sign up for a free Kaggle account (if you don't have one)
3. Click the **"Download"** button
4. Unzip the downloaded file — you'll get `weatherAUS.csv`

**Alternative:** Use any CSV weather dataset you have. The pipeline will work with any structured CSV — you'll just need to adjust column names in the PySpark script.

---

## AWS Region Selection

For this project, use **ap-southeast-2 (Sydney)** — it's the closest AWS region to the Australian weather data. All services in this project are available in this region.

**How to set your region:**
1. Log into the AWS Console
2. Look at the top-right corner of the page, next to your account name
3. You'll see a region selector (e.g. "N. Virginia", "Oregon", "Sydney")
4. Click it and select **"Asia Pacific (Sydney) — ap-southeast-2"**

Always check you're in the right region before creating resources. Resources don't cross regions — an S3 bucket in Sydney is not visible in Oregon.

---

## Next Step

➡️ **[01-s3-setup.md](01-s3-setup.md)** — Creating your S3 data lake and uploading the weather data
