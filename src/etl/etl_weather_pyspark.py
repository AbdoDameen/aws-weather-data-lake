import sys
from awsglue.transforms import *
from awsglue.utils import getResolvedOptions
from pyspark.context import SparkContext
from awsglue.context import GlueContext
from awsglue.job import Job
from pyspark.sql.functions import (
    col, when, trim, initcap, to_date, year, month, dayofmonth, lit
)
from pyspark.sql.types import DateType

# ── Initialise ──────────────────────────────────────────────────────────────
args = getResolvedOptions(sys.argv, [
    'JOB_NAME',
    'S3_INPUT_PATH',
    'S3_STAGING_PATH',
    'S3_ANALYTICS_PATH'
])

sc = SparkContext()
glueContext = GlueContext(sc)
spark = glueContext.spark_session
job = Job(glueContext)
job.init(args['JOB_NAME'], args)

# ── Configuration ───────────────────────────────────────────────────────────
INPUT_PATH      = args['S3_INPUT_PATH']      # s3://bucket/raw/
STAGING_PATH    = args['S3_STAGING_PATH']    # s3://bucket/staging/
ANALYTICS_PATH  = args['S3_ANALYTICS_PATH']  # s3://bucket/analytics/

# ── Step 1: Read Raw CSV ────────────────────────────────────────────────────
print("📥 Reading raw CSV from:", INPUT_PATH)

raw_df = (
    spark.read
    .option("header", "true")
    .option("inferSchema", "true")
    .option("mode", "PERMISSIVE")
    .csv(INPUT_PATH)
)

print(f"   → {raw_df.count():,} rows loaded")
print(f"   → {len(raw_df.columns)} columns detected")

# ── Step 2: Clean & Transform ───────────────────────────────────────────────
print("🧹 Cleaning and transforming data...")

clean_df = (
    raw_df
    # Parse date column
    .withColumn("Date", to_date(col("Date"), "yyyy-MM-dd"))

    # Drop rows where critical columns are null
    .dropna(subset=[
        "Date", "Location", "MinTemp", "MaxTemp",
        "Rainfall", "RainToday", "RainTomorrow"
    ])

    # Standardise text fields
    .withColumn("Location", trim(initcap(col("Location"))))
    .withColumn("WindGustDir", trim(initcap(col("WindGustDir"))))

    # Convert Yes/No to boolean integers
    .withColumn("RainToday_int",
        when(col("RainToday") == "Yes", 1).otherwise(0))
    .withColumn("RainTomorrow_int",
        when(col("RainTomorrow") == "Yes", 1).otherwise(0))

    # Extract date parts for partitioning
    .withColumn("year", year(col("Date")))
    .withColumn("month", month(col("Date")))
    .withColumn("day", dayofmonth(col("Date")))

    # Drop original Yes/No string columns (replaced by int versions)
    .drop("RainToday", "RainTomorrow")
    .withColumnRenamed("RainToday_int", "RainToday")
    .withColumnRenamed("RainTomorrow_int", "RainTomorrow")
)

print(f"   → {clean_df.count():,} rows after cleaning")

# ── Step 3: Write to Staging (Parquet) ──────────────────────────────────────
print("💾 Writing staging Parquet to:", STAGING_PATH)

clean_df.write \
    .mode("overwrite") \
    .format("parquet") \
    .save(STAGING_PATH)

print("   ✅ Staging write complete")

# ── Step 4: Write to Analytics (Partitioned Parquet) ────────────────────────
print("📊 Writing analytics Parquet (partitioned) to:", ANALYTICS_PATH)

clean_df.write \
    .mode("overwrite") \
    .partitionBy("year", "month") \
    .format("parquet") \
    .option("compression", "snappy") \
    .save(ANALYTICS_PATH)

print("   ✅ Analytics write complete")

# ── Step 5: Print Summary ───────────────────────────────────────────────────
print("\n✅ ETL Job Complete!")
print(f"   Input rows:  {raw_df.count():,}")
print(f"   Clean rows:  {clean_df.count():,}")
print(f"   Output:      {STAGING_PATH}")
print(f"   Partitioned: {ANALYTICS_PATH}")
print(f"   Partitions:  year / month")

# ── Done ────────────────────────────────────────────────────────────────────
job.commit()
