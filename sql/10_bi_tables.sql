-- 10: tidy tables for the dashboard
DROP TABLE IF EXISTS mart.dim_investigator, mart.dim_account,
    mart.bi_alert, mart.bi_rule_hit, mart.bi_account_day;

-- made-up investigators, to demonstrate row-level security
CREATE TABLE mart.dim_investigator (
    investigator_id int PRIMARY KEY, name text, email text);
INSERT INTO mart.dim_investigator VALUES
  (0,'Asha','asha@example.com'), (1,'Ravi','ravi@example.com'),
  (2,'Meera','meera@example.com'), (3,'John','john@example.com');

CREATE TABLE mart.bi_rule_hit AS
SELECT account_key, txn_date, rule_code,
       CASE WHEN txn_date <= '2022-09-06' THEN 'dev' ELSE 'test' END AS period
FROM mart.rule_hit;

CREATE TABLE mart.bi_alert AS
WITH r AS (
    SELECT period, account_key,
           string_agg(DISTINCT rule_code, ', ') AS rules_hit
    FROM mart.bi_rule_hit GROUP BY 1, 2
)
SELECT f.*, coalesce(r.rules_hit, 'None') AS rules_hit
FROM mart.fact_alert f
LEFT JOIN r USING (period, account_key);

CREATE TABLE mart.dim_account AS
SELECT k.account_key,
       coalesce(a.bank_name, 'Unknown') AS bank_name,
       a.entity_name,
       mod(abs(hashtext(k.account_key)::bigint), 4)::int AS investigator_id
FROM (SELECT DISTINCT account_key FROM mart.fact_alert) k
LEFT JOIN staging.accounts a USING (account_key);

-- daily detail only for flagged accounts, to keep Power BI small
CREATE TABLE mart.bi_account_day AS
SELECT * FROM mart.account_day
WHERE account_key IN (SELECT account_key FROM mart.fact_alert
                      WHERE risk_score > 0);

SELECT count(*) AS alert_rows FROM mart.bi_alert;