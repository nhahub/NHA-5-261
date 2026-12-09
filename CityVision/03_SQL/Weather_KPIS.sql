-- ============================================================================
-- PART 1: WEATHER & AIR QUALITY CORE BENCHMARK QUERIES
-- ============================================================================

-- 1. Air Quality Distribution, Healthy Days % & WHO Guideline Exceedance
SELECT 
    c.CityName,
    CAST(AVG(CAST(w.US_AQI_Daily_Avg AS DECIMAL(10, 2))) AS DECIMAL(10, 2)) AS Avg_US_AQI,
    MAX(w.US_AQI_Daily_Max) AS Peak_US_AQI,
    -- Feature: Percentage of Days with Healthy/Moderate Air (US_AQI <= 100)
    CAST(SUM(CASE WHEN w.US_AQI_Daily_Avg <= 100 THEN 1 ELSE 0 END) * 100.0 / COUNT(*) AS DECIMAL(10, 2)) AS Healthy_Air_Days_Pct,
    -- Feature: Percentage of Days Exceeding WHO 24h PM2.5 Limit (15 ug/m3)
    CAST(SUM(CASE WHEN w.PM2_5_Ug_M3 > 15.0 THEN 1 ELSE 0 END) * 100.0 / COUNT(*) AS DECIMAL(10, 2)) AS WHO_PM2_5_Exceedance_Pct,
    CAST(AVG(w.PM2_5_Ug_M3) AS DECIMAL(10, 2)) AS Avg_PM2_5,
    CAST(AVG(w.PM10_Ug_M3) AS DECIMAL(10, 2)) AS Avg_PM10,
    CAST(AVG(w.Nitrogen_Dioxide_NO2_Ug_M3) AS DECIMAL(10, 2)) AS Avg_NO2
FROM Fact_Weather w
INNER JOIN Dim_City c ON w.CityKey = c.CityKey
GROUP BY c.CityName
ORDER BY Avg_US_AQI ASC;

-- 2. Thermal Comfort & Extreme Climate Risk Comparison
SELECT 
    c.CityName,
    CAST(AVG(w.Avg_Temperature_C) AS DECIMAL(10, 2)) AS Overall_Avg_Temp_C,
    CAST(AVG(w.Max_Temperature_C - w.Min_Temperature_C) AS DECIMAL(10, 2)) AS Avg_Diurnal_Temp_Swing_C,
    -- Feature: Thermal Comfort Days % (Max Temp < 35C and Min Temp > 10C)
    CAST(SUM(CASE WHEN w.Max_Temperature_C < 35.0 AND w.Min_Temperature_C > 10.0 THEN 1 ELSE 0 END) * 100.0 / COUNT(*) AS DECIMAL(10, 2)) AS Thermal_Comfort_Days_Pct,
    -- Feature: Extreme Heat Days Count (>= 35C)
    SUM(CASE WHEN w.Max_Temperature_C >= 35.0 THEN 1 ELSE 0 END) AS Extreme_Heat_Days,
    -- Feature: Dust/High-Wind Event Days (Wind >= 40 km/h and PM10 > 150)
    SUM(CASE WHEN w.Max_Wind_Speed_Kmh >= 40.0 AND w.PM10_Ug_M3 > 150.0 THEN 1 ELSE 0 END) AS Dust_Storm_Risk_Days
FROM Fact_Weather w
INNER JOIN Dim_City c ON w.CityKey = c.CityKey
GROUP BY c.CityName
ORDER BY Thermal_Comfort_Days_Pct DESC;

-- 3. Seasonal Air Quality Deterioration (Summer vs Winter AQI & Dust Gap)
SELECT 
    c.CityName,
    CASE 
        WHEN d.Month IN (6, 7, 8) THEN 'Summer'
        WHEN d.Month IN (12, 1, 2) THEN 'Winter'
        WHEN d.Month IN (3, 4, 5) THEN 'Spring (Khamasin)'
        ELSE 'Autumn'
    END AS Season,
    CAST(AVG(w.Avg_Temperature_C) AS DECIMAL(10, 2)) AS Avg_Temp_C,
    CAST(AVG(w.PM10_Ug_M3) AS DECIMAL(10, 2)) AS Avg_PM10,
    CAST(AVG(CAST(w.US_AQI_Daily_Avg AS DECIMAL(10, 2))) AS DECIMAL(10, 2)) AS Avg_US_AQI
FROM Fact_Weather w
INNER JOIN Dim_City c ON w.CityKey = c.CityKey
INNER JOIN Dim_Date d ON w.DateKey = d.DateKey
GROUP BY c.CityName, 
    CASE 
        WHEN d.Month IN (6, 7, 8) THEN 'Summer'
        WHEN d.Month IN (12, 1, 2) THEN 'Winter'
        WHEN d.Month IN (3, 4, 5) THEN 'Spring (Khamasin)'
        ELSE 'Autumn'
    END
ORDER BY c.CityName, Avg_US_AQI DESC;


-- ============================================================================
-- PART 2: CITY COMPARISON, GAP ANALYSIS & CITY X EXTRACTION QUERIES
-- ============================================================================

