-- 05: rules that flag suspicious behaviour
DROP TABLE IF EXISTS mart.rule_hit, mart.dim_rule;

CREATE TABLE mart.dim_rule (
    rule_code text PRIMARY KEY, rule_name text, weight int);
INSERT INTO mart.dim_rule VALUES
  ('FAN_OUT', 'Pays many accounts in a day', 25),
  ('FAN_IN',  'Paid by many accounts in a day', 20),
  ('PASS',    'Money in and out the same day', 25),
  ('CYCLE',   'Money returns to its sender', 30);

CREATE TABLE mart.rule_hit AS
SELECT account_key, txn_date, 'FAN_OUT' AS rule_code
FROM mart.account_day WHERE out_partners >= 10
UNION ALL
SELECT account_key, txn_date, 'FAN_IN'
FROM mart.account_day WHERE in_partners >= 10
UNION ALL
SELECT account_key, txn_date, 'PASS'
FROM mart.account_day
WHERE in_usd > 10000
  AND out_usd BETWEEN 0.9 * in_usd AND 1.1 * in_usd;

-- how good is each rule? days 1 to 6 only
WITH period AS (
    SELECT k.account_key, max(t.is_laundering) AS is_truth
    FROM staging.transactions t
    CROSS JOIN LATERAL (VALUES (from_key), (to_key)) AS k(account_key)
    WHERE t.txn_date <= '2022-09-06'
    GROUP BY 1
), flagged AS (
    SELECT DISTINCT rule_code, account_key
    FROM mart.rule_hit WHERE txn_date <= '2022-09-06'
)
SELECT rule_code,
       count(*) AS accounts_flagged,
       sum(is_truth) AS truly_laundering,
       round(100.0 * sum(is_truth) / count(*), 2) AS precision_pct
FROM flagged JOIN period USING (account_key)
GROUP BY rule_code
UNION ALL
SELECT 'RANDOM PICK', count(*), sum(is_truth),
       round(100.0 * sum(is_truth) / count(*), 2)
FROM period;