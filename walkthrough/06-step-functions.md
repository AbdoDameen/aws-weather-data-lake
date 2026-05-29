# 06 — Step Functions: Automating the Pipeline

## What is AWS Step Functions?

Step Functions is a **serverless orchestrator**. Think of it like a conductor for an orchestra — it tells each musician (AWS service) when to play, how long, and what to do if something goes wrong.

You define a **state machine** — a JSON document that describes each step, transitions, error handling, and timing. Step Functions executes the steps in order.

**Why use it?**
- Instead of manually running Crawler → wait → ETL → wait → Crawler → wait → Query
- You click **"Execute"** once and Step Functions handles the rest

---

## The State Machine Flow

Our state machine does this:

```
1. Run Raw Crawler    → Crawls raw/ folder in S3
       ↓ (wait + check)
2. Run ETL Job        → Transforms CSV → Parquet
       ↓ (auto-wait)
3. Run Analytics      → Crawls analytics/ folder
   Crawler
       ↓ (wait + check)
4. Pipeline Complete  → All done!
```

If any step fails, it goes to a **Fail** state with an error message.

---

## Step 1: Navigate to Step Functions

1. Type **"Step Functions"** in the AWS search bar
2. Click **"AWS Step Functions"**
3. If you see a welcome screen, click **"Get started"**

---

## Step 2: Create the State Machine

1. Click the **"Create state machine"** button (orange)

### Step 2a: Choose template

- Select **"Write your workflow in code"**
- This gives you a JSON editor

### Step 2b: Choose type

- Select **"Standard"** (not Express)
- Standard is designed for long-running workflows (our pipeline takes ~10 minutes)
- Express is for high-volume, short events (millions per day)

### Step 2c: Paste the JSON

1. Delete the default code in the editor
2. Paste the contents of `src/step-functions/state-machine.json`
3. **IMPORTANT:** Replace `{name}` and `{random}` placeholders with your actual bucket name
   - Search for `aws-weather-data-lake-{name}-{random}` in the JSON
   - Replace with your actual bucket name (e.g. `aws-weather-data-lake-sarah-8472`)
   - Do this in **ALL** occurrences

### Step 2d: Visual workflow

After pasting, click the **"Visual workflow"** toggle at the top. You'll see a graph of all states:

```
[RunRawCrawler] → [WaitForRawCrawler] → [CheckRawCrawlerStatus]
                                             ↓
                                    {Ready?} → No → [Wait...] (loop)
                                             ↓
                                           Yes
                                             ↓
                                      [RunETLJob]
                                             ↓
                                  [RunAnalyticsCrawler]
                                             ↓
                                  [WaitForAnalyticsCrawler]
                                             ↓
                                  [CheckAnalyticsCrawlerStatus]
                                             ↓
                                    {Ready?} → No → [Wait...] (loop)
                                             ↓
                                           Yes
                                             ↓
                                  [PipelineComplete]
```

---

## Step 3: Configure the State Machine

### State machine name:
- **Name:** `weather-data-lake-pipeline`

### Permissions:
- Select **"Choose an existing role from my account"**
- Select **`glue-data-lake-role`** from the dropdown

