# Problem Statement

## 1. Business question
Where is the biggest drop-off in the Google Merchandise Store purchase funnel, does it differ by device and traffic channel, and which customers come back to buy again?

## 2. Data
- **Source:** Obfuscated sample of the Google Merchandise Store's GA4 export,
  published by Google as a BigQuery public dataset
  (`bigquery-public-data.ga4_obfuscated_sample_ecommerce`)
- **Period:** 2020-11-01 to 2021-01-31 (92 days, one table per day, no gaps)
- **Unit:** One row = one event (e.g. view_item, purchase) by one user at one timestamp
- **Caveat:** Data is obfuscated by Google, so totals are approximate and internally
  inconsistent in places. Results describe patterns, not real Google revenue or volumes.

## 3. Hypotheses
**Core (must test):**
**H1 – Device at checkout:** Mobile users have a lower `begin_checkout → purchase`
conversion rate than desktop users.
*Rejected if:* chi-square p ≥ 0.05, or Cramér's V < 0.1, or desktop is lower.

**H2 – Traffic channel:** Overall purchase conversion differs across traffic channels.
*Rejected if:* chi-square p ≥ 0.05, or Cramér's V < 0.1.


**H3 – Biggest drop step:** The largest drop-off is at `view_item → add_to_cart`
(most users browse but never add to cart).
*Rejected if:* any later step (add_to_cart → begin_checkout, or begin_checkout → purchase)
shows a larger % drop.

**H4 – Repeat purchase:** Repeat-purchase rate (users with ≥2 orders ÷ users with ≥1 order)
differs between mobile and desktop purchasers.
*Rejected if:* chi-square p ≥ 0.05, or Cramér's V < 0.1.

**Exploratory (only if Phase 1 confirms the data exists):**

**H5 – Promotion:** Users who click a promotion (`select_promotion`) have a higher
purchase rate than users who don't.
*Rejected if:* not significant, or negligible effect.
*Caution:* association only. Users who click promotions may already be keener buyers.

**H6 – Region:** Purchase conversion differs across the top countries by user volume.
*Rejected if:* not significant, or negligible effect, or country data too obfuscated to use.

## 4. Out of scope
- **Causation:** findings are associations from observational data, not proof of cause
- **Real revenue:** obfuscated data cannot represent Google's actual sales
- **Time-on-step analysis:** GA4 has no time-on-page field, and users who leave have no
  end time (noted as future work)
- **Cross-device users:** one person on phone and laptop counts as two users


## 5. Outcomes and deviations (added after analysis; hypotheses above unchanged)
| Hypothesis | Outcome |
|---|---|
| H1 | Rejected. Mobile is not lower: desktop − mobile = −1.27 pts [95% CI −3.31, +0.76]; χ²(2) = 1.52, p = 0.468, V = 0.013 |
| H2 | Rejected by the pre-set rule (V < 0.1), but a small difference exists. Overall (view_item → purchase, 4 known channels): χ²(3) = 9.98, p = 0.019, V = 0.014. Only referral vs organic holds after Holm correction: 7.79% vs 6.81%, +0.97 pts [95% CI 0.35, 1.62], p = 0.012. **Added test:** at begin_checkout → purchase, no detectable difference: χ²(3) = 4.44, p = 0.218, V = 0.024 |
| H3 | Not testable as written: 1,478 of 4,419 purchasers have no add_to_cart event, so the view → cart drop is inflated by tracking gaps |
| H4 | Not supported: 12.06% vs 11.87%, χ²(1) = 0.03, p = 0.867, V = 0.003 |
| H5, H6 | Not pursued in this version |