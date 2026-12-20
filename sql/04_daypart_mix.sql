WITH daypart_orders AS (
  SELECT
    CASE
      WHEN EXTRACT(HOUR FROM order_timestamp) BETWEEN 7 AND 11 THEN '1. Breakfast/Brunch'
      WHEN EXTRACT(HOUR FROM order_timestamp) BETWEEN 12 AND 16 THEN '2. Lunch'
      WHEN EXTRACT(HOUR FROM order_timestamp) BETWEEN 17 AND 22 THEN '3. Dinner'
      ELSE '4. Late Night'
    END AS daypart,
    COALESCE(NULLIF(TRIM(channel), ''), 'unknown') AS channel,
    COUNT(DISTINCT order_id) AS orders_count,
    SUM(order_total_usd) AS revenue_usd
  FROM `data-analytics-portfolio-lsmp.portfolio_restaurants.stg_orders`
  WHERE order_id IS NOT NULL
    AND order_timestamp IS NOT NULL
    AND order_total_usd > 0
  GROUP BY daypart, channel
)
SELECT
  daypart,
  channel,
  orders_count,
  ROUND(revenue_usd, 2) AS revenue_usd,
  ROUND(
    SAFE_DIVIDE(revenue_usd, SUM(revenue_usd) OVER (PARTITION BY daypart)) * 100,
    1
  ) AS pct_within_daypart
FROM daypart_orders
ORDER BY daypart, revenue_usd DESC;