### Additional configuration:
- **Execution role ARN:** Should auto-populate with the ARN of `glue-data-lake-role`
- **Logging level:** Select **"ALL"** (helps with debugging)
- **Maximum execution time:** Leave as default (1 year — won't come close to that)

### Click "Next" → **"Create state machine"**

**Expected result:** Green banner: "State machine weather-data-lake-pipeline created successfully"

---

## Step 4: Understanding the State Machine JSON

Let me break down each state:

### State 1: RunRawCrawler
```json
"RunRawCrawler": {
  "Type": "Task",
  "Resource": "arn:aws:states:::glue:startCrawler",
  "Parameters": { "Name": "weather-raw-crawler" },
  "Next": "WaitForRawCrawler"
}
```
- Calls Glue's `startCrawler` API
- Tells it to start the `weather-raw-crawler` we created
- If it fails, goes to "CrawlFailed"

### State 2 & 3: Wait + Check (Polling Loop)
```json
"WaitForRawCrawler": {
  "Type": "Wait",
  "Seconds": 30,
  "Next": "CheckRawCrawlerStatus"
},
"CheckRawCrawlerStatus": {
  "Type": "Task",
  "Resource": "arn:aws:states:::glue:getCrawler",
  ...
}
```
- Waits 30 seconds to let the crawler start
- Checks the crawler status via `getCrawler`
- If `State == "READY"`: proceeds to next step
- Otherwise: loops back to wait another 30 seconds

This is called a **polling loop** — check every 30 seconds until done.

### State 4: RunETLJob
```json
"RunETLJob": {
  "Type": "Task",
  "Resource": "arn:aws:states:::glue:startJobRun.sync",
  ...
}
```
- Calls Glue's `startJobRun` API
- Note: `.sync` at the end — this tells Step Functions to **wait until the job completes**
- Passes the S3 paths as arguments to the ETL script

### State 5-7: Analytics Crawler
Same pattern as the raw crawler — start, wait, check, loop.

### State 8: PipelineComplete
```json
"PipelineComplete": { "Type": "Succeed" }
```
- Terminal state — marks the execution as successful

---

## Step 5: Execute the State Machine

1. On the state machine page, click **"Start execution"** (orange button)
2. **Execution ID:** Leave the default (auto-generated UUID)
3. **Input (optional):** Leave blank (our state machine doesn't need input — all parameters are hardcoded)
4. Click **"Start execution"**

**What happens now:**
- Step Functions starts executing the state machine
- You'll see the **Execution** page with a visual progress graph
- Each state highlights as it executes:
  - **Blue** = running
  - **Green** = succeeded
  - **Red** = failed

---

## Step 6: Monitor the Execution

1. On the Execution page, you'll see the **visual workflow** updating in real-time
2. Click on any state to see:
   - **Input** — what data the state received
   - **Output** — what data the state produced
   - **Timeline** — how long each state took

### Typical timings:
| State | Duration |
|-------|----------|
| RunRawCrawler | ~2 seconds |
| Polling loop | ~1-2 minutes |
| RunETLJob | ~5-10 minutes |
| RunAnalyticsCrawler | ~2 seconds |
| Analytics polling | ~30-60 seconds |
| **Total** | **~8-15 minutes** |

---

## Step 7: What Each State Does

| State | AWS API Called | What Happens |
|-------|---------------|--------------|
| RunRawCrawler | `glue:StartCrawler` | Starts the raw data crawler |
| WaitForRawCrawler | (built-in wait) | Pauses 30 seconds |
| CheckRawCrawlerStatus | `glue:GetCrawler` | Checks if crawler finished |
| RunETLJob | `glue:StartJobRun.sync` | Runs the PySpark ETL job |
| RunAnalyticsCrawler | `glue:StartCrawler` | Starts analytics zone crawler |
| WaitForAnalyticsCrawler | (built-in wait) | Pauses 30 seconds |
| CheckAnalyticsCrawlerStatus | `glue:GetCrawler` | Checks if crawler finished |
| PipelineComplete | `succeed` | Marks execution successful |

---

## Error Handling

If any step fails:

### Glue Crawler fails
- Goes to **CrawlFailed** state
- Reason: "Crawler failed or encountered an error"
- Fix: Check the Crawler's CloudWatch logs

### Glue ETL job fails
- Goes to **ETLFailed** state
- Reason: "Glue ETL job failed"
- Fix: Check the job's CloudWatch logs (Step 4 in the ETL walkthrough)

### Retry logic
For production, you'd add retry logic:
```json
"Retry": [
  {
    "ErrorEquals": ["States.ALL"],
    "IntervalSeconds": 10,
    "MaxAttempts": 3,
    "BackoffRate": 2.0
  }
]
```
For now, a simple fail gives a clean error message.

---

## Troubleshooting

### Execution fails immediately — "Access Denied"
- The IAM role doesn't have permission for Step Functions to start Glue jobs
- Go back to Step 02 and add `states.amazonaws.com` to the trust policy
- Also ensure the role has `glue:StartCrawler`, `glue:GetCrawler`, `glue:StartJobRun` permissions

### Execution hangs on "RunETLJob"
- The Glue ETL job is running — this is normal
- Check the ETL job's run status in Glue Console
- If it's been running for >30 minutes, check CloudWatch logs for errors

### "Crawler Not Found" error
- The crawler name in the state machine JSON doesn't match the actual crawler name
- Check spelling — it's case-sensitive
- Verify the crawler was created in the same region

### State machine input JSON has placeholder text
- You forgot to replace `{name}` and `{random}` with your actual bucket name
- Edit the state machine → replace with your real bucket name

---

## What You've Learned

✅ What Step Functions is and why we use it for orchestration
✅ Created a state machine from the ASL JSON file
✅ Understood each state's purpose (Crawl → ETL → Crawl)
✅ Learned about polling loops and the `.sync` pattern
✅ Executed the pipeline end-to-end
✅ Monitored execution in real-time with the visual workflow

---

## Next Step

➡️ **[07-lake-formation.md](07-lake-formation.md)** — Setting up Lake Formation for data lake governance
