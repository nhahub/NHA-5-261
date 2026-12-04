# Energy & Sustainability — Data Cleaning, Feature Engineering & EDA (2021–2026)

A notebook that cleans a daily energy and sustainability dataset for five Egyptian governorates, builds 65 additional features (including a composite sustainability score), explores the data with 9 charts, and produces a KPI report and a cleaned CSV.

| | |
|---|---|
| **Notebook** | `Energy_Sustainability.ipynb` |
| **Input file** | `Energy & sustainability.xlsx` |
| **Coverage** | 1 Jan 2021 – 20 Oct 2026 (2,119 days × 5 governorates = **10,595 rows**) |
| **Governorates** | Cairo, Alexandria, Gharbia (Tanta), Luxor, Suez |
| **Outputs** | `KPI Report/Energy_Sustainability_cleaned.csv` (10,595 rows × 87 columns), `KPI Report/kpi_report.txt`, `Energy.html` (profiling report) |

---

## Table of Contents
1. [Workflow](#workflow)
2. [Requirements & how to run](#requirements--how-to-run)
3. [Input data](#input-data)
4. [Cleaning](#cleaning)
5. [Outlier detection](#outlier-detection)
6. [Feature engineering](#feature-engineering)
7. [KPI report](#kpi-report)
8. [Outputs](#outputs)
9. [Insights & charts](#insights--charts)
10. [Conclusions](#conclusions)
11. [Known issues & notes](#known-issues--notes)

---

## Workflow

0. Import libraries
1. Check the raw data (automated profiling report)
2. Clean the data (object-oriented `Cleaner` class)
3. Feature engineering
4. EDA
5. Visualisation (9 charts)
6. KPIs
7. Report and export of the cleaned data

## Requirements & how to run

**Libraries:** `pandas`, `numpy`, `matplotlib`, `seaborn`, `openpyxl`, `ydata-profiling`

```bash
pip install pandas numpy matplotlib seaborn openpyxl "numpy<2.4" "numba<0.61" ydata-profiling
```

1. Put `Energy & sustainability.xlsx` next to the notebook (or edit `datapath`).
2. Run all cells top to bottom. The profiling step (`ProfileReport`) is the slowest.
3. The notebook creates a `KPI Report/` folder and writes the report and cleaned CSV there.

> The saved notebook is about 23 MB because the profiling report is embedded in its outputs. Clear the outputs of the profiling cell if you need a smaller file.

## Input data

22 columns in the raw sheet:

| Group | Columns |
|---|---|
| **Time** | `Date`, `Year`, `Month`, `Day of Week` |
| **Location / type** | `Governorate`, `Sector Focus` |
| **Electricity grid** | `Daily Elec Consumption (GWh)`, `Peak Grid Load (MW)`, `Grid Loss Rate (%)` |
| **Renewables** | `Renewable Generation (GWh)`, `Renewable Energy Share (%)`, `Solar Capacity (MW)`, `Wind Capacity (MW)` |
| **Emissions & air** | `Daily CO2 Emissions (Ktons)`, `Carbon Intensity (g CO2/kWh)`, `Air Quality Index (AQI)` |
| **City services** | `Street LED Ratio (%)`, `Clean Transport Share (%)`, `Daily Solid Waste (Tons)`, `Waste Recycling Rate (%)`, `Daily Water Consumption (M Million m3)`, `Smart Metering Coverage (%)` |

Each governorate has exactly 2,119 rows, and each of the five `Sector Focus` labels also appears 2,119 times, so it behaves as a per-governorate attribute (for example, Alexandria is *Industrial & Residential*).

## Cleaning

Cleaning is done by a `Cleaner` class whose methods are chained:

```python
df = (Cleaner(df).fix_column_names().clean_strings()
        .fix_dates(cols=["date"], sort_by_cols=["governorate", "date"])
        .drop_duplicates().fill_missing()
        .flag_capped_renewable_share().get_data())
```

| Method | What it does |
|---|---|
| `fix_column_names` | Lower-case snake_case names with units removed, e.g. `Daily Elec Consumption (GWh)` → `daily_elec_consumption_gwh` |
| `clean_strings` | Strips whitespace from text columns |
| `fix_dates` | Converts `date` to datetime and sorts by governorate and date |
| `drop_duplicates` | Removes duplicate rows (**0** found) |
| `fill_missing` | Median for numeric columns, mode for text columns (the notebook does not print how many values were filled) |
| `flag_capped_renewable_share` | Adds `is_renewable_share_capped` = 1 when the reported share sits at the 25% ceiling while the share recalculated from generation ÷ consumption is more than 0.5 points higher |

## Outlier detection

IQR (1.5 × IQR) flags are added as boolean columns for 16 measures, computed two ways:

- `<col>_outlier`: **global**, across all rows
- `<col>_gov_outlier`: **within each governorate**, which is better for comparing a city against itself

Outliers are **flagged, not removed**.

| Measure | Global | Within governorate |
|---|---:|---:|
| `renewable_generation_gwh` | 4,238 | 248 |
| `wind_capacity_mw` | 2,119 | 0 |
| `daily_solid_waste_tons` | 2,119 | 6 |
| `peak_grid_load_mw` | 1,460 | 0 |
| `clean_transport_share` | 514 | 0 |
| `daily_water_consumption_m_million_m3` | 304 | 0 |
| `daily_elec_consumption_gwh` | 91 | 0 |
| `daily_co2_emissions_ktons` | 89 | 0 |
| `carbon_intensity_g_co2_kwh` | 71 | 75 |
| `air_quality_index_aqi` | 1 | 129 |
| `grid_loss_rate` | 0 | 84 |
| Other five measures* | 0 | 0 |

\*`renewable_energy_share`, `solar_capacity_mw`, `street_led_ratio`, `waste_recycling_rate`, `smart_metering_coverage`.

Large global counts mostly reflect structural differences between governorates (for example, Cairo is far larger than Luxor), not data errors. The within-governorate flags show genuine local spikes.

## Feature engineering

The final table has **87 columns**: 22 cleaned originals, 32 outlier flags and 33 engineered features.

| Group | Columns |
|---|---|
| **Calendar & cyclical** | `month_num`, `quarter`, `day_of_year`, `is_weekend` (Friday and Saturday), `season`, `month_sin`, `month_cos` |
| **Grid efficiency** | `avg_load_mw`, `grid_load_factor` (average ÷ peak load), `peak_to_avg_ratio`, `lost_elec_gwh`, `net_delivered_elec_gwh`, `non_renewable_gen_gwh` |
| **Renewable capacity** | `total_re_capacity_mw`, `solar_to_re_cap_ratio`, `re_capacity_utilization_pct` |
| **Emissions & circular economy** | `est_avoided_co2_ktons`, `co2_per_net_gwh`, `recycled_waste_tons`, `landfill_waste_tons`, `water_to_elec_ratio` |
| **Air quality** | `aqi_category`: Good (≤50), Moderate (≤100), USG (≤150), Unhealthy (>150) |
| **Composite score** | `sustainability_score_0_100` |
| **Time series** (per governorate) | `elec_lag_1d`, `elec_lag_7d`, `elec_dod_pct`, `elec_roll7_mean`, `elec_roll30_mean`, `elec_roll7_std`, `elec_vs_gov_mean_ratio`, `aqi_lag_1d`, `aqi_roll7_mean`, `co2_roll7_mean` |

**Sustainability score (0–100):** each indicator is min-max scaled, then the eight scaled values are averaged with equal weights.
- *Higher is better:* renewable energy share, street LED ratio, clean transport share, waste recycling rate, smart metering coverage.
- *Lower is better:* grid loss rate, carbon intensity, AQI.

## KPI report

Generated by `make_report()` and saved to `KPI Report/kpi_report.txt`.

| KPI | Value |
|---|---|
| Total records | 10,595 |
| Total electricity consumption | 359,564.01 GWh |
| Average daily consumption (per governorate-day) | 33.94 GWh |
| Maximum peak grid load | 12,225.10 MW |
| Total renewable generation | 15,830.53 GWh |
| Average renewable energy share | 8.11% |
| Total CO₂ emissions | 159,987.24 ktons |
| Total estimated avoided CO₂ | 7,043.73 ktons |
| Average AQI | 92.24 |
| Average sustainability score | 44.65 |
| Highest total consumption | Cairo |
| Highest mean sustainability score | Luxor |
| Worst / best mean AQI | Cairo / Luxor |
| Sector with highest consumption | Residential & Commercial |
| Season with highest mean consumption | Summer |
| Month with highest consumption | July 2026 |

## Outputs

| File | Description |
|---|---|
| `Energy.html` | Automated data-profiling report of the raw data |
| `KPI Report/kpi_report.txt` | Text KPI summary |
| `KPI Report/Energy_Sustainability_cleaned.csv` | Final dataset, 10,595 rows × 87 columns |

---

## Insights & charts

### Governorate profile

| Governorate | Avg consumption (GWh/day) | Avg peak load (MW) | Avg renewable share | Avg AQI | Avg CO₂ (ktons/day) |
|---|---:|---:|---:|---:|---:|
| Cairo | **80.76** | **8,008.67** | 1.51% | **121.48** | **35.93** |
| Alexandria | 42.60 | 2,777.38 | 3.77% | 85.42 | 18.95 |
| Suez | 25.01 | 1,835.50 | 13.93% | 108.78 | 11.13 |
| Gharbia (Tanta) | 15.33 | 1,028.31 | 1.59% | 95.32 | 6.82 |
| Luxor | 5.98 | 440.27 | **19.76%** | **50.19** | 2.66 |

Cairo's average accounts for about 48% of the combined average of the five governorates.

### Chart 1 — AQI range, mean and median by governorate

Cairo has the worst air (mean 121, range 111–144) and Luxor the best (mean 50, range 40–71). Within each governorate AQI varies narrowly (standard deviation about 3.4–3.8), so differences are mainly *between* cities, not over time.

![AQI by governorate](images/01_aqi_by_governorate.png)

### Chart 2 — Correlation of features with AQI

AQI correlates positively and equally (r = 0.67) with electricity consumption, CO₂ emissions and peak grid load. It has no relationship with carbon intensity (≈ 0) and a negative one with the sustainability score (−0.55). See [Known issues](#known-issues--notes): only 5 of the 10 intended features appear in this chart.

![Correlations with AQI](images/02_aqi_correlations.png)

### Chart 3 — Renewable share vs sustainability score

The governorates form distinct clusters:
- **Luxor** sits top-right: 15–25% renewable share and scores of roughly 55–80.
- **Suez** sits in the middle: about 10–20% share and scores of roughly 30–58.
- **Cairo** and **Gharbia** have the lowest shares (about 1–2%), and **Alexandria** about 3–5%.
- Gharbia has the lowest scores (about 12–32).
- The vertical stripe at 25% is the share ceiling that the `is_renewable_share_capped` flag refers to.

![Renewable share vs sustainability score](images/03_renewable_vs_score.png)

### Chart 4 — Outlier counts: global vs within-governorate IQR

For the grid-efficiency features, global flags are far higher than within-governorate flags. `total_re_capacity_mw` is flagged about 2,100 times globally and almost never within a governorate, which confirms it reflects differences between cities. `peak_to_avg_ratio` (about 2,060 vs about 330) and `grid_load_factor` (about 680 vs about 180) are the features where local daily spikes remain.

![Outlier counts](images/04_outlier_counts.png)

### Chart 5 — Monthly electricity consumption by governorate

Stacked monthly means of daily consumption. Cairo is the largest layer, and the seasonal swing is visible in the stack, with summer months highest.

![Monthly consumption by governorate](images/05_monthly_consumption_stacked.png)

### Chart 6 — Seasonal CO₂ emissions vs avoided CO₂

| Season | Avg consumption (GWh/day) | Avg peak load (MW) |
|---|---:|---:|
| Winter | 25.91 | 2,151.08 |
| Spring | 35.74 | 2,967.87 |
| **Summer** | **41.55** | **3,450.47** |
| Autumn | 31.75 | 2,636.48 |

Summer consumption is about 60% above winter, and daily CO₂ rises the same way (18.48 vs 11.53 ktons). Estimated avoided CO₂ stays small (about 0.67 ktons/day in summer). Across the whole period, avoided CO₂ is only 4.4% of emitted CO₂ (7,043.73 vs 159,987.24 ktons).

![Seasonal CO2](images/06_seasonal_co2.png)

### Chart 7 — Grid load factor by governorate

Load factor is average load ÷ peak load, so a higher value means a flatter, more efficient demand profile.
- **Cairo** is lowest, at about 0.43, with the most peaky demand.
- **Alexandria** is highest, at about 0.65, followed by **Gharbia** at about 0.62.
- **Luxor** and **Suez** sit around 0.57–0.58.

Load factor is also negatively correlated with consumption (r = −0.63): the bigger the load, the peakier it is.

![Load factor violin](images/07_load_factor_violin.png)

### Chart 8 — AQI category breakdown

| Governorate | Share of days |
|---|---|
| Cairo | 100% USG (Unhealthy for Sensitive Groups) |
| Suez | 99% USG |
| Gharbia | 93% Moderate, 7% USG |
| Alexandria | about 100% Moderate |
| Luxor | 54% Good, 46% Moderate |

Cairo and Suez never reach the Good or Moderate bands, and no governorate reaches the Unhealthy band.

![AQI categories](images/08_aqi_categories.png)

### Chart 9 — Sustainability score over time

The monthly mean score rises steadily from about 35 (Jan 2021) to about 55 (Oct 2026), with only brief plateaus. The min-max band moves upward as well, so the whole group improves, not just the best city.

![Sustainability trend](images/09_sustainability_trend.png)

---

## Conclusions

1. **Load and emissions are concentrated in Cairo:** highest consumption (80.76 GWh/day, 171,136.93 GWh in total) and worst mean AQI (121.48).
2. **Luxor performs best:** highest sustainability score (66.08/100), highest renewable share (19.76%) and lowest AQI (50.19), alongside the lowest load.
3. **Structural vs local outliers:** global IQR flags differences between governorates, while within-governorate IQR isolates genuine local daily spikes.
4. **Clear summer seasonality:** consumption 41.55 vs 25.91 GWh/day (summer vs winter) and CO₂ 18.48 vs 11.53 ktons/day, with avoided CO₂ staying modest.
5. **Score drivers:** the sustainability score correlates most strongly with smart metering coverage (r = 0.944), waste recycling rate (0.906) and solar capacity (0.865), and negatively with grid loss rate (−0.555) and AQI (−0.547).

## Known issues & notes

- **Header says 8 charts; the notebook produces 9.**
- **Chart 2 is missing five features.** Its candidate list uses names ending in `_pct` (such as `grid_loss_rate_pct`), but `fix_column_names` removes the units, so those columns are called `grid_loss_rate`, `renewable_energy_share`, `street_led_ratio`, `clean_transport_share` and `smart_metering_coverage`. The code silently skips names it cannot find. Removing the `_pct` suffixes would show all 10 features. Chart 3 and the KPI report already handle both spellings.
- **Chart colours:** the palette has very similar pale tones (for example *Good* and *USG* in Chart 8, and *Suez* and *Cairo* in Chart 3), so use the table above to read them.
- **Score correlations are partly by construction.** The sustainability score is built from the same indicators it is correlated with (smart metering, recycling, grid loss, AQI), so those relationships are expected to be strong.
- **Correlations with AQI mostly reflect differences between cities,** since AQI hardly changes within a governorate.
- **Duplicated cells:** EDA "Cell 3" appears twice in the notebook and gives identical output.
- **Language:** some code comments and one printed message are in Arabic.
- **Date range** ends on 20 Oct 2026, so annual totals for 2026 are not comparable with full years.
