# Restaurant Operations & Weather Analytics (BigQuery SQL + Open-Meteo + Tableau Public)

![Restaurant Operations Dashboard Preview](dashboard-preview.png)

## Executive Summary
An end-to-end restaurant operations analysis combining the cleaned Balaji Fast Food Sales dataset (1,000 orders, 348 operating days, `2022-04-01` to `2023-03-30`) with daily **Open-Meteo** weather data (364 loaded days, 0 unmatched dates) in **Google BigQuery** (`portfolio_restaurants`, `US` multi-region), exported as a CSV for **Tableau Public** with zero Python and zero DAX.

Total gross revenue is **275,230**. **Clear/Dry** days drive **82.07%** of revenue (225,895; 801.05/day avg), while **Rain** days average **747.50/day** (**-6.68%**) and **259.66** average ticket (**-6.89%** vs. 278.88 on Clear/Dry days). **Night** is the top daypart (**62,075**, **22.55%** of total; **302.80** avg ticket), and **Cash** leads overall payment volume (**48.27%** of revenue, peaking at **57.0%** during Midnight).

## Data Sources & Open-Meteo Enrichment
- **POS Orders (`stg_orders`):** Cleaned Balaji Fast Food Sales CSV (1,000 rows, 10 columns, `2022-04-01` to `2023-03-30`).
- **Weather Data (`dim_weather_daily`):** Daily historical weather pulled from the **Open-Meteo Historical Weather API** (CC BY 4.0, no API key required) for `2022-04-01` to `2023-03-30` (364 days loaded, 0 unmatched dates) using Celsius (°C) and millimeters (mm) for daily max temperature, min temperature, and precipitation sum.
  - *Note:* Because the public Kaggle dataset does not include store coordinates, a reference city location was used in Open-Meteo and documented here rather than committing the raw API dump.
  - *Upload fix:* Open-Meteo's raw CSV headers (such as `temperature_2m_max (°C)`) and top metadata lines were trimmed/renamed to match BigQuery's schema rules (`weather_date`, `temp_max_c`, `temp_min_c`, `precipitation_mm`).

## Pre-Upload Data Cleaning (Excel)
Before uploading the restaurant sales CSV to BigQuery (`data-analytics-portfolio-lsmp.portfolio_restaurants.stg_orders`) to run the existing SQL queries, we cleaned the file in Excel so schema auto-detection, joins, and aggregations would work without rewriting the SQL:
- **Date standardization:** Normalized mixed `MM/DD/YYYY` and `MM-DD-YYYY` entries into consistent ISO `YYYY-MM-DD` dates covering `2022-04-01` to `2023-03-30` (1,000 rows, 348 unique dates).
- **Missing payment types:** Filled 107 blank `transaction_type` values with `Unknown` (alongside `Cash`: 476 and `Online`: 417) so no records were silently dropped.
- **Text & math hygiene:** Trimmed extra whitespace across text columns and verified zero `item_price * quantity != transaction_amount` discrepancies.

## Reconciliation & Audit (Query 2)
| Raw Order Rows | Excluded Invalid Orders | Weather Days Loaded | Unmatched Weather Days | Mart Gross Revenue |
| ---: | ---: | ---: | ---: | ---: |
| 1,000 | 0 | 364 | 0 | 275,230 |

## Weather Performance (Query 3)
| Weather Bucket | Operating Days | Total Orders | Total Revenue | Avg Daily Revenue | Avg Ticket | % of Total Revenue |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| Clear/Dry | 282 | 810 | 225,895 | 801.05 | 278.88 | 82.07% |
| Rain | 66 | 190 | 49,335 | 747.50 | 259.66 | 17.93% |

## Daypart & Payment Channel Mix (Query 4)
| Daypart | Payment Channel | Orders | Revenue | % Within Daypart |
| :--- | :--- | ---: | ---: | ---: |
| 1. Morning | cash | 92 | 23,700 | 44.1% |
| 1. Morning | online | 76 | 23,210 | 43.2% |
| 1. Morning | unknown | 22 | 6,820 | 12.7% |
| 2. Afternoon | cash | 91 | 25,295 | 44.9% |
| 2. Afternoon | online | 90 | 23,860 | 42.3% |
| 2. Afternoon | unknown | 24 | 7,190 | 12.8% |
| 3. Evening | cash | 103 | 25,570 | 48.8% |
| 3. Evening | online | 82 | 21,935 | 41.9% |
| 3. Evening | unknown | 16 | 4,850 | 9.3% |
| 4. Night | cash | 92 | 29,360 | 47.3% |
| 4. Night | online | 90 | 24,080 | 38.8% |
| 4. Night | unknown | 23 | 8,635 | 13.9% |
| 5. Midnight | cash | 98 | 28,915 | 57.0% |
| 5. Midnight | online | 79 | 17,510 | 34.5% |
| 5. Midnight | unknown | 22 | 4,300 | 8.5% |

## Recommendations
- Protect ticket size on **Rain** days with combo/add-on prompts to close the **6.89%** average-ticket gap against **Clear/Dry** days.
- Align staffing and prep peaks with **Night** (**62,075** revenue, **302.80** avg ticket) while keeping cash-handling readiness strong for **Evening** and **Midnight**.
