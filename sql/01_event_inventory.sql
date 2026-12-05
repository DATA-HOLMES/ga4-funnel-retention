-- 01_event_inventory.sql
-- Purpose: inventory of event types and volumes, full date range (2020-11-01 to 2021-01-31)
-- Cost: ~53 MB (single STRING column)

WITH events AS (
  -- Step 1: only the column needed, explicit date range
  SELECT
    event_name
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
)

-- Step 2: count per event; the window adds up all grouped counts into the grand total
SELECT
  event_name,
  COUNT(*) AS event_count,
  ROUND(SAFE_DIVIDE(COUNT(*), SUM(COUNT(*)) OVER ()) * 100, 2) AS pct_of_events
FROM events
GROUP BY event_name
ORDER BY event_count DESC;

-- ============================================================
-- Validation: total rows from table metadata (no event scan)
-- Expected: n_tables = 92, total_rows = 4,295,584
--           = SUM(event_count) from the query above
-- ============================================================
SELECT
  COUNT(*)       AS n_tables,
  SUM(row_count) AS total_rows
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.__TABLES__`
WHERE table_id LIKE 'events_%';