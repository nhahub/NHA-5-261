# Egypt Weather & Environment — Cleaning, EDA & KPIs

A notebook that cleans a daily weather and air-quality dataset for Egyptian cities, adds a few derived features, explores the data with 12 charts, and exports a KPI report and a cleaned Excel file ready for SQL and BI modelling.

| | |
|---|---|
| **Notebook** | `Egypt_Weather_Environment_Cleaning_EDA__1_.ipynb` |
| **Input file** | `weather edited.xlsx` (sheet `Weather & Environment Data`) |
| **Cities** | Cairo, Gharbia (Tanta), Luxor and Alexandria are named in the conclusions; the notebook does not print the full city list or the date range |
| **Grain** | One row per city per day |
| **Outputs** | `KPI Report/weather_kpi_report.txt`, `Cleaned Data/Weather_Environment_Data_cleaned.xlsx` |

> **Note on results:** the notebook was uploaded without saved outputs (no printed tables, no rendered charts) and `weather edited.xlsx` was not provided. This README therefore documents the code and what each chart shows, but it contains **no verified numeric insights or chart images**. See [Insights & charts](#insights--charts) for how to add them.

---

## Table of Contents
1. [Workflow](#workflow)
2. [Requirements & how to run](#requirements--how-to-run)
3. [Input data](#input-data)
4. [Cleaning](#cleaning)
5. [Outlier detection](#outlier-detection)
6. [Engineered features](#engineered-features)
7. [EDA](#eda)
8. [KPI report](#kpi-report)
9. [Insights & charts](#insights--charts)
10. [Outputs](#outputs)
11. [Known issues & notes](#known-issues--notes)

---

## Workflow

1. Import libraries and check the raw data
2. Clean the data (OOP `Cleaner` class and IQR outlier flags)
3. Feature engineering
4. EDA
5. Visualisation (12 charts)
6. KPI report
7. Export the cleaned data and conclusions

## Requirements & how to run

**Libraries:** `pandas`, `numpy`, `matplotlib`, `seaborn`, `openpyxl`

```bash
pip install pandas numpy matplotlib seaborn openpyxl
```

1. Put `weather edited.xlsx` next to the notebook (or edit `datapath`).
2. Run all cells top to bottom (the notebook uses `display()`, so run it in Jupyter or Colab).
3. The notebook creates `KPI Report/` and `Cleaned Data/` folders and writes the outputs there.

## Input data

Column names below are the cleaned (snake_case) names the code uses.

| Group | Columns |
|---|---|
| **Identifiers** | `city`, `date` |
| **Temperature** | `avg_temperature_c`, `max_temperature_c`, `min_temperature_c` |
| **Precipitation & wind** | `precipitation_mm`, `max_wind_speed_km_h` |
| **Air quality** | `pm10_g_m`, `pm2_5_g_m`, `nitrogen_dioxide_no2_g_m`, `ozone_o3_g_m` (µg/m³), `european_aqi_daily_avg`, `us_aqi_daily_avg` |

## Cleaning

Cleaning is done by a `Cleaner` class whose methods are chained:

```python
df = (Cleaner(df).fix_column_names().clean_strings()
        .fix_dates(cols=["date"], sort_by_cols=["city", "date"])
        .drop_duplicates(subset=["city", "date"])
        .fill_missing().get_data())
```

| Method | What it does |
|---|---|
| `fix_column_names` | Lower-case snake_case names with units and symbols removed |
| `clean_strings` | Strips leading and trailing whitespace and collapses repeated spaces in text columns |
| `fix_dates` | Converts `date` to datetime and sorts by city and date |
| `drop_duplicates` | Removes duplicate `city` + `date` records |
| `fill_missing` | Median for numeric columns, mode for text columns |

The notebook prints the raw missing-value counts, the number of duplicate rows removed and the first rows after cleaning, but those results are not saved in the uploaded file.

## Outlier detection

`flag_outliers()` applies the 1.5 × IQR rule to the **whole dataset** (not per city) and adds a boolean `<column>_outlier` flag for each of these measures: `avg_temperature_c`, `precipitation_mm`, `max_wind_speed_km_h`, `pm10_g_m`, `pm2_5_g_m`, `us_aqi_daily_avg`. A summary table gives the lower and upper bound and the outlier count for each.

Outliers are **flagged, not removed**; the notebook's conclusion explains that extreme values reflect real weather and pollution events.

## Engineered features

| Feature | Definition |
|---|---|
| `temp_range_c` | `max_temperature_c` − `min_temperature_c` |
| `pm25_pm10_ratio` | `pm2_5_g_m` ÷ `pm10_g_m` (NaN when PM10 is 0) |
| `year`, `month` | Calendar fields from `date` |
| `season` | Winter (Dec–Feb), Spring (Mar–May), Summer (Jun–Aug), Autumn (Sep–Nov) |
| `temp_tier` | Hot (average temperature ≥ 28 °C), Warm (≥ 20 °C), otherwise Cool |
| `air_quality_tier` | Good (US AQI ≤ 50), Moderate (≤ 100), otherwise "Unhealthy for Sensitive" |
| `<measure>_outlier` | See [Outlier detection](#outlier-detection) |

## EDA

The EDA cells print:
- **Overall figures:** total records, number of cities, average temperature, total precipitation, average maximum wind speed, and average PM2.5, PM10 and US AQI.
- **Correlation matrix** of the core weather and pollution measures, plus two key correlations: PM2.5 vs US AQI, and average temperature vs ozone.
- **City table:** days, average and maximum temperature, total precipitation, average wind, PM2.5, PM10 and US AQI, sorted by AQI.
- **Temperature-tier and season tables:** day counts and average AQI (and wind or temperature).
- **Outlier bounds and counts** for the six flagged measures.

## KPI report

`make_report()` writes the following to `KPI Report/weather_kpi_report.txt`:

- Total records, number of cities and date range
- Overall average temperature and maximum temperature
- Total precipitation and average maximum wind speed
- Average PM2.5, PM10 and US AQI
- City with the highest and the lowest average US AQI
- Hottest city (average temperature) and wettest city (total precipitation)
- Most common temperature tier by record count

## Insights & charts

The notebook defines 12 charts. The table says what each shows and what to look for once it is run.

| # | Chart | What it shows | What to look for |
|---|---|---|---|
| 5.1 | Average US AQI & temperature by city | Two lines across cities, sorted by AQI | Whether hotter cities also have worse air |
| 5.2 | Total precipitation and average max wind by city | Grouped bars | Wettest and windiest cities |
| 5.3 | Average PM2.5 vs PM10 by city | Grouped bars | Which cities have the most particulate pollution, and the fine-to-coarse split |
| 5.4 | Average US AQI by temperature tier | Bars for Cool, Warm, Hot | Whether hot days have worse air |
| 5.5 | Average temperature by month | Horizontal bars sorted by value | The hottest and coolest months |
| 5.6 | PM2.5 vs US AQI | Scatter | How tightly PM2.5 drives AQI |
| 5.7 | Correlation heatmap | Correlations among ten weather and pollution measures | Strong links and pollutant clusters |
| 5.8 | Average US AQI by season | Horizontal bars | The season with the worst air |
| 5.9 | Average temperature distribution by city | Boxplots sorted by median | Spread and extreme days per city |
| 5.10 | Average US AQI by city | Horizontal bars | City ranking by air quality |
| 5.11 | Average max wind speed by temperature tier | Bars | Whether wind differs between cool, warm and hot days |
| 5.12 | Average temperature vs ozone (O₃) by city | Scatter, one colour per city | Whether ozone rises with temperature, and how cities differ |

**The notebook's own conclusions** (written by the author; they could not be checked here because the outputs and data were not available):

1. Air-quality indicators (US AQI, PM2.5, PM10) vary clearly across cities, with Cairo and Gharbia (Tanta) higher on average than Luxor and Alexandria.
2. Temperature and precipitation follow distinct geographic and seasonal patterns: Luxor has the highest average temperatures, and Alexandria has the highest total rainfall and wind speeds.
3. Extreme values in precipitation, wind speed and particulate matter reflect real events and should be examined carefully, not dropped blindly, before SQL and BI modelling.

**To add real charts and numeric insights:** re-run the notebook in full and save it with its outputs, or share `weather edited.xlsx`, and the charts and figures can be added to this section in the same way as the other READMEs.

## Outputs

| File | Description |
|---|---|
| `KPI Report/weather_kpi_report.txt` | Text KPI summary |
| `Cleaned Data/Weather_Environment_Data_cleaned.xlsx` | Cleaned dataset with engineered columns and outlier flags |

---

## Known issues & notes

- **Outliers are computed across all cities together.** Because the cities have different climates and pollution levels, many flags will reflect differences *between* cities, not unusual days within a city. Computing the fences per city would isolate local extremes.
- **Missing values are filled with the global median or mode,** not the city median, which can blur differences between cities. The notebook does not print how many values were filled.
- **The air-quality tier is coarse.** Every value above 100 is labelled "Unhealthy for Sensitive", including readings above 150.
- **Chart 5.1 puts AQI and temperature on one axis** and joins cities with lines, although cities are categories; the different scales make the temperature line look flat.
- **Chart 5.5 shows month numbers sorted by value,** not in calendar order, so it ranks months but does not show the seasonal curve.
- **Chart 5.9 uses `labels=`** in `boxplot`, which newer Matplotlib versions (3.9 and later) flag as deprecated in favour of `tick_labels=`.
- **Two correlation cells use different column lists:** the first includes `european_aqi_daily_avg`, while the heatmap leaves it out.
- **Fixed thresholds:** the temperature tiers (28 °C and 20 °C) and AQI tiers (50 and 100) are set in the code and should be adjusted if the data scale differs.
- **Language:** one printed message is in Arabic.
