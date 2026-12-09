-- ============================================================================
-- PART 1: ENERGY & SUSTAINABILITY DASHBOARD QUERIES
-- ============================================================================

-- 1. Core Energy Consumption, Per Capita & Renewable Self-Sufficiency per City
SELECT 
    c.CityName,
    c.CAPMAS_Population,
    SUM(e.Daily_Elec_Consumption_GWh) AS Total_Elec_Consumption_GWh,
    SUM(e.Renewable_Generation_GWh) AS Total_Renewable_Gen_GWh,
    -- Feature: Percentage of total consumption covered by local renewable generation
    CAST(SUM(e.Renewable_Generation_GWh) * 100.0 / NULLIF(SUM(e.Daily_Elec_Consumption_GWh), 0) AS DECIMAL(10, 2)) AS Renewable_Coverage_Ratio_Pct,
    -- Adjusted Per Capita Consumption (Annualized kWh per person based on actual recorded days)
    CAST((AVG(e.Daily_Elec_Consumption_GWh) * 365.0 * 1000000.0) / NULLIF(c.CAPMAS_Population, 0) AS DECIMAL(18, 2)) AS Annual_Per_Capita_Elec_kWh,
    -- Feature: Energy Consumption Density (GWh per SqKm of inhabited area)
    CAST(SUM(e.Daily_Elec_Consumption_GWh) / NULLIF(c.Inhabited_Area_SqKm, 0) AS DECIMAL(18, 2)) AS Elec_Consumption_Per_SqKm
FROM Fact_EnergySustainability e
INNER JOIN Dim_City c ON e.CityKey = c.CityKey
GROUP BY c.CityName, c.CAPMAS_Population, c.Inhabited_Area_SqKm
ORDER BY Total_Elec_Consumption_GWh DESC;

-- 2. Year-over-Year (YoY) Growth in Electricity Consumption & Emissions
WITH Yearly_Energy AS (
    SELECT 
        c.CityName,
        d.Year,
        SUM(e.Daily_Elec_Consumption_GWh) AS Yearly_Elec_GWh,
        SUM(e.Daily_CO2_Emissions_Ktons) AS Yearly_CO2_Ktons,
        AVG(e.Renewable_Energy_Share_Pct) AS Avg_Renewable_Share_Pct
    FROM Fact_EnergySustainability e
    INNER JOIN Dim_City c ON e.CityKey = c.CityKey
    INNER JOIN Dim_Date d ON e.DateKey = d.DateKey
    GROUP BY c.CityName, d.Year
)
SELECT 
    CityName,
    Year,
    CAST(Yearly_Elec_GWh AS DECIMAL(18, 2)) AS Yearly_Elec_GWh,
    -- Feature: YoY Electricity Growth %
    CAST((Yearly_Elec_GWh - LAG(Yearly_Elec_GWh) OVER (PARTITION BY CityName ORDER BY Year)) * 100.0 
         / NULLIF(LAG(Yearly_Elec_GWh) OVER (PARTITION BY CityName ORDER BY Year), 0) AS DECIMAL(10, 2)) AS YoY_Elec_Growth_Pct,
    CAST(Yearly_CO2_Ktons AS DECIMAL(18, 2)) AS Yearly_CO2_Ktons,
    -- Feature: YoY CO2 Emissions Growth %
    CAST((Yearly_CO2_Ktons - LAG(Yearly_CO2_Ktons) OVER (PARTITION BY CityName ORDER BY Year)) * 100.0 
         / NULLIF(LAG(Yearly_CO2_Ktons) OVER (PARTITION BY CityName ORDER BY Year), 0) AS DECIMAL(10, 2)) AS YoY_CO2_Growth_Pct,
    CAST(Avg_Renewable_Share_Pct AS DECIMAL(10, 2)) AS Avg_Renewable_Share_Pct
FROM Yearly_Energy
ORDER BY CityName, Year;

-- 3. Grid Stress, Peak Load Ratio & Smart Infrastructure Readiness
SELECT 
    c.CityName,
    d.Year,
    MAX(e.Peak_Grid_Load_MW) AS Max_Peak_Load_MW,
    CAST(MAX(e.Peak_Grid_Load_MW) / NULLIF((AVG(e.Daily_Elec_Consumption_GWh) * 1000.0 / 24.0), 0) AS DECIMAL(10, 2)) AS Peak_To_Avg_Load_Ratio,
    CAST(AVG(e.Grid_Loss_Rate_Pct) AS DECIMAL(10, 2)) AS Avg_Grid_Loss_Pct,
    CAST(AVG(e.Smart_Metering_Coverage_Pct) AS DECIMAL(10, 2)) AS Avg_Smart_Metering_Pct,
    CAST(AVG(e.Street_LED_Ratio_Pct) AS DECIMAL(10, 2)) AS Avg_Street_LED_Pct,
    -- Feature: Composite Smart Grid Index
    CAST((AVG(e.Smart_Metering_Coverage_Pct) + AVG(e.Street_LED_Ratio_Pct)) / 2.0 AS DECIMAL(10, 2)) AS Smart_Infrastructure_Index
