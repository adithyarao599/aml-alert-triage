-- 08: compare ways of ordering the queue (dev days only)
WITH busy AS (
    SELECT account_key, sum(out_txns + in_txns) AS txns
    FROM mart.account_day WHERE txn_date <= '2022-09-06' GROUP BY 1
), days AS (
    SELECT account_key, count(DISTINCT txn_date) AS hit_days
    FROM mart.rule_hit WHERE txn_date <= '2022-09-06' GROUP BY 1
), ranked AS (
    SELECT v.method, f.is_truth,
           row_number() OVER (PARTITION BY v.method
               ORDER BY v.k1 DESC, v.k2 DESC, v.k3 DESC,
                        f.account_key) AS rnk
    FROM mart.fact_alert f
    JOIN busy b USING (account_key)
    LEFT JOIN days d USING (account_key)
    CROSS JOIN LATERAL (VALUES
      ('A current: big volume first',
         f.risk_score::numeric, 0::numeric, f.volume_usd),
      ('B small volume first',
         f.risk_score, 0, -f.volume_usd),
      ('C fewer flagged days first',
         f.risk_score, -coalesce(d.hit_days, 0), f.volume_usd),
      ('D very busy accounts last',
         (b.txns <= 200)::int, f.risk_score, f.volume_usd)
    ) AS v(method, k1, k2, k3)
    WHERE f.period = 'dev'
)
SELECT method,
       sum(is_truth) FILTER (WHERE rnk <= 100)  AS hits_100,
       sum(is_truth) FILTER (WHERE rnk <= 500)  AS hits_500,
       sum(is_truth) FILTER (WHERE rnk <= 1000) AS hits_1000
FROM ranked GROUP BY method ORDER BY method;