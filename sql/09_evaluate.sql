-- 09: final results on days 7 to 10
SELECT k AS capacity,
       sum(is_truth) FILTER (WHERE alert_rank <= k) AS hits,
       round(100 * avg(is_truth) FILTER (WHERE alert_rank <= k), 2) AS precision_pct,
       round(100.0 * sum(is_truth) FILTER (WHERE alert_rank <= k)
             / sum(is_truth), 2) AS recall_pct,
       round(avg(is_truth) FILTER (WHERE alert_rank <= k)
             / avg(is_truth), 1) AS times_random
FROM mart.fact_alert
CROSS JOIN (VALUES (100), (500), (1000)) AS c(k)
WHERE period = 'test'
GROUP BY k ORDER BY k;