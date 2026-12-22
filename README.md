# GA4 Funnel & Retention Analysis: Google Merchandise Store
 
**Where does the purchase funnel leak, and which users come back?**
 
> **Checkout loses 55% of the users who start it, with no detectable difference by device or channel.**
> If a site-wide checkout fix recovered 5% of those abandoners, that would add about 260–270 buyers (+6%) over a 92-day holiday window.
>
> *A checkout problem, not a mobile problem.*
 
**Tools:** BigQuery SQL (nested GA4 events, `UNNEST`) · Python (pandas, SciPy, statsmodels) · Power BI (DAX)
 
![Funnel page: checkout loses 55% of starters](dashboard/screenshots/page1_funnel.png)
 
## Key findings
 
| Question | Answer |
|---|---|
| How many viewers buy? | 61,252 viewers → 9,629 start checkout (15.7%) → 4,388 buy (45.6% of starters). Overall: 7.2% |
| Is mobile checkout worse? | No. Mobile converts at 46.2%, desktop at 45.0%. The data rule out mobile being worse by more than 0.8 points (95% CI) |
| Does channel matter at checkout? | No detectable difference (p = 0.22). Gaps of up to about 6 points can't be ruled out |
| Does channel matter overall? | Slightly. Referral viewers buy more often than organic viewers: 7.8% vs 6.8% (+0.97 points, 95% CI 0.35 to 1.62) |
| Do users come back? | Rarely. 3.8% return in week 1 and 1.5% in week 2 |
| Do buyers buy again? | 11.9% placed a second order within the window. No detectable desktop/mobile difference (p = 0.87) |
 
I started out expecting a mobile checkout problem. The data did not support it, so the conclusion changed.
 
**Why focus on checkout when more users leave earlier?** The drop from product view to checkout is larger (84% of viewers), but many viewers are only browsing. Users who start checkout have shown intent to buy, and checkout is a step the site controls. The view-to-cart step can't be measured reliably either: a third of purchasers have no `add_to_cart` event.
 
## Recommendation
 
1. **Treat checkout as a site-wide problem.** Nothing here supports a separate fix for one device or channel.
2. **Audit checkout tracking first.** More users purchase (4,388) than reach the payment step (4,291), so the exact drop-off point inside checkout can't be located yet.
3. **Test any fix before claiming a win.** Detecting the 5% scenario needs about 5,261 checkout starters per arm, or roughly 100 days at holiday traffic.
 
| Scenario | Abandoners recovered | Extra buyers (92 days) | Increase | A/B test length |
|---|---|---|---|---|
| Conservative | 2.5% | 130–135 | +3% | ~398 days |
| **Middle** | **5%** | **260–270** | **+6%** | **~100 days** |
| Optimistic | 10% | 520–539 | +12% | ~25 days |
 
These are scenarios, not forecasts. The ranges cover sampling error in the checkout rate only, not uncertainty about how well a fix would work.
 
## Data
 
Google's public [GA4 sample for the Google Merchandise Store](https://developers.google.com/analytics/bigquery/web-ecommerce-demo-dataset): `bigquery-public-data.ga4_obfuscated_sample_ecommerce`, 1 Nov 2020 to 31 Jan 2021. The full export has 4,295,584 events; the analysis covers 268,023 users. The data is obfuscated, so all totals are approximate.
 
## Method
 
1. **Flatten once.** One query extracts the needed fields from the nested export into a slim table of 1.1 million rows. Later queries read that table, which keeps scan costs low.
2. **Build an ordered funnel per user:** `view_item` → `begin_checkout` → `purchase`, where each step must happen at or after the previous one.
3. **Measure retention** with weekly first-visit cohorts, and repeat purchase with distinct valid transaction IDs.
4. **Test differences** with chi-square, and report Cramér's V because large samples can make trivial gaps significant. Pairwise tests use Holm correction. Rates have Wilson 95% intervals.
5. **Size the opportunity** from the observed checkout loss, with a stated range of recovery scenarios.
 
| Metric | Definition |
|---|---|
| Checkout → purchase | Users with a purchase ÷ users with a checkout start. The funnel uses ordered steps (45.57%); tests and sizing use any order (4,419 ÷ 9,715 = 45.49%) |
| Overall conversion | Ordered purchasers ÷ users who viewed a product |
| Repeat-purchase rate | Buyers with 2 or more valid orders ÷ buyers with 1 or more (440 ÷ 3,713) |
| Week N retention | Cohort users with a session in week N ÷ cohort size |
| Device, channel | Taken from the user's earliest event |
 
Hypotheses were written before the analysis. They are kept unedited, with outcomes added, in [docs/problem_statement.md](docs/problem_statement.md).
 
## Dashboard
 
The full report is available as a [PDF](dashboard/ga4_funnel_dashboard.pdf) or a [Power BI file](dashboard/ga4_funnel_dashboard.pbix).
 
![Retention page: weekly cohorts and repeat purchase](dashboard/screenshots/page2_retention.png)
 
![Evidence page: tests, intervals, sizing and recommendation](dashboard/screenshots/page3_evidence.png)
 
## Limitations
 
- **Obfuscated data.** Google states that internal consistency is limited. These results describe this sample, not the store's real performance.
- **Holiday window.** The 92 days include peak shopping season, so nothing is annualised.
- **Observational.** Referral visitors may simply arrive more ready to buy. Differences are not proof of cause.
- **First-touch channel.** The channel shows how a user was first acquired, not what brought them to a given session. It is unknown for 18% of users.
- **Users are browsers, not people.** Someone on a phone and a laptop usually counts as two users. The 4,133 users with several devices are kept. Without them, checkout conversion is 42.8% instead of 45.5%, but the test conclusions don't change.
- **Later cohorts had less time to return,** so repeat purchase is understated.
- **Missing order IDs.** 16% of purchasers have no valid transaction ID and are excluded from the repeat-purchase rate.
 
Every data issue and how it was handled: [docs/data_notes.md](docs/data_notes.md). Sizing assumptions: [docs/sizing_assumptions.md](docs/sizing_assumptions.md).
 
## How to reproduce
 
**To re-run only the statistics,** use the CSVs already in `dashboard/`:
 
```bash
pip install pandas numpy scipy statsmodels jupyter
jupyter notebook notebooks/00_stats_and_sizing.ipynb
```
 
**To rebuild from the raw data** (works in the free BigQuery Sandbox):
 
1. Create a dataset named `ga4` in the US region of your own project.
2. In the SQL files, replace `ga4-funnel-analysis-516107` with your project ID.
3. Run `sql/02`, then `sql/04`, then `sql/05`. Files `00`, `01` and `03` are checks.
4. Export these results to `dashboard/`:
   - `sql/04` Result C → `funnel_device_channel.csv`
   - `sql/05` Result A → `cohort_retention.csv`
   - `sql/05` Result B → `repeat_purchase_device_channel.csv`
5. Run the notebook from top to bottom. It writes the other four CSVs.
 
**To refresh the Power BI file,** first point it at your copy of the CSVs, because it stores absolute paths: **Transform data → Data source settings → Change Source**.
 
## Repository
 
```
sql/         Date check, event profiling, slim table, funnel, retention
notebooks/   Statistical tests, confidence intervals, opportunity sizing
dashboard/   Power BI file, PDF, screenshots, aggregated CSVs
docs/        Hypotheses and outcomes, data notes, sizing assumptions
```
 
---
 
Built by Devang Choudhary · [LinkedIn](https://linkedin.com/in/datadev21) · [GitHub](https://github.com/DATA-HOLMES)
 