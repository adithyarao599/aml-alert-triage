-- Each check stops the script with a message if it fails
DO $$
BEGIN
  ASSERT (SELECT count(*) FROM staging.transactions) > 0,
    'staging.transactions is empty';

  ASSERT NOT EXISTS (SELECT 1 FROM staging.transactions
                     WHERE amount_usd IS NULL OR amount_usd < 0),
    'missing or negative USD amount';

  ASSERT NOT EXISTS (SELECT 1 FROM staging.transactions
                     WHERE txn_date NOT BETWEEN DATE '2022-09-01' AND DATE '2022-09-10'),
    'transaction outside 1-10 Sep';

  ASSERT NOT EXISTS (SELECT 1 FROM mart.account_day
                     GROUP BY account_key, txn_date HAVING count(*) > 1),
    'duplicate account and day';

  ASSERT NOT EXISTS (SELECT 1 FROM mart.rule_hit h
                     LEFT JOIN mart.dim_rule r USING (rule_code)
                     WHERE r.rule_code IS NULL),
    'rule hit with unknown rule';

  ASSERT NOT EXISTS (SELECT 1 FROM mart.fact_alert
                     GROUP BY period, account_key HAVING count(*) > 1),
    'account listed twice in a period';

  ASSERT NOT EXISTS (SELECT 1 FROM mart.fact_alert
                     GROUP BY period, alert_rank HAVING count(*) > 1),
    'two accounts share a rank';

  ASSERT NOT EXISTS (SELECT 1 FROM mart.fact_alert
                     WHERE risk_score NOT BETWEEN 0 AND 100),
    'risk score outside 0-100';

  ASSERT NOT EXISTS (SELECT 1 FROM mart.dim_account
                     GROUP BY account_key HAVING count(*) > 1),
    'duplicate account in dim_account';

  ASSERT NOT EXISTS (SELECT 1 FROM mart.bi_alert a
                     LEFT JOIN mart.dim_account d USING (account_key)
                     WHERE d.account_key IS NULL),
    'alert without a matching account';

  RAISE NOTICE 'All 10 data tests passed';
END $$;