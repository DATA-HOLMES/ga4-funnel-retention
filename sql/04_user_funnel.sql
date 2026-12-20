-- 04_user_funnel.sql
-- Purpose: user-level ORDERED funnel. Builds ga4.user_funnel (one row per user, step flags),
-- then reports overall, by-device, and device x channel step counts + validation.

CREATE OR REPLACE TABLE `ga4-funnel-analysis-516107.ga4.user_funnel` AS

WITH
-- 1. Per-user attributes: device + channel from EARLIEST event, multi-device flag, has_* flags
user_attrs AS (
  SELECT
    user_pseudo_id,
    COUNT(DISTINCT device_category) > 1 AS multi_device,
    ARRAY_AGG(device_category IGNORE NULLS
              ORDER BY event_timestamp LIMIT 1)[SAFE_OFFSET(0)]   AS device_category,
    ARRAY_AGG(first_user_medium IGNORE NULLS
              ORDER BY event_timestamp LIMIT 1)[SAFE_OFFSET(0)]   AS raw_medium,
    COUNTIF(event_name = 'view_item')      > 0 AS has_view,
    COUNTIF(event_name = 'add_to_cart')    > 0 AS has_cart,
    COUNTIF(event_name = 'begin_checkout') > 0 AS has_checkout,
    COUNTIF(event_name = 'purchase')       > 0 AS has_purchase
  FROM `ga4-funnel-analysis-516107.ga4.events_slim`
  GROUP BY user_pseudo_id
),

-- 2. Analysis population: ALL users (multi_device flagged, not excluded), channel grouped
users AS (
  SELECT
    user_pseudo_id,
    device_category,
    multi_device,
    has_view, has_cart, has_checkout, has_purchase,
    CASE raw_medium
      WHEN 'organic'  THEN 'organic'
      WHEN '(none)'   THEN 'direct'
      WHEN 'referral' THEN 'referral'
      WHEN 'cpc'      THEN 'paid_search'
      ELSE 'unknown'
    END AS channel
  FROM user_attrs
),

-- 3. Step 1: first view_item per user
s1_view AS (
  SELECT user_pseudo_id, MIN(event_timestamp) AS t
  FROM `ga4-funnel-analysis-516107.ga4.events_slim`
  WHERE event_name = 'view_item'
  GROUP BY user_pseudo_id
),

-- 4. Step 2: first add_to_cart at or after the user's first view_item
s2_cart AS (
  SELECT e.user_pseudo_id, MIN(e.event_timestamp) AS t
  FROM `ga4-funnel-analysis-516107.ga4.events_slim` AS e
  JOIN s1_view AS p ON e.user_pseudo_id = p.user_pseudo_id
  WHERE e.event_name = 'add_to_cart' AND e.event_timestamp >= p.t
  GROUP BY e.user_pseudo_id
),


-- 5. Step 2 (main funnel): first begin_checkout at or after the user's first view_item
--    (cart removed from the chain: 1,478 purchasers have no add_to_cart event)
s3_checkout AS (
  SELECT e.user_pseudo_id, MIN(e.event_timestamp) AS t
  FROM `ga4-funnel-analysis-516107.ga4.events_slim` AS e
  JOIN s1_view AS p ON e.user_pseudo_id = p.user_pseudo_id
  WHERE e.event_name = 'begin_checkout' AND e.event_timestamp >= p.t
  GROUP BY e.user_pseudo_id
),

-- 6. Sub-step: first add_shipping_info at or after checkout (descriptive only)
s3a_shipping AS (
  SELECT e.user_pseudo_id, MIN(e.event_timestamp) AS t
  FROM `ga4-funnel-analysis-516107.ga4.events_slim` AS e
  JOIN s3_checkout AS p ON e.user_pseudo_id = p.user_pseudo_id
  WHERE e.event_name = 'add_shipping_info' AND e.event_timestamp >= p.t
  GROUP BY e.user_pseudo_id
),

-- 7. Sub-step: first add_payment_info at or after shipping (descriptive only)
s3b_payment AS (
  SELECT e.user_pseudo_id, MIN(e.event_timestamp) AS t
  FROM `ga4-funnel-analysis-516107.ga4.events_slim` AS e
  JOIN s3a_shipping AS p ON e.user_pseudo_id = p.user_pseudo_id
  WHERE e.event_name = 'add_payment_info' AND e.event_timestamp >= p.t
  GROUP BY e.user_pseudo_id
),

-- 8. Step 4: first purchase at or after checkout
s4_purchase AS (
  SELECT e.user_pseudo_id, MIN(e.event_timestamp) AS t
  FROM `ga4-funnel-analysis-516107.ga4.events_slim` AS e
  JOIN s3_checkout AS p ON e.user_pseudo_id = p.user_pseudo_id
  WHERE e.event_name = 'purchase' AND e.event_timestamp >= p.t
  GROUP BY e.user_pseudo_id
)

-- 9. One row per user with TRUE/FALSE step flags
SELECT
  u.user_pseudo_id,
  u.device_category,
  u.channel,
  u.multi_device,
  u.has_view, u.has_cart, u.has_checkout, u.has_purchase,
  v.user_pseudo_id  IS NOT NULL AS reached_view,
  c.user_pseudo_id  IS NOT NULL AS reached_cart,
  ck.user_pseudo_id IS NOT NULL AS reached_checkout,
  sh.user_pseudo_id IS NOT NULL AS reached_shipping,
  pm.user_pseudo_id IS NOT NULL AS reached_payment,
  pu.user_pseudo_id IS NOT NULL AS reached_purchase
