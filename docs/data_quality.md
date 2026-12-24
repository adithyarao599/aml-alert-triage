# Data quality notes

Source: HI-Small, 5,078,345 transactions and 518,581 account rows.

## Findings and decisions
- **Date range:** 1 to 18 September 2022. Days 11 to 18 hold only 1,108 rows, 655 of them laundering. **Decision:** use days 1 to 10. This drops 655 of 5,177 laundering transactions.
- **Bank IDs:** the two files format leading zeros differently. Exact match: 0 of 515,088 accounts. Ignoring zeros: all matched. **Decision:** strip leading zeros.
- **Self-transfers:** 591,212. **Decision:** exclude them when counting partners.
- **Repeated rows:** 9 groups. **Decision:** keep, as they may be genuine.
- **Missing time or bank, zero or negative amounts:** none.