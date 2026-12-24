# AML Alert Triage

## Problem
Banks have too many transactions to check by hand.
This project answers: **which accounts should investigators check first?**

## Data
IBM Transactions for Anti Money Laundering (HI-Small), from Kaggle:
https://www.kaggle.com/datasets/ealtman2019/ibm-transactions-for-anti-money-laundering-aml

The data is synthetic (not real people). It is not uploaded here because of its size.

## Tools
- PostgreSQL: cleaning and analysis
- Power BI: dashboard
- Git and GitHub: version control

## Status
In progress

## Results (days 7 to 10, not used for tuning)
| Accounts reviewed | Truly laundering | Precision | Times better than random |
|---|---|---|---|
| 100 | 6 | 6.0% | 8.2 |
| 500 | 63 | 12.6% | 17.2 |
| 1000 | 100 | 10.0% | 13.6 |

Limits: synthetic data, only 10 days, low recall, and very busy
accounts are left out of cycle detection.