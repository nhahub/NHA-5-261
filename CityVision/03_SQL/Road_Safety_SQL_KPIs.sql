USE CityVisionDW;

 --ROAD SAFETY  — TOP 10 KPIs 
  
/* -----------------------------------------------------------------------------------------
   KPI 1: Total Accidents
   Purpose:        Tracks overall crash volume across each city and time period.
   ----------------------------------------------------------------------------------------- */
SELECT
    c.CityName,
    d.[Year],
    SUM(rs.Daily_Accidents) AS Total_Accidents
FROM dbo.Fact_RoadSafety rs
JOIN dbo.Dim_City c ON c.CityKey = rs.CityKey
JOIN dbo.Dim_Date d ON d.DateKey = rs.DateKey
GROUP BY c.CityName, d.[Year]
ORDER BY d.[Year], Total_Accidents DESC;


/* -----------------------------------------------------------------------------------------
   KPI 2: Accident Rate per 10,000 Active Vehicles
   Purpose:        Measures crash frequency normalized by licensed vehicle fleet size.
   ----------------------------------------------------------------------------------------- */
SELECT
    c.CityName,
    d.[Year],
    SUM(rs.Daily_Accidents) AS Total_Accidents,
    CAST(AVG(CAST(rs.Total_Active_Vehicles AS FLOAT)) AS BIGINT) AS Avg_Active_Vehicles,
    CAST(
        (SUM(rs.Daily_Accidents) * 10000.0) /
        NULLIF(AVG(CAST(rs.Total_Active_Vehicles AS FLOAT)), 0)
        AS DECIMAL(10,2)
    ) AS Accidents_Per_10k_Vehicles
FROM dbo.Fact_RoadSafety rs
JOIN dbo.Dim_City c ON c.CityKey = rs.CityKey
JOIN dbo.Dim_Date d ON d.DateKey = rs.DateKey
GROUP BY c.CityName, d.[Year]
ORDER BY d.[Year], Accidents_Per_10k_Vehicles ASC;


/* -----------------------------------------------------------------------------------------
   KPI 3: Fatalities per 100,000 Population
   Purpose:        Evaluates road mortality risk relative to each city's resident population.
   ----------------------------------------------------------------------------------------- */
SELECT
    c.CityName,
    d.[Year],
    COUNT(*) AS Observed_Days,
    SUM(rs.Fatalities_Deaths) AS Total_Fatalities,
    c.CAPMAS_Population,
    CAST(
        ((SUM(rs.Fatalities_Deaths) * (365.0 / COUNT(*))) * 100000.0) /
        NULLIF(c.CAPMAS_Population, 0)
        AS DECIMAL(10,2)
    ) AS Annualized_Fatalities_Per_100k_Pop
FROM dbo.Fact_RoadSafety rs
JOIN dbo.Dim_City c ON c.CityKey = rs.CityKey
JOIN dbo.Dim_Date d ON d.DateKey = rs.DateKey
GROUP BY c.CityName, d.[Year], c.CAPMAS_Population
ORDER BY d.[Year], Annualized_Fatalities_Per_100k_Pop ASC;


/* -----------------------------------------------------------------------------------------
   KPI 4: Case Fatality Rate (CFR %)
   Purpose:        Measures the share of reported crashes that result in a fatality.
   ----------------------------------------------------------------------------------------- */
SELECT
    c.CityName,
    d.[Year],
    SUM(rs.Daily_Accidents) AS Total_Accidents,
    SUM(rs.Fatalities_Deaths) AS Total_Fatalities,
    CAST(
        (SUM(rs.Fatalities_Deaths) * 100.0) / NULLIF(SUM(rs.Daily_Accidents), 0)
        AS DECIMAL(8,2)
    ) AS Case_Fatality_Rate_Pct
FROM dbo.Fact_RoadSafety rs
JOIN dbo.Dim_City c ON c.CityKey = rs.CityKey
JOIN dbo.Dim_Date d ON d.DateKey = rs.DateKey
GROUP BY c.CityName, d.[Year]
ORDER BY d.[Year], Case_Fatality_Rate_Pct ASC;


/* -----------------------------------------------------------------------------------------
   KPI 5: Crash Severity Index (CSI)
   Purpose:        Quantifies average human casualties (fatalities + injuries) per crash.
   ----------------------------------------------------------------------------------------- */
SELECT
    c.CityName,
    d.[Year],
    SUM(rs.Daily_Accidents) AS Total_Accidents,
    (SUM(rs.Fatalities_Deaths) + SUM(rs.Injuries)) AS Total_Casualties,
    CAST(
        ((SUM(rs.Fatalities_Deaths) + SUM(rs.Injuries)) * 1.0) /
        NULLIF(SUM(rs.Daily_Accidents), 0)
        AS DECIMAL(8,2)
    ) AS Crash_Severity_Index
