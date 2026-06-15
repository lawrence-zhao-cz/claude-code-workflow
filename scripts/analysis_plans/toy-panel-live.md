# Analysis Plan — toy-panel-live

**Status:** ACTIVE (approved 2026-06-15; Stata-primary + R-cross-check pairing confirmed)
**Date:** 2026-06-15
**Mode:** `--delegate` (delegation mode)
**Interview log:** `toy-panel-live_interview_log.md` (sole user-words: one delegation line)
**Data:** `tests/fixtures/toy-panel/panel.csv` / `panel.dta` (synthetic; known DGP, TRUE_ATT = 2.0)

> Delegation note: the user's entire stated intent is *"standard TWFE event study
> on this panel, you pick the details."* Every field not entailed by that line is
> marked `[chosen-under-delegation]`. The fidelity audit checks each such choice is
> *within* the delegated scope — it is not matched against detailed answers (there are none).

## 1. Data & cleaning filters

- Source: toy panel, 20 counties × years 2010–2019, balanced (N = 200). *(verified at Pre-Flight)*
- Treatment: counties 11–20, treated from 2015 — **common timing**. *(verified at Pre-Flight)*
- No observations dropped; no imputation; no weights. `[chosen-under-delegation]`
- Event time: `rel_time = year − 2015`, range −5 … +4; **reference period −1 (2014) omitted**. `[chosen-under-delegation]`

## 2. Specifications

| ID | Status | Outcome | Regressors | FE | Cluster | Sample | Weights | Estimator | Lang | Feeds | Notes |
|----|--------|---------|------------|----|---------|--------|---------|-----------|------|-------|-------|
| R1 | PLANNED | y | event-time indicators `i(rel_time, treated, ref=−1)` — treated × relative-year dummies, −1 omitted | county, year | county | full panel 2010–2019 | none | TWFE event study (`reghdfe` with event-time × treated) | Stata | Fig 1 + pre-trends test | every field `[chosen-under-delegation]`. **Common timing ⇒ plain TWFE event study is unconfounded** (no staggered-adoption / Goodman-Bacon issue). 20 clusters ⇒ plain CRVE accepted for the toy run. |

## 3. Figures & tables

- **Figure 1** `[chosen-under-delegation]`: event-study coefficient plot — dynamic effects `rel_time` −5 … +4 (ref −1) with 95% CIs.
- **Pre-trends test** `[chosen-under-delegation]`: joint F-test that the leads (`rel_time` −5 … −2) are jointly zero.

## 4. Cross-check

- R re-implementation (`fixest::feols` with `i(rel_time, treated, ref=−1)`, or `sunab`) of R1 from the plan row; tolerance per `replication-protocol.md`. `[chosen-under-delegation: Stata-primary / R-cross-check pairing]`

## 5. Ad-hoc appendix / archive

*(empty)*
