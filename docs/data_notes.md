# Data Notes — anomalies and how each is handled

Source: bigquery-public-data.ga4_obfuscated_sample_ecommerce (2020-11-01 to 2021-01-31).
Google states the obfuscation limits internal consistency; all totals are approximate.

| # | Finding | Evidence (query) | Decision |
|---|---|---|---|
| 1 | `view_item_list` is broken: 71 events vs 31,007 `select_item` | 01_event_inventory | Excluded from all analysis |
| 2 | No `view_cart` or `remove_from_cart` events exist | 01_event_inventory | Funnel has no cart-review step |
| 3 | `first_visit` ÷ `session_start` ≈ 0.73 (~1.38 sessions per new user, event-level) | 01_event_inventory | Expect thin retention (Phase 4) |
| 4 | 4,133 users (1.5%) have more than one `device_category`, though `user_pseudo_id` should be device-scoped. They purchase at 16.0% vs 1.6% overall | 03_profile, 04_user_funnel | Kept; device from earliest event; `multi_device` flag for sensitivity check. Excluding them would drop 15% of buyers |
| 5 | `traffic_source.medium` (first-user) varies within a user: channel groups sum to 325,606 vs 268,023 users | 03_profile | Channel = medium on earliest event. ~20%+ of users fall in `unknown` (<Other>, (data deleted)) |
| 6 | 906 of 5,692 purchase events (16%) have NULL/'(not set)' `transaction_id`; 335 more repeat an existing id (5,692 − 906 − 4,451 distinct valid ids); 15 valid ids appear under more than one user | 03_profile, 05_retention_repeat | Orders = distinct valid `transaction_id` only |
| 7 | 1,478 of 4,419 purchasers (33.4%) have `view_item` but no `add_to_cart` event | 04_user_funnel (Result D) | `add_to_cart` removed from the ordered chain; descriptive only |
| 8 | More users purchase (4,388) than reach `add_payment_info` (4,291) | 04_user_funnel (Result A) | Shipping/payment sub-steps descriptive only |
| 9 | 706 of 4,419 purchasers (16%) have only NULL/'(not set)' ids | 05_retention_repeat | Excluded from the repeat-purchase base (3,713 buyers); sizing unit = buyers, not orders |