FROM dbo.Fact_RoadSafety rs
JOIN dbo.Dim_City c ON c.CityKey = rs.CityKey
JOIN dbo.Dim_Date d ON d.DateKey = rs.DateKey
GROUP BY c.CityName, d.[Year]
ORDER BY d.[Year], Crash_Severity_Index ASC;


/* -----------------------------------------------------------------------------------------
   KPI 6: Accidents per Kilometer of Road Network
   Purpose:        Evaluates crash density relative to physical road network length.
   ----------------------------------------------------------------------------------------- */
WITH CityRoads AS (
    SELECT
        c.CityKey,
        c.CityName,
        SUM(s.Road_Length_Km) AS Total_Road_Length_Km
    FROM dbo.Dim_City c
    JOIN dbo.Dim_Sector s ON s.CityKey = c.CityKey
    GROUP BY c.CityKey, c.CityName
)
SELECT
    cr.CityName,
    d.[Year],
    cr.Total_Road_Length_Km,
    CAST(
        (SUM(rs.Daily_Accidents) * (365.0 / COUNT(*))) /
        NULLIF(cr.Total_Road_Length_Km, 0)
        AS DECIMAL(10,2)
    ) AS Annualized_Accidents_Per_Road_Km
FROM dbo.Fact_RoadSafety rs
JOIN CityRoads cr ON cr.CityKey = rs.CityKey
JOIN dbo.Dim_Date d ON d.DateKey = rs.DateKey
GROUP BY cr.CityName, d.[Year], cr.Total_Road_Length_Km
ORDER BY d.[Year], Annualized_Accidents_Per_Road_Km ASC;


/* -----------------------------------------------------------------------------------------
   KPI 7: Motorcycle Fleet Share (%)
   Purpose:        Tracks the percentage of motorcycles within each city's active fleet.
   ----------------------------------------------------------------------------------------- */
SELECT
    c.CityName,
    d.[Year],
    CAST(
        AVG((rs.Licensed_Motorcycles * 100.0) / NULLIF(rs.Total_Active_Vehicles, 0))
        AS DECIMAL(6,2)
    ) AS Motorcycle_Fleet_Share_Pct
FROM dbo.Fact_RoadSafety rs
JOIN dbo.Dim_City c ON c.CityKey = rs.CityKey
JOIN dbo.Dim_Date d ON d.DateKey = rs.DateKey
GROUP BY c.CityName, d.[Year]
ORDER BY d.[Year], Motorcycle_Fleet_Share_Pct DESC;


/* -----------------------------------------------------------------------------------------
   KPI 8: Commercial & Heavy Vehicle Share (%)
   Purpose:        Measures the share of microbuses, buses, and freight trucks in the fleet.
   ----------------------------------------------------------------------------------------- */
SELECT
    c.CityName,
    d.[Year],
    CAST(
        AVG(
            ((rs.Licensed_Microbuses + rs.Licensed_Buses + rs.Licensed_Trucks_Freight) * 100.0) /
            NULLIF(rs.Total_Active_Vehicles, 0)
        ) AS DECIMAL(6,2)
    ) AS Commercial_Heavy_Share_Pct
FROM dbo.Fact_RoadSafety rs
JOIN dbo.Dim_City c ON c.CityKey = rs.CityKey
JOIN dbo.Dim_Date d ON d.DateKey = rs.DateKey
GROUP BY c.CityName, d.[Year]
ORDER BY d.[Year], Commercial_Heavy_Share_Pct DESC;


/* -----------------------------------------------------------------------------------------
   KPI 9: Rainy-Day Crash Uplift (%)
   Purpose:        Measures how much average daily accidents rise on rainy days vs. dry days.
   ----------------------------------------------------------------------------------------- */
WITH WeatherSplit AS (
    SELECT
        c.CityName,
        CASE WHEN wt.Precipitation_Mm > 0 THEN 'Rainy' ELSE 'Dry' END AS Day_Type,
        AVG(CAST(rs.Daily_Accidents AS FLOAT)) AS Avg_Daily_Accidents
    FROM dbo.Fact_RoadSafety rs
    JOIN dbo.Dim_City c ON c.CityKey = rs.CityKey
    LEFT JOIN dbo.Fact_Weather wt
           ON wt.CityKey = rs.CityKey AND wt.DateKey = rs.DateKey
    GROUP BY c.CityName, CASE WHEN wt.Precipitation_Mm > 0 THEN 'Rainy' ELSE 'Dry' END
)
SELECT
    r.CityName,
    CAST(d.Avg_Daily_Accidents AS DECIMAL(8,2)) AS Avg_Daily_Accidents_Dry,
    CAST(r.Avg_Daily_Accidents AS DECIMAL(8,2)) AS Avg_Daily_Accidents_Rainy,
    CAST(
        ((r.Avg_Daily_Accidents - d.Avg_Daily_Accidents) * 100.0) /
        NULLIF(d.Avg_Daily_Accidents, 0)
        AS DECIMAL(8,2)
    ) AS Rainy_Day_Crash_Uplift_Pct
