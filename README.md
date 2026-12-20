# Restaurant Operations & Weather Analytics (BigQuery SQL + Open-Meteo + Tableau Public)

![Restaurant Operations Dashboard Preview](dashboard-preview.png)

## Executive Summary
An end-to-end restaurant operations case study combining point-of-sale (POS) order data with daily **Open-Meteo** weather history to evaluate how precipitation, temperature extremes, dayparts, and fulfillment channels shift revenue, average ticket size, and delivery share.

To stay aligned with a SQL-first, zero-Python, zero-DAX workflow across the portfolio:
- **Project 1 (Hotels):** BigQuery SQL + Looker Studio
- **Project 2 (E-Commerce):** BigQuery SQL + Power BI Desktop (Import mode + DAX)
- **Project 3 (Restaurants):** BigQuery SQL + Open-Meteo weather enrichment + **Tableau Public** (static CSV extract, no DAX)

> **Data Caveat:** Tableau Public hosts public workbooks using static extracts rather than live warehouse connections. Document the exact POS export window, weather coordinates, and refresh date before publishing, and keep all uploaded files free of PII or sensitive financials.

## Architecture & Pipeline
1. **Staging (`data-analytics-portfolio-lsmp.portfolio_restaurants`):**
   - `stg_orders` — POS order timestamps, order IDs, fulfillment channels (`dine_in`, `pickup`, `delivery`), and order totals.
   - `dim_weather_daily` — Daily Open-Meteo weather observations (`precipitation_mm`, `temp_max_c`, `temp_min_c`) keyed by date.
2. **SQL Modeling & Reconciliation:** Materializes `fct_restaurant_daily_ops` with hygiene filters, weather-bucket classification (`Rain`, `Extreme Temp`, `Clear/Dry`), `LAG()`, and a 7-day rolling revenue window (`ROWS BETWEEN 6 PRECEDING AND CURRENT ROW`).
3. **BI Extract & Publishing:** Export `fct_restaurant_daily_ops` as a CSV from BigQuery, build the 3-band dashboard in Tableau Public Desktop, publish publicly, and embed the workbook into the Google AI Studio portfolio.

## Key Results & Metrics
Populate these figures from your exported CSV and Tableau Public workbook once loaded:
- **Operating Window:** `<Start Date>` – `<End Date>` (`<N>` operating days)
- **Gross Revenue:** `$<Amount>`
- **Total Orders:** `<Count>`
- **Average Ticket:** `$<Amount>`
- **Delivery Revenue Share:** `<Pct>%`
- **Primary Weather Takeaway:** `<e.g., Rain days shift mix toward delivery; clear/dry days anchor on-premise volume>`

## SQL Queries (BigQuery)

### 1. Daily Ops Mart & Weather Join (`sql/01_mart_and_weather.sql`)
```sql
CREATE OR REPLACE TABLE `data-analytics-portfolio-lsmp.portfolio_restaurants.fct_restaurant_daily_ops` AS
WITH orders_clean AS (
  SELECT
    DATE(order_timestamp) AS order_date,
    EXTRACT(HOUR FROM order_timestamp) AS order_hour,
    COALESCE(NULLIF(TRIM(channel), ''), 'unknown') AS channel,
    order_id,
    CAST(order_total_usd AS NUMERIC) AS order_total_usd
  FROM `data-analytics-portfolio-lsmp.portfolio_restaurants.stg_orders`
  WHERE order_id IS NOT NULL
    AND order_timestamp IS NOT NULL
    AND order_total_usd > 0
),
daily_orders AS (
  SELECT
    order_date,
    COUNT(DISTINCT order_id) AS total_orders,
    SUM(order_total_usd) AS gross_revenue_usd,
    SAFE_DIVIDE(SUM(order_total_usd), COUNT(DISTINCT order_id)) AS avg_ticket_usd,
    SUM(CASE WHEN channel = 'delivery' THEN order_total_usd ELSE 0 END) AS delivery_revenue_usd,
    SUM(CASE WHEN channel IN ('dine_in', 'pickup') THEN order_total_usd ELSE 0 END) AS on_premise_revenue_usd
  FROM orders_clean
  GROUP BY order_date
),
weather_clean AS (
  SELECT
    DATE(weather_date) AS weather_date,
    precipitation_mm,
    temp_max_c,
    temp_min_c,
    CASE
      WHEN precipitation_mm >= 1.0 THEN 'Rain'
      WHEN temp_max_c >= 35 OR temp_min_c <= 0 THEN 'Extreme Temp'
      ELSE 'Clear/Dry'
    END AS weather_bucket
  FROM `data-analytics-portfolio-lsmp.portfolio_restaurants.dim_weather_daily`
)
SELECT
  d.order_date,
  COALESCE(w.weather_bucket, 'Unmatched') AS weather_bucket,
  w.precipitation_mm,
  w.temp_max_c,
  w.temp_min_c,
  d.total_orders,
  d.gross_revenue_usd,
  d.avg_ticket_usd,
  d.delivery_revenue_usd,
  d.on_premise_revenue_usd,
  SAFE_DIVIDE(d.delivery_revenue_usd, d.gross_revenue_usd) AS delivery_revenue_share,
  LAG(d.gross_revenue_usd) OVER (ORDER BY d.order_date) AS prev_day_revenue_usd,
  SUM(d.gross_revenue_usd) OVER (
    ORDER BY d.order_date
    ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
  ) AS rolling_7d_revenue_usd
FROM daily_orders d
LEFT JOIN weather_clean w
  ON d.order_date = w.weather_date;
