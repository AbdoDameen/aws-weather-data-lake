# 02 — IAM Roles: Giving AWS Services Permission

## What is IAM?

IAM = Identity and Access Management. It's the security system for your AWS account.

Think of IAM like a building's security system:
- **Users** are people with keycards (you, your colleagues)
- **Groups** are departments (Engineering, Finance)
- **Roles** are temporary badges for contractors (you know what they need, no more)
- **Policies** are the rules on each badge ("Access to 3rd floor only, 9-5 weekdays")

For this project, we need to create a **Role** — not a User. A role is assumed by an AWS service (like Glue) so it can do things on your behalf (like read from S3).

---

## Why Do We Need an IAM Role?

AWS services don't automatically have permission to access each other. By default:
- Glue **cannot** read from S3
- Glue **cannot** write to CloudWatch Logs
- Step Functions **cannot** start Glue jobs

Each service needs an IAM role that grants explicit permissions. We'll create one role called `glue-data-lake-role` that handles everything.

---

## Step 1: Navigate to IAM

1. In the AWS Console, type **"IAM"** in the search bar
2. Click **"IAM"** to open the Identity and Access Management dashboard

---

## Step 2: Create the Glue Role

1. In the left sidebar, click **"Roles"**
2. Click the **"Create role"** button (blue)

### Step 2a: Select trusted entity

**Trusted entity type:** Select **"AWS service"**

**Use case — Common use cases:**
- In the dropdown, select **"Glue"**
- AWS will show: "Glue — Allows Glue to call AWS services on your behalf"
- Click **"Next"**

### Step 2b: Add permissions

You'll see a list of policies to attach. We need these three:

**Policy #1:** `AmazonS3FullAccess`
- In the search box, type "S3"
- Check the box next to **"AmazonS3FullAccess"**
- This lets Glue read/write any S3 bucket

**Policy #2:** `AWSGlueServiceRole`
- Search for "GlueServiceRole"
- Check **"AWSGlueServiceRole"**
- This is the standard Glue execution role — gives Glue access to its own resources

**Policy #3:** `CloudWatchLogsFullAccess`
- Search for "CloudWatch"
- Check **"CloudWatchLogsFullAccess"**
- This lets Glue write logs so you can debug issues

**Click "Next"**

### Step 2c: Name and Create

**Role name:** `glue-data-lake-role`
- Exact match, lowercase with hyphens

**(Optional) Description:** `IAM role for Glue ETL jobs, Crawlers, and Step Functions in the weather data lake project`

**(Optional) Tags:** You can skip this, or add:
- Key: `Project`, Value: `aws-weather-data-lake`
- Key: `Environment`, Value: `demo`

Click **"Create role"**

**Expected result:** Green banner: "Role glue-data-lake-role created". You'll see it in the roles list.

---

## Step 3: Find Your Role's ARN

ARN = Amazon Resource Name. It's a unique identifier for every AWS resource.

You'll need the ARN later when configuring Glue and Step Functions.

1. In the IAM Roles list, click on **"glue-data-lake-role"**
2. At the top of the page, you'll see the **ARN**. It looks like:
   ```
   arn:aws:iam::123456789012:role/glue-data-lake-role
   ```
3. **Copy this ARN** — save it somewhere (Notepad, a text file, etc.)

---

## Step 4: Create an Inline Policy for Crawler Permissions

The Glue Crawler needs slightly different permissions from the ETL job. We'll add an inline policy to the same role.

1. Still on the `glue-data-lake-role` page, scroll to the **"Permissions"** tab
2. Click the **"Add permissions"** dropdown → **"Create inline policy"**

### Policy editor:
1. Click the **"JSON"** tab (not Visual)
2. Paste this exact JSON:

```json
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Action": [
                "glue:StartCrawler",
                "glue:GetCrawler",
                "glue:StopCrawler",
                "glue:GetCrawlerMetrics",
                "glue:BatchCreatePartition",
                "glue:CreatePartition",
                "glue:UpdatePartition",
                "glue:GetPartition",
                "glue:GetPartitions"
            ],
            "Resource": "*"
        },
        {
            "Effect": "Allow",
            "Action": [
                "s3:PutObject",
                "s3:GetObject",
                "s3:ListBucket"
            ],
            "Resource": [
                "arn:aws:s3:::aws-weather-data-lake-*",
                "arn:aws:s3:::aws-weather-data-lake-*/*"
            ]
        }
    ]
}
```

3. Click **"Next"**
4. **Policy name:** `glue-crawler-inline-policy`
5. Click **"Create policy"**

---

## Step 5: Verify the Role Configuration

After creating the inline policy, your role should have **4 attached policies**:

1. **AmazonS3FullAccess** — AWS managed
2. **AWSGlueServiceRole** — AWS managed
3. **CloudWatchLogsFullAccess** — AWS managed
4. **glue-crawler-inline-policy** — Inline (custom)

You can see them all on the role's **"Permissions"** tab.

---

## Step 6: Understanding the Trust Policy

A role also has a **trust policy** — it defines WHO can assume the role.

1. On the `glue-data-lake-role` page, click the **"Trust relationships"** tab
2. You'll see something like:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": "glue.amazonaws.com"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
```

This says: "The Glue service is allowed to assume this role." We'll modify this later to also allow Step Functions to assume it.

---

## Step 7: Update Trust Policy for Step Functions

Step Functions also needs to assume this role to start Glue crawlers and ETL jobs.

1. Click **"Edit trust policy"** (in the Trust relationships tab)
2. Replace the policy with:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": [
          "glue.amazonaws.com",
          "states.amazonaws.com"
        ]
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
```

3. Click **"Update policy"**

Now both Glue and Step Functions can use this role.

---

## Why These Specific Permissions?

| Permission | Why we need it |
|------------|----------------|
| `s3:GetObject` | Glue reads the CSV from S3 raw/ |
| `s3:PutObject` | Glue writes Parquet to staging/ and analytics/ |
| `s3:ListBucket` | Glue lists objects in your bucket |
| `glue:*` | Glue manages crawlers, jobs, metadata |
| `logs:*` | Glue writes debug logs to CloudWatch |
| `states.amazonaws.com` | Step Functions can assume the role |

---

## Common Mistakes

| Mistake | Fix |
|---------|-----|
| Forgot to add Step Functions to trust policy | Step Functions execution will fail with "Access Denied" — edit trust policy |
| Named the role differently | Rename or recreate. The walkthrough assumes `glue-data-lake-role` |
| Attached too many policies | Remove unnecessary ones. We only need the 4 listed |
| Policy JSON has a typo | The AWS policy validator will catch this — look at the error message |

---

## What You've Learned

✅ What IAM roles are and why they're needed
✅ Created `glue-data-lake-role` with 3 managed policies
✅ Added an inline policy for crawler permissions
✅ Updated the trust policy to include Step Functions
✅ Found and saved the role ARN

---

## Next Step

➡️ **[03-glue-catalog.md](03-glue-catalog.md)** — Setting up the Glue Data Catalog and running your first crawler