FROM Fact_EnergySustainability e
INNER JOIN Dim_City c ON e.CityKey = c.CityKey
INNER JOIN Dim_Date d ON e.DateKey = d.DateKey
GROUP BY c.CityName, d.Year
ORDER BY c.CityName, d.Year;

-- 4. Weather & Temperature Impact on Energy Demand (Using LEFT JOIN to preserve all energy records)
SELECT 
    c.CityName,
    d.Month,
    d.MonthName,
    CAST(AVG(w.Avg_Temperature_C) AS DECIMAL(10, 2)) AS Avg_Temp_C,
    CAST(MAX(w.Max_Temperature_C) AS DECIMAL(10, 2)) AS Max_Temp_C,
    CAST(AVG(e.Daily_Elec_Consumption_GWh) AS DECIMAL(18, 2)) AS Avg_Daily_Elec_GWh,
    MAX(e.Peak_Grid_Load_MW) AS Max_Peak_Load_MW
FROM Fact_EnergySustainability e
INNER JOIN Dim_City c ON e.CityKey = c.CityKey
INNER JOIN Dim_Date d ON e.DateKey = d.DateKey
LEFT JOIN Fact_Weather w ON e.CityKey = w.CityKey AND e.DateKey = w.DateKey
GROUP BY c.CityName, d.Month, d.MonthName
ORDER BY c.CityName, d.Month;

-- 5. Environmental Footprint: Carbon Intensity, Air Quality, Water & Waste Recycling
SELECT 
    c.CityName,
    SUM(e.Daily_CO2_Emissions_Ktons) AS Total_CO2_Emissions_Ktons,
    CAST(AVG(e.Carbon_Intensity_g_Per_kWh) AS DECIMAL(10, 2)) AS Avg_Carbon_Intensity,
    CAST(AVG(e.Air_Quality_Index_AQI) AS DECIMAL(10, 2)) AS Avg_AQI,
    CAST((AVG(e.Daily_Water_Consumption_M_Mm3) * 365.0 * 1000000.0) / NULLIF(c.CAPMAS_Population, 0) AS DECIMAL(18, 2)) AS Annual_Per_Capita_Water_m3,
    CAST(AVG(e.Waste_Recycling_Rate_Pct) AS DECIMAL(10, 2)) AS Avg_Waste_Recycling_Pct
FROM Fact_EnergySustainability e
INNER JOIN Dim_City c ON e.CityKey = c.CityKey
GROUP BY c.CityName, c.CAPMAS_Population
ORDER BY Avg_Carbon_Intensity ASC;


-- ============================================================================
-- PART 2: CITY COMPARISON, GAP ANALYSIS & CITY X EXTRACTION QUERIES
-- ============================================================================

-- 6. City X Ideal Benchmark Targets (Based on City-Level Averages, not noisy single-day extremes)
WITH City_Averages AS (
    SELECT 
        c.CityName,
        AVG(e.Renewable_Energy_Share_Pct) AS Avg_Renewable_Share,
        AVG(e.Grid_Loss_Rate_Pct) AS Avg_Grid_Loss,
        AVG(e.Carbon_Intensity_g_Per_kWh) AS Avg_Carbon_Intensity,
        AVG(e.Air_Quality_Index_AQI) AS Avg_AQI,
        (AVG(e.Smart_Metering_Coverage_Pct) + AVG(e.Street_LED_Ratio_Pct)) / 2.0 AS Avg_Smart_Infra,
        AVG(e.Waste_Recycling_Rate_Pct) AS Avg_Recycling_Rate
    FROM Fact_EnergySustainability e
    INNER JOIN Dim_City c ON e.CityKey = c.CityKey
    GROUP BY c.CityName
)
SELECT 
    CAST(MAX(Avg_Renewable_Share) AS DECIMAL(10, 2)) AS CityX_Target_Renewable_Share_Pct,
    CAST(MIN(Avg_Grid_Loss) AS DECIMAL(10, 2)) AS CityX_Target_Grid_Loss_Pct,
    CAST(MIN(Avg_Carbon_Intensity) AS DECIMAL(10, 2)) AS CityX_Target_Carbon_Intensity,
    CAST(MIN(Avg_AQI) AS DECIMAL(10, 2)) AS CityX_Target_AQI,
    CAST(MAX(Avg_Smart_Infra) AS DECIMAL(10, 2)) AS CityX_Target_Smart_Infra_Pct,
    CAST(MAX(Avg_Recycling_Rate) AS DECIMAL(10, 2)) AS CityX_Target_Recycling_Rate_Pct
FROM City_Averages;

