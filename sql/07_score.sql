-- 07: weight the rules by evidence, then rank accounts
DROP TABLE IF EXISTS mart.fact_alert;

-- which accounts were really involved in laundering, per period
CREATE TEMP TABLE truth AS
SELECT CASE WHEN t.txn_date <= '2022-09-06' THEN 'dev' ELSE 'test' END AS period,
       k.account_key, max(t.is_laundering) AS is_truth
FROM staging.transactions t
CROSS JOIN LATERAL (VALUES (from_key), (to_key)) AS k(account_key)
GROUP BY 1, 2;

-- weights follow each rule's precision on dev days only
WITH prec AS (
    SELECT h.rule_code, avg(t.is_truth) AS p
    FROM (SELECT DISTINCT rule_code, account_key FROM mart.rule_hit
          WHERE txn_date <= '2022-09-06') h
    JOIN truth t ON t.account_key = h.account_key AND t.period = 'dev'
    GROUP BY 1
)
UPDATE mart.dim_rule d
SET weight = round(100 * prec.p / (SELECT sum(p) FROM prec))
FROM prec WHERE d.rule_code = prec.rule_code;

CREATE TABLE mart.fact_alert AS
WITH acc AS (
    SELECT CASE WHEN txn_date <= '2022-09-06' THEN 'dev' ELSE 'test' END AS period,
           account_key, sum(out_usd + in_usd) AS volume_usd
    FROM mart.account_day GROUP BY 1, 2
), score AS (
    SELECT period, account_key, sum(weight) AS risk_score
    FROM (SELECT DISTINCT
              CASE WHEN txn_date <= '2022-09-06' THEN 'dev' ELSE 'test' END AS period,
              account_key, rule_code
          FROM mart.rule_hit) h
    JOIN mart.dim_rule USING (rule_code)
    GROUP BY 1, 2
)
SELECT a.period, a.account_key, a.volume_usd,
       coalesce(s.risk_score, 0) AS risk_score,
       coalesce(t.is_truth, 0)   AS is_truth,
       row_number() OVER (PARTITION BY a.period
           ORDER BY coalesce(s.risk_score, 0) DESC,
                    a.volume_usd DESC, a.account_key) AS alert_rank
FROM acc a
LEFT JOIN score s USING (period, account_key)
LEFT JOIN truth t USING (period, account_key);

SELECT * FROM mart.dim_rule ORDER BY weight DESC;

-- results on dev only; test stays unseen for now
SELECT k AS capacity,
       sum(is_truth) FILTER (WHERE alert_rank <= k) AS hits,
       round(100 * avg(is_truth) FILTER (WHERE alert_rank <= k), 2) AS precision_pct,
       round(100.0 * sum(is_truth) FILTER (WHERE alert_rank <= k)
             / sum(is_truth), 2) AS recall_pct,
       round(avg(is_truth) FILTER (WHERE alert_rank <= k)
             / avg(is_truth), 1) AS times_random
FROM mart.fact_alert
CROSS JOIN (VALUES (100), (500), (1000)) AS c(k)
WHERE period = 'dev'
GROUP BY k ORDER BY k;