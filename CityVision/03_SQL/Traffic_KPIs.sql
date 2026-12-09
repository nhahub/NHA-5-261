/* =====================================================================
   CityVisionDW - TRAFFIC KPIs (6 KPIs)
   Requires: Traffic_Views.sql (File 1) - uses dbo.vw_Traffic_Detailed
   File 2 of 2 - run after Traffic_Views.sql.

   KPI 1  vw_KPI_Traffic_City_Month        Monthly performance trend (MoM / YoY)
   KPI 2  vw_KPI_Traffic_City_Year         Annual city scorecard (per capita, ranks)
   KPI 3  vw_KPI_Traffic_Overall           Network-wide summary per year
   KPI 4  vw_KPI_Traffic_Rush_Hour_Impact  Rush-hour speed loss & congestion uplift
   KPI 5  vw_KPI_Traffic_Public_Transport  Public transport usage & modal balance
   KPI 6  vw_KPI_Traffic_Congestion_Risk   Congestion severity & reliability
   ===================================================================== */
USE CityVisionDW;
GO

/* ---------- KPI 1: Monthly Performance Trend (City x Month) ---------- */
CREATE OR ALTER VIEW dbo.vw_KPI_Traffic_City_Month AS
WITH m AS (
    SELECT
        CityKey, CityName, [Year], [Month], MonthName, YearMonth,
        COUNT(*)                                        AS Days_Count,
        AVG(Daily_Traffic_Volume_K_Vehicles)            AS Avg_Daily_Volume_K,
        SUM(Daily_Traffic_Volume_K_Vehicles)            AS Total_Volume_K,
        AVG(Avg_Congestion_Level_Pct)                   AS Avg_Congestion_Pct,
        AVG(Rush_Hour_Congestion_Pct)                   AS Avg_Rush_Congestion_Pct,
        AVG(Average_Speed_Kmh)                          AS Avg_Speed_Kmh,
        AVG(Travel_Time_Per_10Km_Minutes)               AS Avg_Travel_Time_10Km_Min,
        AVG(Annual_Time_Lost_In_Traffic_Hours)          AS Avg_Annual_Time_Lost_Hrs
    FROM dbo.vw_Traffic_Detailed
    GROUP BY CityKey, CityName, [Year], [Month], MonthName, YearMonth
)
SELECT
    m.*,
    Avg_Congestion_Pct - LAG(Avg_Congestion_Pct) OVER (PARTITION BY CityKey ORDER BY [Year], [Month]) AS Congestion_MoM_Pts,
    CAST(100.0 * (Avg_Daily_Volume_K - LAG(Avg_Daily_Volume_K) OVER (PARTITION BY CityKey ORDER BY [Year], [Month]))
         / NULLIF(LAG(Avg_Daily_Volume_K) OVER (PARTITION BY CityKey ORDER BY [Year], [Month]), 0) AS decimal(9,2)) AS Volume_MoM_Pct,
    CAST(100.0 * (Avg_Daily_Volume_K - LAG(Avg_Daily_Volume_K, 12) OVER (PARTITION BY CityKey ORDER BY [Year], [Month]))
         / NULLIF(LAG(Avg_Daily_Volume_K, 12) OVER (PARTITION BY CityKey ORDER BY [Year], [Month]), 0) AS decimal(9,2)) AS Volume_YoY_Pct
FROM m;
GO

/* ---------- KPI 2: Annual City Scorecard (City x Year) ---------- */
CREATE OR ALTER VIEW dbo.vw_KPI_Traffic_City_Year AS
WITH y AS (
    SELECT
        CityKey, CityName, Population, [Year],
        COUNT(*)                                        AS Days_Count,
        AVG(Daily_Traffic_Volume_K_Vehicles)            AS Avg_Daily_Volume_K,
        AVG(Avg_Congestion_Level_Pct)                   AS Avg_Congestion_Pct,
        AVG(Average_Speed_Kmh)                          AS Avg_Speed_Kmh,
        AVG(Travel_Time_Per_10Km_Minutes)               AS Avg_Travel_Time_10Km_Min,
        AVG(Annual_Time_Lost_In_Traffic_Hours)          AS Avg_Annual_Time_Lost_Hrs,
        AVG(CASE WHEN IsWeekend = 0 THEN Avg_Congestion_Level_Pct END) AS Weekday_Congestion_Pct,
        AVG(CASE WHEN IsWeekend = 1 THEN Avg_Congestion_Level_Pct END) AS Weekend_Congestion_Pct
    FROM dbo.vw_Traffic_Detailed
    GROUP BY CityKey, CityName, Population, [Year]
)
SELECT
    y.*,
    CAST(Avg_Daily_Volume_K * 1000000.0 / NULLIF(Population, 0) AS decimal(12,2)) AS Vehicles_Per_1000_Residents,
    RANK() OVER (PARTITION BY [Year] ORDER BY Avg_Congestion_Pct DESC) AS Congestion_Rank,   -- 1 = most congested
    RANK() OVER (PARTITION BY [Year] ORDER BY Avg_Speed_Kmh DESC)      AS Speed_Rank         -- 1 = fastest
