# Sizing decisions (Phase 6)

1. **Framing:** recover a share r of checkout abandoners (starters who never purchase).
   Maps to real checkout fixes and carries the rate's 95% CI into the result.
   Rejected: fixed point uplift (arbitrary), best-segment benchmark (Phase 5 found no
   significant gap), multi-device rate (different population), external benchmarks (disallowed).
2. **Scenarios:** r = 2.5% conservative / 5% middle / 10% optimistic.
   5% ≈ the largest observed segment spread (3.03 pts ≈ 5.6% of abandoners; not significant).
3. **Unit:** additional buyers. Not orders (16% of purchasers lack a valid order id; repeat
   orders not earned) and not revenue (obfuscated data).
4. **Base:** any-order checkout starters 9,715 / buyers 4,419 (45.49%, Wilson 95% CI 44.50–46.48%).
   Window: 92 days (1 Nov 2020 – 31 Jan 2021), not annualized.

## Assumptions
- Holiday-peak volume; a non-holiday quarter would have fewer starters.
- Recovered abandoners may have lower intent than natural buyers; r is a scenario, not a forecast.
- Device, channel and traffic mix stay constant.
- Device/channel are first-touch; data is obfuscated, so totals are approximate.
- Observational data: no causal claim about any specific fix.