# Egyptian Traffic & Public Transit — Cleaning, EDA & KPIs

A notebook that cleans a daily traffic and public-transit dataset for five Egyptian governorates, adds a few performance features, explores the data with 12 charts, and exports a KPI report and a cleaned CSV.

| | |
|---|---|
| **Notebook** | `Traffic_python.ipynb` |
| **Input file** | `Traffic.xlsx` (sheet `Perfect Audited Traffic Data`) |
| **Governorates** | Cairo, Alexandria, Gharbia (Tanta), Suez, Luxor |
| **Period** | 2021–2025 (taken from the report title and export file name; the notebook does not print the exact date range) |
| **Outputs** | `KPI Report/Traffic_2021_2025_cleaned.csv`, `KPI Report/kpi_report.txt`, `Traffic_profile.html` |

> **Note on results:** the notebook was uploaded without saved outputs (no printed tables, no rendered charts) and `Traffic.xlsx` was not provided. This README therefore documents the code and what each chart shows, but it contains **no numeric insights or chart images**. See [Insights & charts](#insights--charts) for how to add them.

---

## Table of Contents
1. [Workflow](#workflow)
2. [Requirements & how to run](#requirements--how-to-run)
3. [Input data](#input-data)
4. [Cleaning](#cleaning)
5. [Outlier detection](#outlier-detection)
6. [Engineered features](#engineered-features)
7. [KPIs](#kpis)
8. [Insights & charts](#insights--charts)
9. [Outputs](#outputs)
10. [Known issues & notes](#known-issues--notes)

---

## Workflow

1. Import libraries and define the colour palette
2. Load the data and (optionally) profile it
3. Clean with the `Cleaner` class
4. Flag outliers per governorate
5. Engineer features
6. Compute KPIs
7. Correlation analysis
8. Visualise (12 charts)
9. Write the KPI report and export the cleaned data

## Requirements & how to run

**Libraries:** `pandas`, `numpy`, `matplotlib`, `seaborn`, `openpyxl`, `ydata-profiling`

```bash
pip install pandas numpy matplotlib seaborn openpyxl "numpy<2.4" "numba<0.61" ydata-profiling
```

1. Put `Traffic.xlsx` next to the notebook.
2. Run all cells top to bottom. The profiling cell is marked optional and is the slowest.
3. The notebook creates a `KPI Report/` folder and writes the report and cleaned CSV there.

## Input data

Column names below are the cleaned (snake_case) names the code uses.

| Group | Columns |
|---|---|
| **Time / location** | `date`, `year`, `month`, `day_of_week`, `governorate`, `data_benchmark_source` (if present) |
| **Traffic** | `daily_traffic_volume_k_vehicles` |
| **Congestion** | `avg_congestion_level` (%), `rush_hour_congestion` (%) |
| **Speed & time** | `average_speed_km_h`, `rush_hour_speed_km_h`, `travel_time_per_10km_minutes`, `annual_time_lost_in_traffic_hours` |
| **Public transit** | `metro_daily_ridership_k_passengers`, `public_bus_tram_ridership_k_passengers` |

The rush-hour heatmap expects `day_of_week` values such as `Friday (Weekend)` and `Saturday (Weekend)`; Friday and Saturday are treated as the Egyptian weekend.

## Cleaning

Cleaning is done by a `Cleaner` class whose methods are chained:

```python
df = (Cleaner(df).fix_column_names().clean_strings()
        .fix_dates(cols=["date"], sort_by_cols=["governorate", "date"], enrich_time_cols=True)
        .drop_duplicates().fill_missing()
        .flag_high_rush_congestion(threshold=30.0)
        .order_columns().get_data())
```

| Method | What it does |
|---|---|
| `fix_column_names` | Lower-case snake_case names with units removed, e.g. `Average Speed (km/h)` → `average_speed_km_h` |
| `clean_strings` | Strips whitespace from text columns |
| `fix_dates` | Converts `date` to datetime and adds `year`, `quarter`, `month_num`, `month`, `day`, `day_name`, `dayofweek` and `is_weekend` (Friday and Saturday); sorts by governorate and date |
| `drop_duplicates` | Removes duplicate rows |
| `fill_missing` | Median for numeric columns, mode for text columns |
| `flag_high_rush_congestion` | Adds `high_rush_congestion_flag` = 1 when `rush_hour_congestion` ≥ 30 **and** is above `avg_congestion_level` |
| `order_columns` | Puts date, calendar and identifier columns first |

The notebook does not print how many rows were removed or how many values were filled, so run it to see the counts.

## Outlier detection

`detect_outliers()` applies the 1.5 × IQR rule **within each governorate** and adds one `<column>_outlier` flag (0/1) per measure. Outliers are flagged, not removed, and the function returns a table of counts.

Measures checked: `daily_traffic_volume_k_vehicles`, `avg_congestion_level`, `rush_hour_congestion`, `average_speed_km_h`, `rush_hour_speed_km_h`, `travel_time_per_10km_minutes`, `annual_time_lost_in_traffic_hours`, `metro_daily_ridership_k_passengers`, `public_bus_tram_ridership_k_passengers`.

## Engineered features

| Feature | Definition |
|---|---|
| `rush_congestion_gap` | `rush_hour_congestion` − `avg_congestion_level` |
| `speed_drop_km_h` | `average_speed_km_h` − `rush_hour_speed_km_h` |
| `total_public_transit_k` | Metro + bus/tram ridership (thousand passengers) |
| `traffic_volume_category` | High (≥ 1,500 K vehicles), Medium (≥ 500 K), otherwise Low |
| `order_month`, `order_month_name`, `order_year` | Calendar fields from `date` (they duplicate `month_num`, `month` and `year`) |
| `high_rush_congestion_flag` | See [Cleaning](#cleaning) |
| `<measure>_outlier` | See [Outlier detection](#outlier-detection) |

## KPIs

`make_report()` writes the following to `KPI Report/kpi_report.txt`:

- Total traffic volume (K vehicles)
- Total public-transit ridership, split into metro and bus/tram
- Metro share of public transit, for all governorates and for Cairo only
- Rush-hour vs average congestion ratio (mean rush ÷ mean average)
- Number of governorates and number of unique days
- Traffic share of Cairo and Alexandria
- Governorate with the highest traffic volume
- Governorate with the highest average travel time per 10 km
- Governorate with the highest average speed
- Governorate with the most annual hours lost in the latest year
- Peak traffic month (highest average daily volume)

A shorter version of the same KPIs is also printed in the notebook, along with the average annual hours lost per governorate in the latest year.

## Insights & charts

The notebook defines 12 charts. The table says what each shows and what to look for once it is run.

| # | Chart | What it shows | What to look for |
|---|---|---|---|
| 1 | Monthly traffic volume & average congestion | Line chart with two axes: monthly sum of daily traffic volume and monthly mean congestion | Whether congestion rises and falls with volume over time |
| 2 | Average vs rush-hour speed by governorate | Grouped bars, sorted by average speed | Size of the rush-hour slowdown in each city |
| 3 | Public transit ridership by governorate | Stacked bars of metro and bus/tram totals | Which cities rely on metro vs bus/tram |
| 4 | Traffic volume share by governorate | Donut chart | How concentrated traffic is (Cairo vs the rest) |
| 5 | Top 10 records by travel time per 10 km | Horizontal bars labelled by governorate and date | Which days and cities are the worst |
| 6 | Average congestion vs average speed | Scatter of a 1,500-row sample, coloured by governorate | Whether higher congestion means lower speed, and how the cities cluster |
| 7 | Correlation heatmap | Correlations among the nine core measures | Strong links such as volume and congestion, or rush-hour speed and travel time |
| 8 | Daily traffic volume, top 10 months | Boxplots on a log scale | How spread-out daily volume is in the busiest months |
| 9 | Seasonal monthly congestion pattern | One line per governorate, January–December | Seasonal peaks and which cities are most affected |
| 10 | Annual public transit ridership | Stacked bars of metro and bus/tram by year | Growth in ridership over the period |
| 11 | Rush-hour speed vs travel time per 10 km | Scatter with regression line | How closely speed explains travel time |
| 12 | Rush-hour congestion by governorate and day of week | Annotated heatmap | Weekday vs weekend differences per city |

The notebook also prints two key correlations: daily traffic volume vs average congestion, and rush-hour speed vs travel time per 10 km.

**To add real charts and insights:** re-run the notebook in full and save it with its outputs, or share `Traffic.xlsx`, and the charts and numeric findings can be added to this section in the same way as the other READMEs.

## Outputs

| File | Description |
|---|---|
| `Traffic_profile.html` | Optional automated profiling report of the raw data |
| `KPI Report/kpi_report.txt` | Text KPI summary |
| `KPI Report/Traffic_2021_2025_cleaned.csv` | Cleaned dataset with all engineered columns and flags (UTF-8 with BOM) |

---

## Known issues & notes

- **The data is loaded twice.** The first load reads the default sheet; the cleaning cell then reloads the sheet `Perfect Audited Traffic Data`. Only the second one is cleaned, so the first load is redundant.
- **Duplicate calendar columns.** `order_month`, `order_month_name` and `order_year` repeat `month_num`, `month` and `year`.
- **Chart 1 sums daily volume across governorates per month,** so months with more days look busier. Mean daily volume would be a fairer comparison. The KPI "peak traffic month" uses the *mean*, so the two can disagree.
- **Hard-coded names and limits.** The charts index `GOV_COLORS` by governorate name (a different spelling, such as `Gharbia` instead of `Gharbia (Tanta)`, raises a `KeyError`). Chart 12 expects exact `day_of_week` labels, and charts 6 and 9 fix the y-axis ranges (10–55 and 0–45), which would clip values outside them.
- **Time-lost KPI uses the latest year only,** averaged per governorate, so it reflects one year, not the whole period.
- **The rush-congestion threshold (30) and the volume categories (500 / 1,500 K vehicles)** are fixed numbers chosen in the code; adjust them if the data scale differs.
- **Language:** one printed message is in Arabic.
