-- 04: one row per account per day, without self-transfers
CREATE SCHEMA IF NOT EXISTS mart;
DROP TABLE IF EXISTS mart.account_day;

CREATE TABLE mart.account_day AS
WITH o AS (   -- money going out
    SELECT from_key AS account_key, txn_date,
           count(*) AS out_txns,
           count(DISTINCT to_key) AS out_partners,
           sum(amount_usd) AS out_usd
    FROM staging.transactions
    WHERE from_key <> to_key
    GROUP BY 1, 2
), i AS (     -- money coming in
    SELECT to_key AS account_key, txn_date,
           count(*) AS in_txns,
           count(DISTINCT from_key) AS in_partners,
           sum(amount_usd) AS in_usd
    FROM staging.transactions
    WHERE from_key <> to_key
    GROUP BY 1, 2
)
SELECT account_key, txn_date,
       coalesce(out_txns, 0)     AS out_txns,
       coalesce(out_partners, 0) AS out_partners,
       coalesce(out_usd, 0)      AS out_usd,
       coalesce(in_txns, 0)      AS in_txns,
       coalesce(in_partners, 0)  AS in_partners,
       coalesce(in_usd, 0)       AS in_usd
FROM o FULL JOIN i USING (account_key, txn_date);

CREATE INDEX ON mart.account_day (account_key, txn_date);

-- what is "unusual"? look only at days 1 to 6
SELECT percentile_cont(ARRAY[0.5, 0.9, 0.99, 0.999])
         WITHIN GROUP (ORDER BY out_partners) AS out_partner_levels,
       percentile_cont(ARRAY[0.5, 0.9, 0.99, 0.999])
         WITHIN GROUP (ORDER BY in_partners)  AS in_partner_levels
FROM mart.account_day
WHERE txn_date <= '2022-09-06';