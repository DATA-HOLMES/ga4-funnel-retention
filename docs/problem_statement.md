# Problem Statement

## 1. Business question
The scope of the project is to identify where the biggest drop-off in Google's merchandise store purchsae funnel,does it differ by device and traffic channel and which customers come back to buy again?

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