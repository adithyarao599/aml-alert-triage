-- 1. Which dates are covered, and how busy is each day?
SELECT ts::date AS day, count(*) AS txns, sum(is_laundering) AS laundering
FROM raw.transactions GROUP BY 1 ORDER BY 1;

-- 2. Missing values, self-transfers, impossible amounts
SELECT count(*) - count(ts)        AS missing_time,
       count(*) - count(from_bank) AS missing_bank,
       count(*) FILTER (WHERE from_bank = to_bank
                          AND from_account = to_account) AS self_transfers,
       count(*) FILTER (WHERE amount_paid <= 0)          AS bad_amounts
FROM raw.transactions;

-- 3. Rows that are exact repeats
SELECT count(*) AS repeated_groups
FROM (SELECT 1 FROM raw.transactions t
      GROUP BY t.* HAVING count(*) > 1) d;

-- 4. Do transaction accounts match the accounts file?
WITH a AS (
    SELECT from_bank AS bank, from_account AS acct FROM raw.transactions
    UNION
    SELECT to_bank, to_account FROM raw.transactions
), r AS (
    SELECT DISTINCT bank_id, account_number FROM raw.accounts
), r2 AS (
    SELECT DISTINCT ltrim(bank_id, '0') AS bank_id, account_number
    FROM raw.accounts
)
SELECT count(*)          AS accounts_used,
       count(r.bank_id)  AS exact_match,
       count(r2.bank_id) AS match_ignoring_zeros
FROM a
LEFT JOIN r  ON r.bank_id = a.bank AND r.account_number = a.acct
LEFT JOIN r2 ON r2.bank_id = ltrim(a.bank, '0') AND r2.account_number = a.acct;