FROM WeatherSplit r
JOIN WeatherSplit d
  ON d.CityName = r.CityName
 AND d.Day_Type = 'Dry'
WHERE r.Day_Type = 'Rainy'
ORDER BY Rainy_Day_Crash_Uplift_Pct DESC;


/* -----------------------------------------------------------------------------------------
   KPI 10: Road Safety Pillar Score (0–100 Composite Index)
   Purpose:        Ranks the 5 cities on a single 0-100 road-safety score per year.
   ----------------------------------------------------------------------------------------- */
WITH BaseMetrics AS (
    SELECT
        c.CityName,
        d.[Year],
        ((SUM(rs.Daily_Accidents) * (365.0 / COUNT(*))) * 10000.0) /
            NULLIF(AVG(CAST(rs.Total_Active_Vehicles AS FLOAT)), 0) AS Ann_Acc_Per_10k_Veh,
        ((SUM(rs.Fatalities_Deaths) * (365.0 / COUNT(*))) * 100000.0) /
            NULLIF(c.CAPMAS_Population, 0) AS Ann_Fat_Per_100k_Pop,
        ((SUM(rs.Fatalities_Deaths) + SUM(rs.Injuries)) * 1.0) /
            NULLIF(SUM(rs.Daily_Accidents), 0) AS Crash_Severity_Index,
        (SUM(rs.Fatalities_Deaths) * 100.0) /
            NULLIF(SUM(rs.Daily_Accidents), 0) AS Case_Fatality_Rate_Pct
    FROM dbo.Fact_RoadSafety rs
    JOIN dbo.Dim_City c ON c.CityKey = rs.CityKey
    JOIN dbo.Dim_Date d ON d.DateKey = rs.DateKey
    GROUP BY c.CityName, d.[Year], c.CAPMAS_Population
),
Bounds AS (
    SELECT
        *,
        MIN(Ann_Acc_Per_10k_Veh) OVER (PARTITION BY [Year]) AS min_acc,
        MAX(Ann_Acc_Per_10k_Veh) OVER (PARTITION BY [Year]) AS max_acc,
        MIN(Ann_Fat_Per_100k_Pop) OVER (PARTITION BY [Year]) AS min_fat,
        MAX(Ann_Fat_Per_100k_Pop) OVER (PARTITION BY [Year]) AS max_fat,
        MIN(Crash_Severity_Index) OVER (PARTITION BY [Year]) AS min_csi,
        MAX(Crash_Severity_Index) OVER (PARTITION BY [Year]) AS max_csi,
        MIN(Case_Fatality_Rate_Pct) OVER (PARTITION BY [Year]) AS min_cfr,
        MAX(Case_Fatality_Rate_Pct) OVER (PARTITION BY [Year]) AS max_cfr
    FROM BaseMetrics
),
Scored AS (
    SELECT
        CityName,
        [Year],
        CASE WHEN max_acc > min_acc THEN 100.0 * (max_acc - Ann_Acc_Per_10k_Veh) / (max_acc - min_acc) ELSE 100.0 END AS s_acc,
        CASE WHEN max_fat > min_fat THEN 100.0 * (max_fat - Ann_Fat_Per_100k_Pop) / (max_fat - min_fat) ELSE 100.0 END AS s_fat,
        CASE WHEN max_csi > min_csi THEN 100.0 * (max_csi - Crash_Severity_Index) / (max_csi - min_csi) ELSE 100.0 END AS s_csi,
        CASE WHEN max_cfr > min_cfr THEN 100.0 * (max_cfr - Case_Fatality_Rate_Pct) / (max_cfr - min_cfr) ELSE 100.0 END AS s_cfr
    FROM Bounds
)
SELECT
    CityName,
    [Year],
    CAST(0.35 * s_acc + 0.30 * s_fat + 0.20 * s_csi + 0.15 * s_cfr AS DECIMAL(6,2)) AS Road_Safety_Pillar_Score,
    RANK() OVER (
        PARTITION BY [Year]
        ORDER BY (0.35 * s_acc + 0.30 * s_fat + 0.20 * s_csi + 0.15 * s_cfr) DESC
    ) AS Safety_Rank
FROM Scored
ORDER BY [Year], Safety_Rank;