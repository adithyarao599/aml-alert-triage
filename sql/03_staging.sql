-- 03: staging layer, clean data ready for analysis
CREATE SCHEMA IF NOT EXISTS staging;
DROP TABLE IF EXISTS staging.transactions, staging.accounts, staging.fx;

-- A. exchange rates to US dollars, estimated from the data itself
CREATE TABLE staging.fx AS
SELECT currency,
       percentile_cont(0.5) WITHIN GROUP (ORDER BY rate) AS usd_rate
FROM (
    SELECT payment_currency AS currency,
           amount_received / amount_paid AS rate
    FROM raw.transactions
    WHERE receiving_currency = 'US Dollar'
      AND payment_currency <> 'US Dollar'
    UNION ALL
    SELECT receiving_currency, amount_paid / amount_received
    FROM raw.transactions
    WHERE payment_currency = 'US Dollar'
      AND receiving_currency <> 'US Dollar'
) x
GROUP BY currency
UNION ALL
SELECT 'US Dollar', 1;

-- B. transactions: days 1 to 10, one key per account, amounts in USD
CREATE TABLE staging.transactions AS
SELECT row_number() OVER (ORDER BY t.ts) AS txn_id,
       t.ts,
       t.ts::date AS txn_date,
       ltrim(t.from_bank, '0') || '-' || t.from_account AS from_key,
       ltrim(t.to_bank, '0')   || '-' || t.to_account   AS to_key,
       (t.amount_paid * f.usd_rate)::numeric(28,2) AS amount_usd,
       t.payment_format,
       t.is_laundering
FROM raw.transactions t
LEFT JOIN staging.fx f ON f.currency = t.payment_currency
WHERE t.ts >= '2022-09-01' AND t.ts < '2022-09-11';

-- C. accounts: the same key, one row per account
CREATE TABLE staging.accounts AS
SELECT DISTINCT ON (account_key)
       ltrim(bank_id, '0') || '-' || account_number AS account_key,
       bank_name, entity_id, entity_name
FROM raw.accounts
ORDER BY account_key, entity_id;

-- D. indexes make later lookups faster
CREATE INDEX ON staging.transactions (from_key, ts);
CREATE INDEX ON staging.transactions (to_key, ts);
CREATE UNIQUE INDEX ON staging.accounts (account_key);

-- E. checks
SELECT * FROM staging.fx ORDER BY currency;
SELECT count(*) AS rows_kept,
       count(*) - count(amount_usd) AS missing_usd
FROM staging.transactions;