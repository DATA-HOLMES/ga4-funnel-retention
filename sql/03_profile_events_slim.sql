-- 03_profile_events_slim.sql
-- Purpose: data-quality profile of the slim table (cheap: reads only our table)

-- 1. Coverage and nulls
SELECT
  COUNT(*)                          AS n_rows,
  COUNT(DISTINCT user_pseudo_id)    AS n_users,
  COUNTIF(ga_session_id IS NULL)    AS rows_missing_session_id,
  COUNTIF(device_category IS NULL)  AS rows_missing_device
FROM `ga4-funnel-analysis-516107.ga4.events_slim`;

-- 2. Device mix (users)
SELECT
  device_category,
  COUNT(DISTINCT user_pseudo_id) AS users
FROM `ga4-funnel-analysis-516107.ga4.events_slim`
GROUP BY device_category
ORDER BY users DESC;

-- 3. Channel mix: first-user medium (look for placeholders like <Other>, (data deleted), (none))
SELECT
  first_user_medium,
  COUNT(DISTINCT user_pseudo_id) AS users
FROM `ga4-funnel-analysis-516107.ga4.events_slim`
GROUP BY first_user_medium
ORDER BY users DESC;

-- 4. Users seen on more than one device category
SELECT COUNT(*) AS multi_device_users
FROM (
  SELECT user_pseudo_id
  FROM `ga4-funnel-analysis-516107.ga4.events_slim`
  GROUP BY user_pseudo_id
  HAVING COUNT(DISTINCT device_category) > 1
);

-- 5. Purchase reconciliation: events vs distinct orders
SELECT
  COUNT(*)                                                         AS purchase_events,
  COUNT(DISTINCT transaction_id)                                   AS distinct_txn_ids,
  COUNTIF(transaction_id IS NULL OR transaction_id = '(not set)')  AS purchases_without_valid_txn,
  COUNT(DISTINCT user_pseudo_id)                                   AS purchasing_users
FROM `ga4-funnel-analysis-516107.ga4.events_slim`
WHERE event_name = 'purchase';

-- 6. Tracking gap: purchasers with no begin_checkout event
SELECT COUNT(*) AS purchasers_without_checkout
FROM (
  SELECT
    user_pseudo_id,
    COUNTIF(event_name = 'purchase') > 0        AS has_purchase,
    COUNTIF(event_name = 'begin_checkout') > 0  AS has_checkout
  FROM `ga4-funnel-analysis-516107.ga4.events_slim`
  GROUP BY user_pseudo_id
)
WHERE has_purchase AND NOT has_checkout;