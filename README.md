# PesaPap Growth Analytics (Week 5)

**Name:** Daniel Kinara Osoro | **Cohort:** 1 Million Devs Cohort

## Project summary
PesaPap is a Kenyan digital-payments start-up. This project gives the Head of Growth (1) a KPI scorecard with a metric dictionary, (2) SQL answers to specific growth questions, (3) RFM segments and cohort retention, and (4) an analysis of the onboarding experiment, ending in a roll-out recommendation.

**Data validation finding:** 3,737 of 12,000 transactions (31.1%, KES 5.02M of KES 15.98M, 1,749 users) are dated before the user's signup date. They are kept in the raw tables but excluded from all activity KPIs through the SQL view `valid_txns`.

## Tables
| Table | Rows | Primary key | Foreign key | Other columns |
|---|---|---|---|---|
| `users` | 3,000 | `user_id` | none | `signup_date`, `county`, `acquisition_channel` |
| `transactions` | 12,000 | `txn_id` | `user_id` → `users.user_id` | `txn_date`, `product`, `amount` |
| `experiment` | 3,000 | `user_id` | `user_id` → `users.user_id` | `group` (A/B), `converted` (0/1) |

`valid_txns` is a view over `transactions` that keeps rows dated on or after the user's signup date.

## How to run
```
pip install -r requirements.txt
python generate_data.py          # creates users.csv, transactions.csv, experiment.csv (seed 77)
jupyter notebook pesapap_analysis.ipynb   # Restart kernel and Run All
```
The notebook builds `pesapap.db` from the CSVs and runs every query in `sql/queries.sql` with `pd.read_sql`. In Colab, upload `generate_data.py` and the `sql/` folder to the Files panel first. The CSVs and the database are not committed (see `.gitignore`).

## Repository contents
- `sql/queries.sql`: validation query and questions a–h, each with its business question as a comment (g and h use a CTE, CASE WHEN and LAG)
- `pesapap_analysis.ipynb`: validation, SQL results, KPI scorecard and metric dictionary, RFM, cohort retention, experiment analysis
- `reports/growth_memo.md`: one-page memo (Result, Impact, Recommendation, Caveats)

## Headline recommendation
**Roll out the simplified sign-up screen, in stages.** Group B converted 13.8% against 10.5% for group A: +3.3 percentage points (+32% relative), chi-square p = 0.0061, 95% CI +1.0 to +5.7 points. That is about 334 extra conversions per 10,000 sign-ups. Keep a holdout and track whether the extra conversions stay active, because the data has no cost information and "converted" is not fully defined.
