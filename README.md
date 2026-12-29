# AML Alert Triage

## Problem
Investigators can only review a limited number of accounts. This project ranks
accounts by risk so the most suspicious ones are reviewed first.

## Data
IBM synthetic money laundering data (HI-Small), from
[Kaggle](https://www.kaggle.com/datasets/ealtman2019/ibm-transactions-for-anti-money-laundering-aml).
About 5 million transactions. Days 1-6 were used to set the rules, days 7-10 to test them.

## Tools
PostgreSQL, Power BI, Git and GitHub

## How it works
| Rule | Flags an account when | Weight |
|---|---|---|
| Cycle | money returns to it within 4 steps, each within 2 days of the one before (very busy accounts skipped) | 36 |
| Fan-in | it receives from 10 or more accounts in a day | 35 |
| Fan-out | it sends to 10 or more accounts in a day | 15 |
| Pass-through | it receives over $10,000 and sends out 90-110% of it the same day | 14 |

An account's risk score is the total weight of the rules it triggers.
Accounts with the same score are ranked by transaction volume.

## Results (days 7-10)
| Accounts reviewed | Truly laundering | Precision | Times better than random |
|---|---|---|---|
| 100 | 6 | 6.0% | 8.2 |
| 500 | 63 | 12.6% | 17.2 |
| 1000 | 100 | 10.0% | 13.6 |

## Dashboard
![Overview](docs/images/overview.png)
![Alert queue](docs/images/alert_queue.png)
![Account detail](docs/images/account_detail.png)
![Rule performance](docs/images/rule_performance.png)

Row-level security: the Investigator role shows only assigned accounts,
and the Manager role shows all. Investigator names and emails are made up.

## Recommendations
1. Review accounts in rank order, up to the team's capacity.
2. Look closely at accounts with both Fan-in and Fan-out (15 of 15 were laundering
   in the test days). Confirm on new data before changing weights.
3. Add more rules, because the current ones miss most laundering accounts.

## Limitations
- The data is synthetic and covers only 10 days.
- The rules flagged 230 of 2,693 laundering accounts in the test days.
- The top 100 performs worse than the top 500, so the ranking can improve.

## How to run
1. Download `HI-Small_Trans.csv` and `HI-Small_accounts.csv` into `data/`.
2. Create a PostgreSQL database named `aml`.
3. From the project folder, run the scripts in `sql/` in number order using psql, for example `psql -U postgres -d aml -f sql/01_create_raw.sql`.
4. Open `powerbi/aml_triage.pbip` and refresh.

## AI assistance
I have used Claude to plan and review the project with help in coding as well.
