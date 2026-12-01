-- PesaPap growth analytics: all SQL queries (SQLite dialect).
-- Tables: users(user_id PK), transactions(txn_id PK, user_id FK), experiment(user_id PK/FK).
-- Each query starts with a marker line "-- [name]" followed by the business question.
-- Questions a-h are my interpretation of the brief; "valid_txns" excludes rows dated before signup.

-- [setup]
-- Business question: Which transactions can be trusted? Build a view that keeps only transactions on or after the user's signup date.
DROP VIEW IF EXISTS valid_txns;
CREATE VIEW valid_txns AS
SELECT t.txn_id, t.user_id, t.txn_date, t.product, t.amount
FROM transactions t
JOIN users u ON u.user_id = t.user_id
WHERE t.txn_date >= u.signup_date;

-- [validation]
-- Business question: How many transactions are dated before the user signed up, and how much value do they carry?
SELECT COUNT(*)                                                            AS total_txns,
       SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END)         AS txns_before_signup,
       ROUND(100.0 * SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_before_signup,
       SUM(CASE WHEN t.txn_date < u.signup_date THEN t.amount ELSE 0 END)  AS value_before_signup,
       SUM(t.amount)                                                       AS total_value,
       COUNT(DISTINCT CASE WHEN t.txn_date < u.signup_date THEN t.user_id END) AS users_affected,
       MAX(julianday(u.signup_date) - julianday(t.txn_date))               AS max_days_early
FROM transactions t
JOIN users u ON u.user_id = t.user_id;

-- [a]
-- Business question: How many users does PesaPap have in each county, and what share of all users is that?
SELECT county,
       COUNT(*) AS users,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM users), 1) AS pct_of_users
FROM users
GROUP BY county
ORDER BY users DESC;

-- [b]
-- Business question: Which products drive transaction volume and value (valid transactions only)?
SELECT product,
       COUNT(*)                                   AS txns,
       SUM(amount)                                AS total_value,
       ROUND(AVG(amount), 0)                      AS avg_txn_value,
       ROUND(100.0 * SUM(amount) / (SELECT SUM(amount) FROM valid_txns), 1) AS pct_of_value
FROM valid_txns
GROUP BY product
ORDER BY total_value DESC;

-- [c]
-- Business question: Which counties generate the most value, and how much per active user?
SELECT u.county,
       COUNT(DISTINCT v.user_id)                          AS active_users,
       COUNT(*)                                           AS txns,
       SUM(v.amount)                                      AS total_value,
       ROUND(1.0 * SUM(v.amount) / COUNT(DISTINCT v.user_id), 0) AS value_per_active_user
FROM valid_txns v
JOIN users u ON u.user_id = v.user_id
GROUP BY u.county
ORDER BY total_value DESC;

-- [d]
-- Business question: Does the simplified sign-up screen (group B) convert better than the old one (group A)?
SELECT e."group"                                   AS grp,
       COUNT(*)                                    AS users,
       SUM(e.converted)                            AS converted,
       ROUND(100.0 * SUM(e.converted) / COUNT(*), 2) AS conversion_pct
FROM experiment e
JOIN users u ON u.user_id = e.user_id
GROUP BY e."group"
ORDER BY grp;

-- [e]
-- Business question: Who are the ten highest-value "power users" (at least 5 valid transactions)?
SELECT v.user_id,
       u.county,
       u.acquisition_channel,
       COUNT(*)       AS txns,
       SUM(v.amount)  AS total_value
FROM valid_txns v
JOIN users u ON u.user_id = v.user_id
GROUP BY v.user_id, u.county, u.acquisition_channel
HAVING COUNT(*) >= 5
ORDER BY total_value DESC
LIMIT 10;

-- [f]
-- Business question: How do acquisition channels rank by the value their users generate (RANK window function)?
SELECT u.acquisition_channel,
       COUNT(DISTINCT v.user_id) AS active_users,
       SUM(v.amount)             AS total_value,
       RANK() OVER (ORDER BY SUM(v.amount) DESC) AS value_rank
FROM valid_txns v
JOIN users u ON u.user_id = v.user_id
GROUP BY u.acquisition_channel
ORDER BY value_rank;

-- [g]
-- Business question: How does monthly transaction value change month over month, and is each month growth or decline?
WITH monthly AS (
    SELECT strftime('%Y-%m', txn_date)  AS month,
           SUM(amount)                  AS total_value,
           COUNT(DISTINCT txn_date)     AS days_with_data
    FROM valid_txns
    GROUP BY month
)
SELECT month,
       total_value,
       days_with_data,
       LAG(total_value) OVER (ORDER BY month) AS prev_month_value,
       ROUND(100.0 * (total_value - LAG(total_value) OVER (ORDER BY month))
             / LAG(total_value) OVER (ORDER BY month), 1) AS mom_growth_pct,
       CASE WHEN LAG(total_value) OVER (ORDER BY month) IS NULL THEN 'First month'
            WHEN total_value > LAG(total_value) OVER (ORDER BY month) THEN 'Growth'
            ELSE 'Decline' END AS trend
FROM monthly
ORDER BY month;

-- [h]
-- Business question: How does the number of monthly active users change month over month, and is each month growth or decline?
WITH mau AS (
    SELECT strftime('%Y-%m', txn_date) AS month,
           COUNT(DISTINCT user_id)     AS active_users
    FROM valid_txns
    GROUP BY month
)
SELECT month,
       active_users,
       LAG(active_users) OVER (ORDER BY month) AS prev_month_users,
       active_users - LAG(active_users) OVER (ORDER BY month) AS change,
       CASE WHEN LAG(active_users) OVER (ORDER BY month) IS NULL THEN 'First month'
            WHEN active_users > LAG(active_users) OVER (ORDER BY month) THEN 'Growth'
            ELSE 'Decline' END AS trend
FROM mau
ORDER BY month;
