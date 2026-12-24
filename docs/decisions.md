# Decisions

## Ranking method (chosen on days 1 to 6, before looking at days 7 to 10)
- Order by risk score, then by money volume (largest first).
- Main review capacity: 500 accounts (chosen after seeing dev results).
- Dev results: 61 hits in the top 500, 114 in the top 1000.
- Known weakness: only 3 hits in the top 100.
- Tried: small volume first (10 hits in top 100, but 48 in top 500),
  fewer flagged days first, and very busy accounts last.