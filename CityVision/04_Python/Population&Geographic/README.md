# Egypt Geographic Data & Population — Cleaning, EDA & KPIs

A notebook that cleans a sector-level geographic and population dataset for five Egyptian governorates, adds a few derived features, explores the data with 12 charts, and exports a KPI report and a cleaned Excel file ready for SQL and Power BI modelling.

| | |
|---|---|
| **Notebook** | `Egypt_Geographic_Population_Cleaning_EDA.ipynb` |
| **Input file** | `Geographic Data &  Population.xlsx` (sheet `Unified_Integrated_Data`) |
| **Size** | 1,225 sectors × 20 columns, in 35 districts |
| **Governorates** | Cairo, Alexandria, Luxor, Suez, Tanta (the Gharbia governorate) |
| **Grain** | One row per geographic sector (`Sector_ID`) |
| **Outputs** | `KPI Report/kpi_report.txt`, `Cleaned Data/Unified_Integrated_Data_cleaned.xlsx`, `geographic_data_profile.html` |

---

## Table of Contents
1. [Workflow](#workflow)
2. [Requirements & how to run](#requirements--how-to-run)
3. [Input data](#input-data)
4. [Cleaning](#cleaning)
5. [Outlier detection](#outlier-detection)
6. [Engineered features](#engineered-features)
7. [KPI report](#kpi-report)
8. [Insights & charts](#insights--charts)
9. [Conclusions](#conclusions)
10. [Outputs](#outputs)
11. [Known issues & notes](#known-issues--notes)

---

## Workflow

1. Import libraries and check the raw data (including an automated profiling report)
2. Clean the data (OOP `Cleaner` class and IQR outlier flags)
3. Feature engineering
4. EDA
5. Visualisation (12 charts)
6. KPI report
7. Export the cleaned data and conclusions

## Requirements & how to run

**Libraries:** `pandas`, `numpy`, `matplotlib`, `seaborn`, `openpyxl`, `ydata-profiling` (optional)

```bash
pip install pandas numpy matplotlib seaborn openpyxl ydata-profiling
```

1. Put the Excel file next to the notebook and edit `datapath`, which is currently the Colab path `/content/Geographic Data &  Population.xlsx` (note the double space in the file name).
2. Run all cells top to bottom (the notebook uses `display()`, so run it in Jupyter or Colab).
3. The notebook creates `KPI Report/` and `Cleaned Data/` folders and writes the outputs there.

## Input data

20 columns in the raw sheet (cleaned snake_case names are used in the code):

| Group | Columns |
|---|---|
| **Identifiers** | `governorate`, `city_id`, `district_name`, `sector_id`, `sector_name` |
| **Location** | `latitude`, `longitude` |
| **Sector size & people** | `sector_area_sqkm`, `estimated_sector_population`, `population_density_per_sqkm` |
| **Roads & services** | `road_length_km`, `road_classification`, `pois_count` (points of interest), `spatial_density_pois_per_sqkm` |
| **GIS quality** | `gis_coverage_percent`, `spatial_integration_score` |
| **Governorate context** (repeated on every row) | `governorate_total_population_capmas`, `governorate_total_area_sqkm`, `governorate_inhabited_area_sqkm`, `governorate_inhabited_density_per_sqkm` |

## Cleaning

Cleaning is done by a `Cleaner` class whose methods are chained:

```python
df = (Cleaner(df).fix_column_names().clean_strings()
        .fix_dates(sort_by_cols=["governorate", "district_name", "sector_id"])
        .drop_duplicates(subset=["sector_id"])
        .fill_missing().flag_capped_renewable_share().get_data())
```

| Method | What it does | Result |
|---|---|---|
| `fix_column_names` | Lower-case snake_case names | — |
| `clean_strings` | Strips whitespace and collapses repeated spaces in text columns | — |
| `fix_dates` | Converts any column with "date" in its name to datetime and sorts | No date columns exist, so it only sorts |
| `drop_duplicates` | Removes duplicate `sector_id` rows | **0** removed |
| `fill_missing` | Median for numeric, mode for text columns | Count of filled values not printed |
| `flag_capped_renewable_share` | Leftover from the energy notebook | No effect here (the required columns do not exist) |

## Outlier detection

`flag_outliers()` applies the 1.5 × IQR rule to the **whole dataset** (not per governorate) and adds a boolean `<column>_outlier` flag. Outliers are flagged, not removed.

| Measure | Outliers (flagged in the cleaning step) |
|---|---:|
| `sector_area_sqkm` | 149 |
| `spatial_density_pois_per_sqkm` | 33 |
| `road_length_km` | 11 |
| `population_density_per_sqkm` | 0 |
| `pois_count` | 0 |

The later EDA table also counts `pois_per_road_km` (**9** outliers). See the [known issues](#known-issues--notes) for why it has no flag column.

| EDA outlier fences | Lower | Upper | Count |
|---|---:|---:|---:|
| `sector_area_sqkm` | −7.38 | 14.90 | 149 |
| `road_length_km` | −1.44 | 17.95 | 11 |
| `pois_count` | −30.50 | 125.50 | 0 |
| `pois_per_road_km` | −5.26 | 18.26 | 9 |

## Engineered features

| Feature | Definition |
|---|---|
| `pois_per_road_km` | `pois_count` ÷ `road_length_km` (NaN when road length is 0) |
| `pop_density_tier` | High (≥ 10,000 per km²), Medium (≥ 3,000), otherwise Low |
| `integration_tier` | High (spatial integration score ≥ 93), Medium (≥ 90), otherwise Low |
| `<measure>_outlier` | See [Outlier detection](#outlier-detection) |

## KPI report

Written by `make_report()` to `KPI Report/kpi_report.txt`:

| KPI | Value |
|---|---|
| Total estimated population | 19,074,380 |
| Total POIs | 59,784 |
| Total road length | 10,091.40 km |
| POIs per 1,000 population | 3.13 |
| Average spatial integration score | 92.02 |
| Average GIS coverage | 97.82% |
| Number of sectors / districts | 1,225 / 35 |
| Top governorate by population | Cairo |
| Top district by POIs | Central District |
| Highest / lowest governorate by integration score | Cairo / Luxor |
| Top density tier by population | High |

---

## Insights & charts

### Governorate scorecard

| Governorate | Sectors | Districts | Population | POIs | Road km | Avg integration score | Avg GIS coverage % |
|---|---:|---:|---:|---:|---:|---:|---:|
| Cairo | 350 | 10 | 10,554,294 | 21,225 | 2,728.41 | **94.44** | **99.00** |
| Alexandria | 350 | 10 | 5,697,412 | 18,881 | 3,301.42 | 92.02 | 97.87 |
| Luxor | 245 | 7 | 1,473,714 | 7,139 | 1,685.59 | **88.98** | **96.18** |
| Suez | 175 | 5 | 788,000 | 7,556 | 1,747.41 | 91.85 | 97.75 |
| Tanta | 105 | 3 | 560,960 | 4,983 | 628.57 | 91.40 | 97.71 |

### Chart 1 — Spatial integration score and GIS coverage by governorate

Cairo leads on both measures (94.44 and 99.00%), and Luxor is lowest on both (88.98 and 96.18%). Alexandria, Suez and Tanta sit close together between them.

![Integration score and GIS coverage by governorate](images/01_integration_gis_by_governorate.png)

### Chart 2 — Total POIs and road length by governorate

Cairo has the most POIs (21,225) but Alexandria has the most roads (3,301 km vs 2,728 km). Cairo accounts for 35.5% of all POIs and 27% of road length.

![POIs and road length by governorate](images/02_pois_road_length_by_governorate.png)

### Chart 3 — Estimated population vs POIs by governorate

Population is much more concentrated than services: Cairo holds 55.3% of the population but 35.5% of the POIs, while Suez has 4.1% of the population and 12.6% of the POIs.

![Population vs POIs by governorate](images/03_population_vs_pois_by_governorate.png)

### Chart 4 — Population by density tier

| Density tier | Sectors | Population | Share | Avg POIs per road km |
|---|---:|---:|---:|---:|
| High (≥ 10,000 per km²) | 350 | 10,554,294 | 55.3% | 8.94 |
| Medium (≥ 3,000) | 455 | 6,258,372 | 32.8% | 6.82 |
| Low | 420 | 2,261,714 | 11.9% | 5.00 |

The tier counts and population totals match the governorates exactly: High is Cairo, Medium is Alexandria plus Tanta, and Low is Luxor plus Suez. The tier therefore carries the same information as the governorate.

![Population by density tier](images/04_population_by_density_tier.png)

### Chart 5 — Top 10 districts by POIs

Central District leads with about 3,500 POIs, followed by East Nasr City, East District and New Cairo First (about 3,000–3,150 each). The list includes several Cairo districts (Nasr City, New Cairo, Heliopolis, Downtown & Tahrir) and one Luxor entry, Luxor City (East Bank); the notebook does not show which governorate the generically named Central District and East District belong to.

![Top 10 districts by POIs](images/05_top10_districts_pois.png)

### Chart 6 — Road length vs POIs per road km

Sectors with longer road networks have fewer POIs per kilometre of road (r = −0.52): the longer the network, the thinner the service coverage.

![Road length vs POIs per road km](images/06_road_length_vs_pois_per_km.png)

### Chart 7 — Correlation heatmap

- **Spatial integration score** is almost the same measure as GIS coverage (r = 0.95), and also correlates with POIs per road km (0.79), POI count (0.75), POI density (0.64) and population density (0.54).
- **Population and POIs** are only weakly related (r = 0.17).
- **Road length** tracks population (0.57) and sector area (0.50) but is negatively related to POI density (−0.44).
- **Sector area** has no relationship with population (−0.02) and a negative one with the integration score (−0.37): bigger sectors are less well integrated.

![Correlation heatmap](images/07_correlation_heatmap.png)

### Chart 8 — Top 10 districts by population

New Cairo First is the largest district by far (about 3.4 million), followed by Amreya First (about 1.9 million), East Nasr City (about 1.65 million), Amreya Second and Helwan (about 1.4–1.55 million). Borg El-Arab City and the two Amreya districts represent Alexandria; the rest are in Cairo.

![Top 10 districts by population](images/08_top10_districts_population.png)

### Chart 9 — Integration score distribution by governorate

Cairo has the highest median score (about 94.7) and its range stays above 90. Luxor has the lowest median (about 88.4) and the lowest scores (down to about 85). Alexandria and Suez have the widest spread among the other three, while Tanta is tightest.

![Integration score distribution](images/09_integration_score_boxplot.png)

### Chart 10 — POIs per 1,000 population by governorate

| Governorate | POIs per 1,000 people |
|---|---:|
| Suez | 9.59 |
| Tanta | 8.88 |
| Luxor | 4.84 |
| Alexandria | 3.31 |
| Cairo | 2.01 |

The overall ratio is 3.13. The biggest governorates have the fewest POIs per person; the smallest have the most.

![POIs per 1,000 population](images/10_pois_per_1k_population.png)

### Chart 11 — GIS coverage by density tier

GIS coverage falls as density falls: about 99.0% in the High tier, 97.8% in Medium and 96.8% in Low (the last two derived from the governorate table above, since the tiers match governorates).

![GIS coverage by density tier](images/11_gis_coverage_by_density_tier.png)

### Chart 12 — Sector area vs population by governorate

Overall, a sector's area says nothing about its population (r = −0.02), so large sectors are not necessarily the most populated ones.

![Sector area vs population](images/12_area_vs_population.png)

### Integration tiers

| Integration tier | Sectors | Avg GIS coverage % | POIs | Share of POIs |
|---|---:|---:|---:|---:|
| High (≥ 93) | 527 | 99.18 | 36,043 | 60.3% |
| Medium (≥ 90) | 362 | 97.83 | 16,603 | 27.8% |
| Low | 336 | 95.69 | 7,138 | 11.9% |

---

## Conclusions

From the notebook:

1. Spatial integration scores and GIS coverage vary noticeably across governorates, with some areas showing stronger spatial readiness while others need targeted improvement.
2. Population and POIs are concentrated in specific governorates and districts, while road density and POIs per road km highlight differences in service distribution across sectors.
3. Area and road-network outliers reflect genuine geographic variation across sectors and should be reviewed carefully rather than removed blindly before SQL and Power BI modelling.

## Outputs

| File | Description |
|---|---|
| `geographic_data_profile.html` | Automated profiling report of the raw data |
| `KPI Report/kpi_report.txt` | Text KPI summary |
| `Cleaned Data/Unified_Integrated_Data_cleaned.xlsx` | Cleaned dataset with tiers and outlier flags |

---

## Known issues & notes

- **`pois_per_road_km` gets no outlier flag column.** The outlier loop runs *before* that column is created, so the `if col in df.columns` check skips it. The EDA table later computes its outliers separately (9). Moving the feature step above the outlier step would add the flag.
- **Outliers are computed across all governorates together,** so the 149 sector-area outliers probably reflect large sectors in particular governorates rather than errors. Computing fences per governorate would show local extremes.
- **Tiers duplicate the governorate.** Density tiers coincide exactly with governorates, so tier-based charts (4 and 11) repeat what the governorate charts show. Sector-level or district-level thresholds would be more informative.
- **Population looks allocated top-down.** For Alexandria, the sector populations sum exactly to the CAPMAS governorate total (5,697,412), which suggests sector figures were distributed from governorate totals rather than counted. Treat sector-level population as an estimate.
- **Governorate naming:** this dataset uses `Tanta` for the Gharbia governorate, while other City Vision datasets may use `Gharbia` or `Gharbia (Tanta)`. Standardise the name before joining datasets in SQL or Power BI.
- **Leftover code:** `flag_capped_renewable_share` comes from the energy notebook and does nothing here; `fix_dates` finds no date columns.
- **Profiling install error:** the saved output of the `pip install` cell shows a failed `numba` build. The profiling report still rendered, but the pinned install may fail on some environments.
- **Chart 1 joins governorates with lines,** although governorates are categories.
- **Hard-coded thresholds:** density tiers (10,000 and 3,000 per km²) and integration tiers (93 and 90) are fixed in the code.
- **Language:** one printed message is in Arabic.
