-- 05_retention_repeat.sql
-- Purpose: weekly cohort retention (first_visit cohorts, session_start returns)
--          + repeat-purchase rate by device x channel. Reads only the slim tables.

-- ============================================================
-- Result A: cohort retention matrix (long format: one row per cohort x week)
-- Export -> dashboard/cohort_retention.csv
-- ============================================================
WITH
-- 1. Cohort = Sunday-start week of each user's first_visit (only users first seen in the window)
cohorts AS (
  SELECT
    user_pseudo_id,
    DATE_TRUNC(MIN(event_date), WEEK) AS cohort_week
  FROM `ga4-funnel-analysis-516107.ga4.events_slim`
  WHERE event_name = 'first_visit'
  GROUP BY user_pseudo_id
),

-- 2. Distinct active weeks per user (activity = session_start)
activity AS (
  SELECT DISTINCT
    user_pseudo_id,
    DATE_TRUNC(event_date, WEEK) AS activity_week
  FROM `ga4-funnel-analysis-516107.ga4.events_slim`
  WHERE event_name = 'session_start'
),

-- 3. Cohort size
cohort_size AS (
  SELECT cohort_week, COUNT(*) AS cohort_users
  FROM cohorts
  GROUP BY cohort_week
),

-- 4. Each user's active weeks, measured as weeks since their cohort week
cohort_activity AS (
  SELECT
    c.cohort_week,
    DATE_DIFF(a.activity_week, c.cohort_week, WEEK) AS week_number,
    c.user_pseudo_id
  FROM cohorts AS c
  JOIN activity AS a ON c.user_pseudo_id = a.user_pseudo_id
  WHERE a.activity_week >= c.cohort_week
)

-- 5. Retention per cell; drop the 1-day final week (2021-01-31) as cohort and as activity week
SELECT
  ca.cohort_week,
  cs.cohort_users,
  ca.week_number,
  COUNT(DISTINCT ca.user_pseudo_id) AS active_users,
  ROUND(SAFE_DIVIDE(COUNT(DISTINCT ca.user_pseudo_id), cs.cohort_users) * 100, 2) AS retention_pct
FROM cohort_activity AS ca
JOIN cohort_size AS cs ON ca.cohort_week = cs.cohort_week
WHERE ca.cohort_week < '2021-01-31'
  AND DATE_ADD(ca.cohort_week, INTERVAL ca.week_number WEEK) < '2021-01-31'
GROUP BY ca.cohort_week, cs.cohort_users, ca.week_number
ORDER BY ca.cohort_week, ca.week_number;


-- ============================================================
-- Result B: repeat purchase by device x channel (valid orders only)
-- Export -> dashboard/repeat_purchase_device_channel.csv
-- ============================================================
WITH
-- 1. Distinct VALID orders per user
orders AS (
  SELECT
    user_pseudo_id,
    COUNT(DISTINCT transaction_id) AS n_orders
  FROM `ga4-funnel-analysis-516107.ga4.events_slim`
  WHERE event_name = 'purchase'
    AND transaction_id IS NOT NULL
    AND transaction_id != '(not set)'
  GROUP BY user_pseudo_id
)

-- 2. Attach device + channel from user_funnel; count buyers and repeat buyers
SELECT
  u.device_category,
  u.channel,
  u.multi_device,
  COUNT(*)                   AS buyers,          -- users with >= 1 valid order
  COUNTIF(o.n_orders >= 2)   AS repeat_buyers,
  SUM(o.n_orders)            AS valid_orders
FROM orders AS o
JOIN `ga4-funnel-analysis-516107.ga4.user_funnel` AS u
  ON o.user_pseudo_id = u.user_pseudo_id
GROUP BY u.device_category, u.channel, u.multi_device
ORDER BY u.device_category, u.channel, u.multi_device;


-- ============================================================
-- Result C: validation / coverage
-- ============================================================
SELECT
  (SELECT COUNT(DISTINCT user_pseudo_id)
   FROM `ga4-funnel-analysis-516107.ga4.events_slim`)                         AS all_users,
  (SELECT COUNT(DISTINCT user_pseudo_id)
   FROM `ga4-funnel-analysis-516107.ga4.events_slim`
   WHERE event_name = 'first_visit')                                          AS users_with_first_visit,
  (SELECT COUNT(DISTINCT transaction_id)
   FROM `ga4-funnel-analysis-516107.ga4.events_slim`
   WHERE event_name = 'purchase'
     AND transaction_id IS NOT NULL AND transaction_id != '(not set)')        AS distinct_valid_orders;