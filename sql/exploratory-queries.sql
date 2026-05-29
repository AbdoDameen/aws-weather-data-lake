-- ============================================================================
-- EXPLORATORY QUERIES — Australian Weather Data Lake
-- These queries help you understand the dataset: its shape, quality, and
-- basic statistical properties.
-- ============================================================================

-- 1. Preview the raw data (first 20 rows)
SELECT * FROM weather_db.raw_weather LIMIT 20;

-- 2. Count total records
SELECT COUNT(*) AS total_rows FROM weather_db.raw_weather;

-- 3. List all unique locations
SELECT DISTINCT Location FROM weather_db.raw_weather ORDER BY Location;

-- 4. Count records per location (top 10)
SELECT Location, COUNT(*) AS record_count
FROM weather_db.raw_weather
GROUP BY Location
ORDER BY record_count DESC
LIMIT 10;

-- 5. Check date range
SELECT
  MIN(Date) AS earliest_date,
  MAX(Date) AS latest_date,
  DATE_DIFF('day', MIN(Date), MAX(Date)) AS span_days
FROM weather_db.raw_weather;

-- 6. Null value analysis — how many missing values per column?
SELECT
  COUNT(*) AS total_rows,
  COUNT(MinTemp) AS min_temp_non_null,
  COUNT(*) - COUNT(MinTemp) AS min_temp_null,
  COUNT(MaxTemp) AS max_temp_non_null,
  COUNT(*) - COUNT(MaxTemp) AS max_temp_null,
  COUNT(Rainfall) AS rainfall_non_null,
  COUNT(*) - COUNT(Rainfall) AS rainfall_null,
  COUNT(WindGustSpeed) AS wind_gust_non_null,
  COUNT(*) - COUNT(WindGustSpeed) AS wind_gust_null,
  COUNT(Humidity9am) AS hum_9am_non_null,
  COUNT(*) - COUNT(Humidity9am) AS hum_9am_null,
  COUNT(Humidity3pm) AS hum_3pm_non_null,
  COUNT(*) - COUNT(Humidity3pm) AS hum_3pm_null
FROM weather_db.raw_weather;

-- 7. Distinct values for RainToday and RainTomorrow
SELECT RainToday, COUNT(*) AS count FROM weather_db.raw_weather GROUP BY RainToday;
SELECT RainTomorrow, COUNT(*) AS count FROM weather_db.raw_weather GROUP BY RainTomorrow;

-- 8. Distinct wind directions
SELECT WindGustDir, COUNT(*) AS count
FROM weather_db.raw_weather
WHERE WindGustDir IS NOT NULL
GROUP BY WindGustDir
ORDER BY count DESC;

-- 9. Basic statistics on numeric columns
SELECT
  ROUND(AVG(MinTemp), 2) AS avg_min_temp,
  ROUND(MIN(MinTemp), 2) AS min_min_temp,
  ROUND(MAX(MinTemp), 2) AS max_min_temp,
  ROUND(AVG(MaxTemp), 2) AS avg_max_temp,
  ROUND(MIN(MaxTemp), 2) AS min_max_temp,
  ROUND(MAX(MaxTemp), 2) AS max_max_temp,
  ROUND(AVG(Rainfall), 2) AS avg_rainfall,
  ROUND(MAX(Rainfall), 2) AS max_rainfall
FROM weather_db.raw_weather;

-- 10. Records with extreme rainfall
SELECT Date, Location, Rainfall
FROM weather_db.raw_weather
WHERE Rainfall > 100
ORDER BY Rainfall DESC
LIMIT 20;

-- 11. Records grouped by year
SELECT
  EXTRACT(YEAR FROM Date) AS year,
  COUNT(*) AS records
FROM weather_db.raw_weather
GROUP BY EXTRACT(YEAR FROM Date)
ORDER BY year;

-- 12. Check for duplicate records
SELECT Date, Location, COUNT(*) AS dupes
FROM weather_db.raw_weather
GROUP BY Date, Location
HAVING COUNT(*) > 1
ORDER BY dupes DESC
LIMIT 20;
