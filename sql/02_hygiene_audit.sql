SELECT
  (SELECT COUNT(*) FROM `data-analytics-portfolio-lsmp.portfolio_restaurants.stg_orders`) AS raw_order_rows,
  (SELECT COUNTIF(order_id IS NULL OR order_timestamp IS NULL OR order_total_usd <= 0)
   FROM `data-analytics-portfolio-lsmp.portfolio_restaurants.stg_orders`) AS excluded_invalid_orders,
  (SELECT COUNT(*) FROM `data-analytics-portfolio-lsmp.portfolio_restaurants.dim_weather_daily`) AS weather_days_loaded,
  (SELECT COUNTIF(weather_bucket = 'Unmatched')
   FROM `data-analytics-portfolio-lsmp.portfolio_restaurants.fct_restaurant_daily_ops`) AS unmatched_weather_days,
  (SELECT SUM(gross_revenue_usd)
   FROM `data-analytics-portfolio-lsmp.portfolio_restaurants.fct_restaurant_daily_ops`) AS mart_gross_revenue_usd;
