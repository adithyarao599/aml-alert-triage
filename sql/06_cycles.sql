-- 06: money that returns to its sender within 4 hops
DELETE FROM mart.rule_hit WHERE rule_code = 'CYCLE';

-- one link per sender, receiver and day, to keep the search small
CREATE TEMP TABLE edges AS
SELECT CASE WHEN txn_date <= '2022-09-06' THEN 'dev' ELSE 'test' END AS period,
       from_key, to_key, txn_date, min(ts) AS ts
FROM staging.transactions
WHERE from_key <> to_key
GROUP BY 1, 2, 3, 4;

-- very busy accounts make the search explode, so leave them out
DELETE FROM edges WHERE (period, from_key) IN (
    SELECT period, from_key FROM edges
    GROUP BY 1, 2 HAVING count(*) > 20);

CREATE INDEX ON edges (period, from_key, ts);
ANALYZE edges;

DO $$
DECLARE d date;
BEGIN
  FOR d IN SELECT generate_series(date '2022-09-01',
                   date '2022-09-10', interval '1 day')::date
  LOOP
    WITH RECURSIVE path AS (
        SELECT period, from_key AS start_key, to_key AS last_key, ts,
               1 AS hops, ARRAY[from_key, to_key] AS seen
        FROM edges WHERE txn_date = d
      UNION ALL
        SELECT p.period, p.start_key, e.to_key, e.ts,
               p.hops + 1, p.seen || e.to_key
        FROM path p
        JOIN edges e ON e.period = p.period
                    AND e.from_key = p.last_key
                    AND e.ts > p.ts
                    AND e.ts <= p.ts + interval '2 days'
        WHERE p.hops < 4
          AND p.last_key <> p.start_key
          AND (e.to_key = p.start_key OR e.to_key <> ALL (p.seen))
    )
    INSERT INTO mart.rule_hit
    SELECT DISTINCT u.k, d, 'CYCLE'
    FROM path CROSS JOIN LATERAL unnest(seen) AS u(k)
    WHERE last_key = start_key;

    RAISE NOTICE 'finished %', d;
  END LOOP;
END $$;

SELECT count(DISTINCT account_key) AS accounts_in_cycles
FROM mart.rule_hit WHERE rule_code = 'CYCLE';