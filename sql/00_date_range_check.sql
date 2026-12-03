-- =========================================================
-- 00_date_range_check.sql
-- Purpose : Confirm the date range and completeness of the
--           GA4 sample dataset before any analysis.
-- Result  : 2020-11-01 to 2021-01-31, 92 daily tables, no gaps.
-- =========================================================

-- Query A: date range from table metadata
-- Bytes: 10 MB (minimum billing for metadata queries)
SELECT
  MIN(table_name) AS first_table,
  MAX(table_name) AS last_table,
  COUNT(*)        AS n_tables
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.INFORMATION_SCHEMA.TABLES`
WHERE table_name LIKE 'events_%';

-- Query B: date range from the wildcard table suffix
-- Bytes: 0 MB (reads table names only, no data)
SELECT
  MIN(_TABLE_SUFFIX)            AS first_day,
  MAX(_TABLE_SUFFIX)            AS last_day,
  COUNT(DISTINCT _TABLE_SUFFIX) AS n_days
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`;

-- Query C: confirm dates inside the data match the table names
-- Bytes: ~40 MB (scans the event_date column across all rows)
SELECT
  MIN(_TABLE_SUFFIX) AS first_day,
  MAX(_TABLE_SUFFIX) AS last_day,
  MIN(event_date)    AS first_event_date,
  MAX(event_date)    AS last_event_date
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`;