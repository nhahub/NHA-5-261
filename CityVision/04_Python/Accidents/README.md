# City Vision — Accidents & Vehicles Data Cleaning (2021–2026)

A data-cleaning, validation and exploration notebook for the **City Vision** project, which measures city performance for five Egyptian governorates: **Cairo, Alexandria, Gharbia, Luxor and Suez**.

The notebook takes the raw Excel file of daily traffic and safety records, cleans and validates it, engineers performance features, explores the results with charts, and exports an analysis-ready dataset.

| | |
|---|---|
| **Notebook** | `Accedents_Data_Cleaning.ipynb` |
| **Source dataset** | *Egypt Calibrated Daily Traffic & Safety Dataset (2021–2026)* |
| **Input file** | `Accidants_vehicle_2021-2026___1_.xlsx` |
| **Coverage** | 1 Jan 2021 – 1 Oct 2026 (2,100 days × 5 governorates = **10,500 rows**) |
| **Outputs** | `City_Vision_Accidents_Vehicles_Cleaned_2021_2026.csv` and `.xlsx` (10,500 rows × 35 columns) |

---

## Table of Contents
1. [Workflow](#workflow)
2. [Requirements & how to run](#requirements--how-to-run)
3. [Input data](#input-data)
4. [Cleaning steps](#cleaning-steps)
5. [Validation checks](#validation-checks)
6. [Engineered features](#engineered-features)
7. [Output dataset](#output-dataset)
8. [Insights & charts](#insights--charts)
9. [Limitations & notes](#limitations--notes)

---

## Workflow

1. Import libraries
2. Load data and run exploratory data analysis (EDA)
3. Clean the data (structure, types, duplicates, missing values)
4. Validate consistency, business logic and outliers
5. Engineer features
6. Derive insights
7. Visualise
8. Export the cleaned data

## Requirements & how to run

**Libraries:** `pandas`, `numpy`, `matplotlib`, `seaborn`, plus `openpyxl` for reading and writing `.xlsx`.

```bash
pip install pandas numpy matplotlib seaborn openpyxl jupyter
```

1. Place `Accidants_vehicle_2021-2026___1_.xlsx` in the same folder as the notebook (or edit `file_path` in section 2).
2. Run all cells top to bottom.
3. The cleaned CSV and Excel files are written to the working folder.

## Input data

The raw sheet has a **report title row** and a **blank row** above the real header, so reading it directly would give `Unnamed: N` column names. The notebook loads it with `header=None` and locates the header itself.

| Column | Description |
|---|---|
| `Date`, `Year`, `Month` | Calendar fields |
| `Governorate` | Cairo, Alexandria, Gharbia, Luxor, Suez |
| `Daily_Accidents` | Accidents recorded that day |
| `Fatalities_Deaths` | Deaths that day |
| `Injuries` | Injuries that day |
| `Licensed_Private_Cars`, `Licensed_Microbuses`, `Licensed_Buses`, `Licensed_Trucks_Freight`, `Licensed_Motorcycles` | Licensed fleet by vehicle type |
| `Total_Active_Vehicles` | Total licensed fleet |

## Cleaning steps

| # | Step | Result |
|---|---|---|
| 1 | **Fix sheet structure**: detect the row whose first cell is `Date`, promote it to the header, drop the title and blank rows | 2 rows removed |
| 2 | **Fix data types**: `Date` to datetime, `Governorate` trimmed and title-cased, every other column to numeric | 0 unparseable dates, 0 failed conversions |
| 3 | **Duplicates**: full-row duplicates and duplicates on the key `Date + Governorate` | 0 found |
| 4 | **Missing values**: median per governorate if any were present (reusable for future data refreshes) | 0 found |
| 5 | **Tidy up**: counts cast to `int64`, rows sorted by governorate and date | — |

The notebook also keeps a `cleaning_log` list that records each decision and prints it at the end.

## Validation checks

Each business rule is tested explicitly, and **every check returned 0 issues**:

- Every governorate has every calendar day (no gaps).
- `Year` and `Month` agree with `Date`.
- `Total_Active_Vehicles` equals the sum of the five vehicle types.
- No negative values.
- Deaths never exceed accidents.
- No casualties on days with zero accidents.

**Informational checks (kept, not errors):**
- **424 days (4.0%)** had accidents but no injuries or deaths. This is realistic for property-damage-only accidents.
- The fleet size jumps only on **1 January** (2022, 2023, 2025 and 2026; the largest jump is 3.35%) and grows slowly the rest of the year. This looks like a yearly registration update, not data-entry errors.

**Outliers** are flagged with the IQR rule *within each governorate* (cities differ greatly in size) but **not removed**, because high-accident days are real events for a city-performance study.

| Governorate | Outlier_Accidents | Outlier_Fatalities | Outlier_Injuries |
|---|---:|---:|---:|
| Alexandria | 13 | 2 | 12 |
| Cairo | 10 | 16 | 13 |
| Gharbia | 1 | 117 | 21 |
| Luxor | 1 | 155 | 61 |
| Suez | 1 | 37 | 6 |

> Fatality and injury flags are frequent in Luxor, Gharbia and Suez because most of their days have 0–1 deaths, which makes the IQR very narrow, so a single death counts as an "outlier". Read those flags with that in mind.

![Outlier boxplot](images/01_outlier_boxplot.png)

Accident-count outliers are rare (about 26 records in total) and stay plausible (maximum 31 accidents in a day, in Cairo).

## Engineered features

| Group | Columns |
|---|---|
| **Calendar** | `Quarter`, `Month_Name`, `Year_Month`, `Season`, `Day_Name`, `Day_Of_Week`, `Is_Weekend` (Friday and Saturday) |
| **Safety** | `Total_Casualties`, `Casualties_per_Accident`, `Fatality_Rate_pct` |
| **Exposure-adjusted** | `Accidents_per_100k_Vehicles`, `Deaths_per_100k_Vehicles` (fair comparison between big and small cities) |
| **Fleet composition** | `Private_Car_Share_pct`, `Motorcycle_Share_pct`, `Heavy_Vehicle_Share_pct` (buses and trucks) |
| **Severity** | `Severity_Level`: *No Accidents*, *Minor*, *Moderate* (≥1 death or ≥10 injuries), *Severe* (≥3 deaths) |
| **Trend** | `Accidents_7d_Avg`: 7-day rolling mean per governorate |
| **Risk tier** | `Governorate_Risk_Tier`: Low, Medium or High risk, from terciles of each governorate's average accidents per 100k vehicles |
| **Flags** | `Outlier_Accidents`, `Outlier_Fatalities`, `Outlier_Injuries`, `Is_Partial_Year` |

**Risk tiers:** Suez (1.86) and Gharbia (1.83) are *High Risk*; Alexandria (1.31) is *Medium*; Luxor (1.18) and Cairo (0.65) are *Low*.

## Output dataset

`City_Vision_Accidents_Vehicles_Cleaned_2021_2026.csv` (UTF-8 with BOM) and `.xlsx` (sheet `Cleaned Data`).

- **Shape:** 10,500 rows × 35 columns, 0 missing values, 0 duplicates
- **Column order:** identifiers, raw measures, engineered features, flags
- The notebook re-loads the CSV and confirms the row count matches.

---

## Insights & charts

### 1. Accidents per day fell until 2024, then levelled off

| Year | Accidents / day | Deaths / day |
|---|---:|---:|
| 2021 | 48.93 | 4.72 |
| 2022 | 46.04 | 4.75 |
| 2023 | 42.40 | 4.41 |
| 2024 | 39.28 | 4.02 |
| 2025 | 41.42 | 4.17 |
| 2026* | 41.54 | 3.93 |

\*2026 covers 1 Jan – 1 Oct only, so years are compared by daily average, not totals.

Daily accidents dropped about 20% from 2021 to 2024, then rose slightly and held near 41–42 per day.

![Average accidents per day by year](images/02_accidents_per_day_by_year.png)

### 2. Raw counts and exposure-adjusted rates tell opposite stories

| Governorate | Accidents | Deaths | Injuries | Avg fleet | Accidents / 100k vehicles | Deaths / 100k vehicles | Fatality rate % |
|---|---:|---:|---:|---:|---:|---:|---:|
| Suez | 7,192 | 1,004 | 7,847 | 184,377 | **1.86** | **0.26** | 13.28 |
| Gharbia | 25,316 | 1,789 | 40,544 | 660,162 | 1.83 | 0.13 | 7.14 |
| Alexandria | 21,196 | 2,083 | 26,373 | 774,615 | 1.31 | 0.13 | 9.70 |
| Luxor | 3,446 | 168 | 3,045 | 139,343 | 1.18 | 0.06 | 3.66 |
| Cairo | **33,867** | **4,090** | **49,076** | 2,484,902 | **0.65** | 0.08 | 11.99 |

- **Cairo** has the most accidents, deaths and injuries in absolute terms, simply because it has the largest fleet. Per vehicle it has the **lowest** accident rate.
- **Suez** and **Gharbia** have the highest accident rates per 100k vehicles. Suez also has the highest deaths per 100k vehicles.
- **Cairo** has the second-highest share of accidents that involve a death (11.99%), even though its accident rate is the lowest.

![Total accidents vs accidents per 100k vehicles](images/03_total_vs_per100k.png)

### 3. Monthly trend by governorate

The monthly average of daily accidents shows Cairo well above the others in absolute terms, with a visible decline across 2021–2024 and a plateau after.

![Monthly average daily accidents by governorate](images/04_monthly_trend_by_governorate.png)

### 4. Weekday has almost no effect

Averages per governorate-day range only from 8.44 to 8.79. Saturday (8.44) and Friday (8.51), the Egyptian weekend, are the lowest, by about 3%.

![Average daily accidents by day of week](images/05_day_of_week.png)

### 5. Summer peak, driven mainly by Alexandria

| Level | Months | Avg accidents / governorate-day |
|---|---|---|
| High | June – September | 8.96 – 9.14 |
| Other months | Oct – May | 8.34 – 8.62 |

The heatmap shows where the summer effect comes from:

- **Alexandria** jumps from about 1.1–1.2 to about 1.6 accidents per 100k vehicles in June–September.
- **Luxor** peaks in **December–February** (1.51 in December, 1.38 in February), the opposite season.
- **Cairo** (about 0.65), **Gharbia** (about 1.8) and **Suez** (about 1.7–2.0) stay roughly flat all year.

![Accidents per 100k vehicles by governorate and month](images/06_heatmap_gov_month.png)

### 6. Most governorate-days are moderate or severe

| Severity | Governorate-days | Share |
|---|---:|---:|
| Moderate | 5,787 | 55.1% |
| Minor | 3,087 | 29.4% |
| Severe | 985 | 9.4% |
| No Accidents | 641 | 6.1% |

![Severity distribution](images/07_severity_pie.png)

### 7. Correlations

- **Accidents and injuries** are almost linear (r = 0.93).
- **Accidents and fleet size** are strongly related (0.73 with total vehicles, 0.80 with motorcycles, 0.71 with trucks), because bigger cities have both more vehicles and more accidents.
- **Deaths** correlate more weakly with accidents (0.58) and injuries (0.52).
- **Accidents per 100k vehicles** has a mild *negative* correlation with fleet size (−0.40), so larger fleets do not mean higher per-vehicle risk here.
- Fleet columns are highly collinear (total vehicles vs trucks 0.99, vs motorcycles 0.94). Avoid using them together in a regression.

![Correlation matrix](images/08_correlation_matrix.png)

---

## Limitations & notes

- **2026 is a partial year** (to 1 Oct). Use per-day averages, or filter on `Is_Partial_Year`.
- **Internally consistent is not the same as authentic.** The dataset is titled *"Calibrated"* and the fleet columns change very smoothly day to day. The notebook shows the data is consistent, not that it is real. Compare it with an authorised source (such as CAPMAS or the Ministry of Interior) before drawing real-world conclusions.
- **Vehicle counts are a licensed fleet stock**, not vehicles actually on the road, so per-100k rates measure registered-fleet exposure, not traffic exposure.
- **Outlier flags are not errors.** All flagged rows are kept; see the caveat on narrow IQRs above.
- The notebook is written so the same pipeline can be re-run on future data refreshes.