-- 7. Normalized Score (0-100) + Actionable Gap Analysis vs. City X
WITH City_Metrics AS (
    SELECT 
        c.CityName,
        AVG(e.Renewable_Energy_Share_Pct) AS Renewable_Share,
        AVG(e.Grid_Loss_Rate_Pct) AS Grid_Loss,
        AVG(e.Carbon_Intensity_g_Per_kWh) AS Carbon_Intensity,
        AVG(e.Air_Quality_Index_AQI) AS AQI,
        (AVG(e.Smart_Metering_Coverage_Pct) + AVG(e.Street_LED_Ratio_Pct)) / 2.0 AS Smart_Infra,
        AVG(e.Waste_Recycling_Rate_Pct) AS Recycling_Rate
    FROM Fact_EnergySustainability e
    INNER JOIN Dim_City c ON e.CityKey = c.CityKey
    GROUP BY c.CityName
),
Normalized_And_Gaps AS (
    SELECT 
        CityName,
        -- Raw Values
        CAST(Renewable_Share AS DECIMAL(10, 2)) AS Renewable_Share_Pct,
        CAST(Grid_Loss AS DECIMAL(10, 2)) AS Grid_Loss_Pct,
        CAST(Carbon_Intensity AS DECIMAL(10, 2)) AS Carbon_Intensity,
        CAST(AQI AS DECIMAL(10, 2)) AS Avg_AQI,
        CAST(Smart_Infra AS DECIMAL(10, 2)) AS Smart_Infra_Pct,
        CAST(Recycling_Rate AS DECIMAL(10, 2)) AS Recycling_Rate_Pct,

        -- Normalized Scores (0 to 100 for Radar Chart & Ranking)
        CAST((Renewable_Share - MIN(Renewable_Share) OVER()) * 100.0 / NULLIF(MAX(Renewable_Share) OVER() - MIN(Renewable_Share) OVER(), 0) AS DECIMAL(10, 2)) AS Score_Renewable,
        CAST((MAX(Grid_Loss) OVER() - Grid_Loss) * 100.0 / NULLIF(MAX(Grid_Loss) OVER() - MIN(Grid_Loss) OVER(), 0) AS DECIMAL(10, 2)) AS Score_Grid_Eff,
        CAST((MAX(Carbon_Intensity) OVER() - Carbon_Intensity) * 100.0 / NULLIF(MAX(Carbon_Intensity) OVER() - MIN(Carbon_Intensity) OVER(), 0) AS DECIMAL(10, 2)) AS Score_Low_Carbon,
        CAST((MAX(AQI) OVER() - AQI) * 100.0 / NULLIF(MAX(AQI) OVER() - MIN(AQI) OVER(), 0) AS DECIMAL(10, 2)) AS Score_Air_Quality,
        CAST((Smart_Infra - MIN(Smart_Infra) OVER()) * 100.0 / NULLIF(MAX(Smart_Infra) OVER() - MIN(Smart_Infra) OVER(), 0) AS DECIMAL(10, 2)) AS Score_Smart_Infra,
        CAST((Recycling_Rate - MIN(Recycling_Rate) OVER()) * 100.0 / NULLIF(MAX(Recycling_Rate) OVER() - MIN(Recycling_Rate) OVER(), 0) AS DECIMAL(10, 2)) AS Score_Recycling,

        -- Feature: Actionable Gaps to reach City X Benchmark (0.00 means this city IS the benchmark!)
        CAST(MAX(Renewable_Share) OVER() - Renewable_Share AS DECIMAL(10, 2)) AS Gap_Renewable_Pct,
        CAST(Grid_Loss - MIN(Grid_Loss) OVER() AS DECIMAL(10, 2)) AS Excess_Grid_Loss_Pct,
        CAST(Carbon_Intensity - MIN(Carbon_Intensity) OVER() AS DECIMAL(10, 2)) AS Excess_Carbon_Intensity,
        CAST(AQI - MIN(AQI) OVER() AS DECIMAL(10, 2)) AS Excess_AQI_Points,
        CAST(MAX(Smart_Infra) OVER() - Smart_Infra AS DECIMAL(10, 2)) AS Gap_Smart_Infra_Pct,
        CAST(MAX(Recycling_Rate) OVER() - Recycling_Rate AS DECIMAL(10, 2)) AS Gap_Recycling_Pct
    FROM City_Metrics
)
SELECT 
    CityName,
    -- Overall Weighted Energy & Sustainability Index
    CAST((Score_Renewable * 0.25 + Score_Grid_Eff * 0.20 + Score_Low_Carbon * 0.20 + Score_Air_Quality * 0.15 + Score_Smart_Infra * 0.10 + Score_Recycling * 0.10) AS DECIMAL(10, 2)) AS Overall_Energy_Score,
    -- Individual Dimension Scores
    Score_Renewable,
    Score_Grid_Eff,
    Score_Low_Carbon,
    Score_Air_Quality,
    Score_Smart_Infra,
    Score_Recycling,
    -- Gap Columns (For Recommendation Table / Bar Charts)
    Gap_Renewable_Pct,
    Excess_Grid_Loss_Pct,
    Excess_Carbon_Intensity,
    Excess_AQI_Points,
    Gap_Smart_Infra_Pct,
    Gap_Recycling_Pct
FROM Normalized_And_Gaps
ORDER BY Overall_Energy_Score DESC;