FROM y;
GO

/* ---------- KPI 3: Network Overall Summary (All cities x Year) ---------- */
CREATE OR ALTER VIEW dbo.vw_KPI_Traffic_Overall AS
SELECT
    [Year],
    COUNT(DISTINCT CityKey)                         AS Cities_Count,
    AVG(Daily_Traffic_Volume_K_Vehicles)            AS Avg_Daily_Volume_K,
    AVG(Avg_Congestion_Level_Pct)                   AS Avg_Congestion_Pct,
    AVG(Average_Speed_Kmh)                          AS Avg_Speed_Kmh,
    AVG(Travel_Time_Per_10Km_Minutes)               AS Avg_Travel_Time_10Km_Min,
    AVG(Annual_Time_Lost_In_Traffic_Hours)          AS Avg_Annual_Time_Lost_Hrs
FROM dbo.vw_Traffic_Detailed
GROUP BY [Year];
GO

/* ---------- KPI 4: Rush Hour Impact (City x Year) ---------- */
CREATE OR ALTER VIEW dbo.vw_KPI_Traffic_Rush_Hour_Impact AS
WITH r AS (
    SELECT
        CityKey, CityName, [Year],
        COUNT(*)                                        AS Days_Count,
        AVG(Average_Speed_Kmh)                          AS Avg_Speed_Kmh,
        AVG(Rush_Hour_Speed_Kmh)                        AS Avg_Rush_Speed_Kmh,
        CAST(100.0 * SUM(Average_Speed_Kmh - Rush_Hour_Speed_Kmh)
             / NULLIF(SUM(Average_Speed_Kmh), 0) AS decimal(9,2)) AS Rush_Speed_Drop_Pct,
        AVG(Average_Speed_Kmh - Rush_Hour_Speed_Kmh)    AS Rush_Speed_Drop_Kmh,
        AVG(Avg_Congestion_Level_Pct)                   AS Avg_Congestion_Pct,
        AVG(Rush_Hour_Congestion_Pct)                   AS Avg_Rush_Congestion_Pct,
        AVG(Rush_Hour_Congestion_Pct - Avg_Congestion_Level_Pct) AS Rush_Congestion_Uplift_Pts,
        -- Minutes needed to drive 10 km at the average speed vs the rush-hour speed
        CAST(600.0 / NULLIF(AVG(Average_Speed_Kmh), 0)   AS decimal(9,2)) AS Normal_Minutes_Per_10Km,
        CAST(600.0 / NULLIF(AVG(Rush_Hour_Speed_Kmh), 0) AS decimal(9,2)) AS Rush_Minutes_Per_10Km
    FROM dbo.vw_Traffic_Detailed
    GROUP BY CityKey, CityName, [Year]
)
SELECT
    r.*,
    CAST(Rush_Minutes_Per_10Km - Normal_Minutes_Per_10Km AS decimal(9,2)) AS Rush_Extra_Minutes_Per_10Km,
    RANK() OVER (PARTITION BY [Year] ORDER BY Rush_Speed_Drop_Pct DESC)   AS Rush_Impact_Rank  -- 1 = hardest hit
FROM r;
GO

