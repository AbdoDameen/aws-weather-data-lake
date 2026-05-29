-- ============================================================================
-- ANALYTICAL QUERIES — Australian Weather Data Lake
-- These queries produce insights from the analytics zone (partitioned Parquet).
-- They assume the table is named 'weather_analytics' in the 'weather_db'
-- database and is partitioned by (year, month).
-- ============================================================================

-- 1. Average rainfall by location (top 10 wettest)
SELECT Location, ROUND(AVG(Rainfall), 2) AS avg_rainfall_mm
FROM weather_db.weather_analytics
GROUP BY Location
ORDER BY avg_rainfall_mm DESC
LIMIT 10;

-- 2. Hottest locations by average max temperature
SELECT Location, ROUND(AVG(MaxTemp), 2) AS avg_max_temp_c
FROM weather_db.weather_analytics
GROUP BY Location
ORDER BY avg_max_temp_c DESC
LIMIT 10;

-- 3. Coldest locations by average min temperature
SELECT Location, ROUND(AVG(MinTemp), 2) AS avg_min_temp_c
FROM weather_db.weather_analytics
GROUP BY Location
ORDER BY avg_min_temp_c ASC
LIMIT 10;

-- 4. Monthly rainfall trend for Sydney (using partition columns)
SELECT year, month, ROUND(AVG(Rainfall), 2) AS avg_rainfall_mm
FROM weather_db.weather_analytics
WHERE Location = 'Sydney'
GROUP BY year, month
ORDER BY year, month;

-- 5. Days with rain tomorrow prediction analysis
SELECT
  Location,
  COUNT(*) AS total_days,
  SUM(RainTomorrow) AS rainy_days_predicted,
  ROUND(100.0 * SUM(RainTomorrow) / COUNT(*), 1) AS pct_rain_tomorrow
FROM weather_db.weather_analytics
GROUP BY Location
ORDER BY pct_rain_tomorrow DESC
LIMIT 10;

-- 6. Correlation between humidity at 9am and rainfall
SELECT
  CASE
    WHEN Humidity9am < 30 THEN 'Low (<30%)'
    WHEN Humidity9am BETWEEN 30 AND 60 THEN 'Medium (30-60%)'
    WHEN Humidity9am BETWEEN 60 AND 80 THEN 'High (60-80%)'
    ELSE 'Very High (>80%)'
  END AS humidity_bucket,
  COUNT(*) AS days,
  ROUND(AVG(Rainfall), 2) AS avg_rainfall_mm,
  ROUND(100.0 * SUM(RainTomorrow) / COUNT(*), 1) AS pct_rain_next_day
FROM weather_db.weather_analytics
GROUP BY 1
ORDER BY avg_rainfall_mm DESC;

-- 7. Temperature swing (max - min) by location
SELECT
  Location,
  ROUND(AVG(MaxTemp - MinTemp), 2) AS avg_temp_swing_c,
  ROUND(MAX(MaxTemp - MinTemp), 2) AS max_temp_swing_c
FROM weather_db.weather_analytics
GROUP BY Location
ORDER BY avg_temp_swing_c DESC
LIMIT 10;

-- 8. Most common wind directions when it rains
SELECT
  WindGustDir,
  COUNT(*) AS rainy_days,
  ROUND(AVG(Rainfall), 2) AS avg_rainfall_mm
FROM weather_db.weather_analytics
WHERE Rainfall > 0 AND WindGustDir IS NOT NULL
GROUP BY WindGustDir
ORDER BY rainy_days DESC;

-- 9. Year-over-year rainfall comparison (using partition pruning)
SELECT
  year,
  Location,
  ROUND(AVG(Rainfall), 2) AS avg_rainfall_mm,
  ROUND(SUM(Rainfall), 2) AS total_rainfall_mm
FROM weather_db.weather_analytics
WHERE year IN (2015, 2016, 2017)
GROUP BY year, Location
ORDER BY Location, year;

-- 10. Days with extreme conditions (very hot + rain)
SELECT
  Date, Location, MaxTemp, Rainfall
FROM weather_db.weather_analytics
WHERE MaxTemp > 40 AND Rainfall > 0
ORDER BY MaxTemp DESC
LIMIT 20;

-- 11. Running 7-day average rainfall for Melbourne (using window function)
SELECT
  Date,
  Location,
  Rainfall,
  ROUND(AVG(Rainfall) OVER (
    PARTITION BY Location
    ORDER BY Date
    ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
  ), 2) AS rolling_7day_avg_rain
FROM weather_db.weather_analytics
WHERE Location = 'Melbourne'
ORDER BY Date
LIMIT 30;

-- 12. Summary statistics for analytics zone
SELECT
  Location,
  COUNT(*) AS total_records,
  ROUND(AVG(MinTemp), 2) AS avg_min,
  ROUND(AVG(MaxTemp), 2) AS avg_max,
  ROUND(AVG(Rainfall), 2) AS avg_rain,
  ROUND(AVG(Humidity9am), 2) AS avg_humidity_9am,
  ROUND(AVG(Humidity3pm), 2) AS avg_humidity_3pm,
  ROUND(AVG(Pressure9am), 2) AS avg_pressure_9am,
  ROUND(AVG(Pressure3pm), 2) AS avg_pressure_3pm
FROM weather_db.weather_analytics
WHERE year = 2016
GROUP BY Location
ORDER BY Location;
