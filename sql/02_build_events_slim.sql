-- 02_build_events_slim.sql
-- Purpose: flatten the nested GA4 export ONCE into a slim analysis table.
-- Keeps only the events needed for funnel + retention, and only the needed columns.
-- Run once. All later queries read ga4.events_slim instead of the raw export.

CREATE OR REPLACE TABLE `ga4-funnel-analysis-516107.ga4.events_slim` AS
SELECT
  user_pseudo_id,
  event_timestamp,                                         -- microseconds since epoch
  PARSE_DATE('%Y%m%d', event_date)       AS event_date,
  event_name,
  -- scalar subquery: one value per row, row count unchanged
  (SELECT value.int_value
   FROM UNNEST(event_params)
   WHERE key = 'ga_session_id')          AS ga_session_id,
  device.category                        AS device_category,
  traffic_source.medium                  AS first_user_medium,  -- first-touch, NOT session source
  traffic_source.source                  AS first_user_source,
  ecommerce.transaction_id               AS transaction_id
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
  AND event_name IN (
    'first_visit', 'session_start',                          -- retention
    'view_item', 'add_to_cart', 'begin_checkout',            -- funnel
    'add_shipping_info', 'add_payment_info', 'purchase'      -- checkout sub-steps + outcome
  );