/* ---------- KPI 5: Public Transport Usage & Modal Balance (City x Year) ---------- */
CREATE OR ALTER VIEW dbo.vw_KPI_Traffic_Public_Transport AS
WITH p AS (
    SELECT
        CityKey, CityName, Population, [Year],
        COUNT(*)                                        AS Days_Count,
        AVG(Metro_Daily_Ridership_K_Passengers)         AS Avg_Metro_Ridership_K,
        AVG(Public_Bus_Tram_Ridership_K_Pass)           AS Avg_Bus_Tram_Ridership_K,
        AVG(Public_Transport_Ridership_K)               AS Avg_Public_Transport_K,
        AVG(Daily_Traffic_Volume_K_Vehicles)            AS Avg_Daily_Volume_K,
        AVG(Avg_Congestion_Level_Pct)                   AS Avg_Congestion_Pct,
        SUM(ISNULL(Metro_Daily_Ridership_K_Passengers, 0)) AS Sum_Metro_K,
        SUM(Public_Transport_Ridership_K)               AS Sum_Public_Transport_K
    FROM dbo.vw_Traffic_Detailed
    GROUP BY CityKey, CityName, Population, [Year]
),
p2 AS (
    SELECT
        p.*,
        CAST(100.0 * Sum_Metro_K / NULLIF(Sum_Public_Transport_K, 0) AS decimal(9,2))        AS Metro_Share_Pct,
        CAST(Avg_Public_Transport_K * 1000000.0 / NULLIF(Population, 0) AS decimal(12,2))    AS PT_Riders_Per_1000_Residents,
        CAST(Avg_Public_Transport_K / NULLIF(Avg_Daily_Volume_K, 0) AS decimal(9,3))         AS PT_Riders_Per_Vehicle
    FROM p
)
SELECT
    p2.*,
    CAST(100.0 * (PT_Riders_Per_1000_Residents - LAG(PT_Riders_Per_1000_Residents) OVER (PARTITION BY CityKey ORDER BY [Year]))
         / NULLIF(LAG(PT_Riders_Per_1000_Residents) OVER (PARTITION BY CityKey ORDER BY [Year]), 0) AS decimal(9,2)) AS PT_Riders_YoY_Pct,
    RANK() OVER (PARTITION BY [Year] ORDER BY PT_Riders_Per_1000_Residents DESC) AS PT_Usage_Rank  -- 1 = highest usage
FROM p2;
GO

/* ---------- KPI 6: Congestion Severity & Reliability (City x Year) ---------- */
CREATE OR ALTER VIEW dbo.vw_KPI_Traffic_Congestion_Risk AS
SELECT
    CityKey, CityName, [Year],
    COUNT(*)                                            AS Days_Count,
    SUM(CASE WHEN Congestion_Band = 'Low'      THEN 1 ELSE 0 END) AS Low_Days,
    SUM(CASE WHEN Congestion_Band = 'Moderate' THEN 1 ELSE 0 END) AS Moderate_Days,
    SUM(CASE WHEN Congestion_Band = 'High'     THEN 1 ELSE 0 END) AS High_Days,
    SUM(CASE WHEN Congestion_Band = 'Severe'   THEN 1 ELSE 0 END) AS Severe_Days,
    CAST(100.0 * SUM(CASE WHEN Congestion_Band = 'Severe' THEN 1 ELSE 0 END)
         / NULLIF(COUNT(*), 0) AS decimal(9,2))         AS Severe_Days_Pct,
    CAST(100.0 * SUM(CASE WHEN Congestion_Band IN ('High','Severe') THEN 1 ELSE 0 END)
         / NULLIF(COUNT(*), 0) AS decimal(9,2))         AS High_Or_Severe_Days_Pct,
    AVG(Avg_Congestion_Level_Pct)                       AS Avg_Congestion_Pct,
    MAX(Avg_Congestion_Level_Pct)                       AS Peak_Congestion_Pct,
    MIN(Avg_Congestion_Level_Pct)                       AS Lowest_Congestion_Pct,
    CAST(STDEV(Avg_Congestion_Level_Pct) AS decimal(9,2)) AS Congestion_StdDev_Pts,
    -- Coefficient of variation: how unpredictable congestion is relative to its average
    CAST(100.0 * STDEV(Avg_Congestion_Level_Pct)
         / NULLIF(AVG(Avg_Congestion_Level_Pct), 0) AS decimal(9,2)) AS Congestion_Variability_Pct
FROM dbo.vw_Traffic_Detailed
GROUP BY CityKey, CityName, [Year];
GO

/* ---------- Quick test ---------- */
-- SELECT TOP 20 * FROM dbo.vw_KPI_Traffic_Rush_Hour_Impact  ORDER BY [Year], Rush_Impact_Rank;
-- SELECT TOP 20 * FROM dbo.vw_KPI_Traffic_Public_Transport  ORDER BY [Year], PT_Usage_Rank;
-- SELECT TOP 20 * FROM dbo.vw_KPI_Traffic_Congestion_Risk   ORDER BY [Year], Severe_Days_Pct DESC;