FROM users AS u
LEFT JOIN s1_view      AS v  ON u.user_pseudo_id = v.user_pseudo_id
LEFT JOIN s2_cart      AS c  ON u.user_pseudo_id = c.user_pseudo_id
LEFT JOIN s3_checkout  AS ck ON u.user_pseudo_id = ck.user_pseudo_id
LEFT JOIN s3a_shipping AS sh ON u.user_pseudo_id = sh.user_pseudo_id
LEFT JOIN s3b_payment  AS pm ON u.user_pseudo_id = pm.user_pseudo_id
LEFT JOIN s4_purchase  AS pu ON u.user_pseudo_id = pu.user_pseudo_id;



-- ============================================================
-- Result A: overall funnel (users) + step rates
-- ============================================================
SELECT
  COUNT(*)                     AS users_in_population,
  COUNTIF(reached_view)        AS n_view,
  COUNTIF(reached_cart)        AS n_cart,
  COUNTIF(reached_checkout)    AS n_checkout,
  COUNTIF(reached_shipping)    AS n_shipping,
  COUNTIF(reached_payment)     AS n_payment,
  COUNTIF(reached_purchase)    AS n_purchase,
  ROUND(SAFE_DIVIDE(COUNTIF(reached_cart),     COUNTIF(reached_view))     * 100, 2) AS view_to_cart_pct,
  ROUND(SAFE_DIVIDE(COUNTIF(reached_checkout), COUNTIF(reached_view)) * 100, 2) AS view_to_checkout_pct,
  ROUND(SAFE_DIVIDE(COUNTIF(reached_purchase), COUNTIF(reached_checkout)) * 100, 2) AS checkout_to_purchase_pct,
  ROUND(SAFE_DIVIDE(COUNTIF(reached_purchase), COUNTIF(reached_view))     * 100, 2) AS overall_pct
FROM `ga4-funnel-analysis-516107.ga4.user_funnel`;


-- ============================================================
-- Result B: funnel by device (H1)
-- ============================================================
SELECT
  device_category,
  COUNTIF(reached_view)        AS n_view,
  COUNTIF(reached_cart)        AS n_cart,
  COUNTIF(reached_checkout)    AS n_checkout,
  COUNTIF(reached_purchase)    AS n_purchase,
  ROUND(SAFE_DIVIDE(COUNTIF(reached_cart),     COUNTIF(reached_view))     * 100, 2) AS view_to_cart_pct,
  ROUND(SAFE_DIVIDE(COUNTIF(reached_checkout), COUNTIF(reached_view)) * 100, 2) AS view_to_checkout_pct,
  ROUND(SAFE_DIVIDE(COUNTIF(reached_purchase), COUNTIF(reached_checkout)) * 100, 2) AS checkout_to_purchase_pct,
  ROUND(SAFE_DIVIDE(COUNTIF(reached_purchase), COUNTIF(reached_view))     * 100, 2) AS overall_pct
FROM `ga4-funnel-analysis-516107.ga4.user_funnel`
GROUP BY device_category
ORDER BY n_view DESC;


-- ============================================================
-- Result C: device x channel counts (export to CSV for Python + Power BI)
-- ============================================================
-- Result C: export grain = device x channel x multi_device flag
SELECT
  device_category,
  channel,
  multi_device,
  COUNT(*)                     AS users,
  COUNTIF(reached_view)        AS n_view,
  COUNTIF(reached_cart)        AS n_cart_descriptive,
  COUNTIF(reached_checkout)    AS n_checkout,          -- ordered: after view
  COUNTIF(reached_shipping)    AS n_shipping_descriptive,
  COUNTIF(reached_payment)     AS n_payment_descriptive,
  COUNTIF(reached_purchase)    AS n_purchase,          -- ordered: after checkout
  COUNTIF(has_checkout)        AS n_checkout_any,      -- for H1/H2 tests
  COUNTIF(has_purchase)        AS n_purchase_any
FROM `ga4-funnel-analysis-516107.ga4.user_funnel`
GROUP BY device_category, channel, multi_device
ORDER BY device_category, channel, multi_device;


-- ============================================================
-- Result D: where do purchasers fall out of the ORDERED funnel?
SELECT
  COUNTIF(has_purchase)                                           AS purchasers,
  COUNTIF(has_purchase AND NOT has_view)                          AS purch_no_view_item,
  COUNTIF(has_purchase AND has_view AND NOT has_cart)             AS purch_view_no_cart,
  COUNTIF(has_purchase AND has_view AND has_cart AND has_checkout) AS purch_all_steps_any_order,
  COUNTIF(reached_purchase)                                       AS purch_ordered,
  COUNTIF(has_purchase AND multi_device)                          AS purch_multi_device
FROM `ga4-funnel-analysis-516107.ga4.user_funnel`;

-- Result E: H1 robust version, checkout -> purchase WITHOUT upstream ordering
-- (valid because every purchaser has a begin_checkout event: profile check 6 = 0)
SELECT
  device_category,
  COUNTIF(has_checkout)                                             AS n_checkout_any,
  COUNTIF(has_purchase)                                             AS n_purchase_any,
  ROUND(SAFE_DIVIDE(COUNTIF(has_purchase), COUNTIF(has_checkout)) * 100, 2) AS checkout_to_purchase_pct
FROM `ga4-funnel-analysis-516107.ga4.user_funnel`
GROUP BY device_category
ORDER BY n_checkout_any DESC;