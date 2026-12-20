WITH bucket_summary AS (
  SELECT
    weather_bucket,
    COUNT(*) AS operating_days,
    SUM(total_orders) AS total_orders,
    SUM(gross_revenue_usd) AS total_revenue_usd,
    SAFE_DIVIDE(SUM(gross_revenue_usd), COUNT(*)) AS avg_daily_revenue_usd,
    SAFE_DIVIDE(SUM(gross_revenue_usd), SUM(total_orders)) AS avg_ticket_usd
  FROM `data-analytics-portfolio-lsmp.portfolio_restaurants.fct_restaurant_daily_ops`
  GROUP BY weather_bucket
)
SELECT
  weather_bucket,
  operating_days,
  total_orders,
  ROUND(total_revenue_usd, 2) AS total_revenue_usd,
  ROUND(avg_daily_revenue_usd, 2) AS avg_daily_revenue_usd,
  ROUND(avg_ticket_usd, 2) AS avg_ticket_usd,
  ROUND(
    SAFE_DIVIDE(total_revenue_usd, SUM(total_revenue_usd) OVER ()) * 100,
    2
  ) AS pct_of_total_revenue
FROM bucket_summary
ORDER BY avg_daily_revenue_usd DESC;