-- 4. City X Ideal Climate & Air Quality Benchmark Targets
WITH City_Weather_Averages AS (
    SELECT 
        c.CityName,
        AVG(CAST(w.US_AQI_Daily_Avg AS DECIMAL(10, 2))) AS Avg_AQI,
        AVG(w.PM2_5_Ug_M3) AS Avg_PM2_5,
        AVG(w.PM10_Ug_M3) AS Avg_PM10,
        AVG(w.Nitrogen_Dioxide_NO2_Ug_M3) AS Avg_NO2,
        SUM(CASE WHEN w.US_AQI_Daily_Avg <= 100 THEN 1 ELSE 0 END) * 100.0 / COUNT(*) AS Healthy_Air_Pct,
        SUM(CASE WHEN w.Max_Temperature_C < 35.0 AND w.Min_Temperature_C > 10.0 THEN 1 ELSE 0 END) * 100.0 / COUNT(*) AS Thermal_Comfort_Pct
    FROM Fact_Weather w
    INNER JOIN Dim_City c ON w.CityKey = c.CityKey
    GROUP BY c.CityName
)
SELECT 
    CAST(MIN(Avg_AQI) AS DECIMAL(10, 2)) AS CityX_Target_US_AQI,
    CAST(MIN(Avg_PM2_5) AS DECIMAL(10, 2)) AS CityX_Target_PM2_5,
    CAST(MIN(Avg_PM10) AS DECIMAL(10, 2)) AS CityX_Target_PM10,
    CAST(MIN(Avg_NO2) AS DECIMAL(10, 2)) AS CityX_Target_NO2,
    CAST(MAX(Healthy_Air_Pct) AS DECIMAL(10, 2)) AS CityX_Target_Healthy_Air_Pct,
    CAST(MAX(Thermal_Comfort_Pct) AS DECIMAL(10, 2)) AS CityX_Target_Thermal_Comfort_Pct
FROM City_Weather_Averages;

-- 5. Weighted Climate & Air Quality Score (0-100) + Actionable Gaps vs. City X
WITH City_Metrics AS (
    SELECT 
        c.CityName,
        AVG(CAST(w.US_AQI_Daily_Avg AS DECIMAL(10, 2))) AS AQI,
        AVG(w.PM2_5_Ug_M3) AS PM2_5,
        AVG(w.PM10_Ug_M3) AS PM10,
        AVG(w.Nitrogen_Dioxide_NO2_Ug_M3) AS NO2,
        SUM(CASE WHEN w.US_AQI_Daily_Avg <= 100 THEN 1 ELSE 0 END) * 100.0 / COUNT(*) AS Healthy_Pct,
        SUM(CASE WHEN w.Max_Temperature_C < 35.0 AND w.Min_Temperature_C > 10.0 THEN 1 ELSE 0 END) * 100.0 / COUNT(*) AS Comfort_Pct
    FROM Fact_Weather w
    INNER JOIN Dim_City c ON w.CityKey = c.CityKey
    GROUP BY c.CityName
),
Normalized_And_Gaps AS (
    SELECT 
        CityName,
        -- Normalized Scores (0 to 100)
        CAST((MAX(AQI) OVER() - AQI) * 100.0 / NULLIF(MAX(AQI) OVER() - MIN(AQI) OVER(), 0) AS DECIMAL(10, 2)) AS Score_Clean_Air_AQI,
        CAST((MAX(PM2_5) OVER() - PM2_5) * 100.0 / NULLIF(MAX(PM2_5) OVER() - MIN(PM2_5) OVER(), 0) AS DECIMAL(10, 2)) AS Score_Low_PM2_5,
        CAST((MAX(PM10) OVER() - PM10) * 100.0 / NULLIF(MAX(PM10) OVER() - MIN(PM10) OVER(), 0) AS DECIMAL(10, 2)) AS Score_Low_PM10,
        CAST((MAX(NO2) OVER() - NO2) * 100.0 / NULLIF(MAX(NO2) OVER() - MIN(NO2) OVER(), 0) AS DECIMAL(10, 2)) AS Score_Low_NO2,
        CAST((Healthy_Pct - MIN(Healthy_Pct) OVER()) * 100.0 / NULLIF(MAX(Healthy_Pct) OVER() - MIN(Healthy_Pct) OVER(), 0) AS DECIMAL(10, 2)) AS Score_Healthy_Days,
        CAST((Comfort_Pct - MIN(Comfort_Pct) OVER()) * 100.0 / NULLIF(MAX(Comfort_Pct) OVER() - MIN(Comfort_Pct) OVER(), 0) AS DECIMAL(10, 2)) AS Score_Thermal_Comfort,

        -- Actionable Gaps to reach City X Benchmark (0.00 = Best Benchmark City)
        CAST(AQI - MIN(AQI) OVER() AS DECIMAL(10, 2)) AS Excess_AQI_Points,
        CAST(PM2_5 - MIN(PM2_5) OVER() AS DECIMAL(10, 2)) AS Excess_PM2_5_Ug_M3,
        CAST(PM10 - MIN(PM10) OVER() AS DECIMAL(10, 2)) AS Excess_PM10_Ug_M3,
        CAST(MAX(Healthy_Pct) OVER() - Healthy_Pct AS DECIMAL(10, 2)) AS Gap_Healthy_Air_Days_Pct,
        CAST(MAX(Comfort_Pct) OVER() - Comfort_Pct AS DECIMAL(10, 2)) AS Gap_Thermal_Comfort_Pct
    FROM City_Metrics
)
SELECT 
    CityName,
    CAST((Score_Clean_Air_AQI * 0.25 + Score_Low_PM2_5 * 0.20 + Score_Low_PM10 * 0.15 + Score_Low_NO2 * 0.15 + Score_Healthy_Days * 0.15 + Score_Thermal_Comfort * 0.10) AS DECIMAL(10, 2)) AS Weighted_Weather_Air_Score,
    Score_Clean_Air_AQI,
    Score_Low_PM2_5,
    Score_Low_PM10,
    Score_Low_NO2,
    Score_Healthy_Days,
    Score_Thermal_Comfort,
    Excess_AQI_Points,
    Excess_PM2_5_Ug_M3,
    Excess_PM10_Ug_M3,
    Gap_Healthy_Air_Days_Pct,
    Gap_Thermal_Comfort_Pct
FROM Normalized_And_Gaps
ORDER BY Weighted_Weather_Air_Score DESC;