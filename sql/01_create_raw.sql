-- 01: raw layer, an exact copy of the source files
\encoding UTF8

CREATE SCHEMA IF NOT EXISTS raw;

-- drop first so the script can be rerun safely
DROP TABLE IF EXISTS raw.transactions;
DROP TABLE IF EXISTS raw.accounts;

CREATE TABLE raw.transactions (
    ts                  timestamp,      -- Timestamp
    from_bank           text,           -- From Bank (keeps leading zeros)
    from_account        text,           -- Account (1st)
    to_bank             text,           -- To Bank
    to_account          text,           -- Account (2nd)
    amount_received     numeric(28,6),  -- Amount Received
    receiving_currency  text,           -- Receiving Currency
    amount_paid         numeric(28,6),  -- Amount Paid
    payment_currency    text,           -- Payment Currency
    payment_format      text,           -- Payment Format
    is_laundering       smallint        -- Is Laundering (0 or 1)
);

CREATE TABLE raw.accounts (
    bank_name       text,  -- Bank Name
    bank_id         text,  -- Bank ID
    account_number  text,  -- Account Number
    entity_id       text,  -- Entity ID
    entity_name     text   -- Entity Name
);

-- load the files (\copy reads from your own computer)
\copy raw.transactions FROM 'data/HI-Small_Trans.csv' WITH (FORMAT csv, HEADER true)
\copy raw.accounts FROM 'data/HI-Small_accounts.csv' WITH (FORMAT csv, HEADER true)

-- check the row counts
SELECT count(*) AS transaction_rows FROM raw.transactions;
SELECT count(*) AS account_rows FROM raw.accounts;