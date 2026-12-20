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
