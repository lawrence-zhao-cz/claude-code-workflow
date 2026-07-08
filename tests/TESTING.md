# tests/ — The Workflow Test Bed

**Created:** Workstream B-II (2026-06-12), per the approved plan (`quality_reports/plans/swift-hugging-fog.md`).
**Purpose:** a reviewer that has never caught a planted bug is untested. This directory holds deterministic fixtures with **known ground truth** so every gate in the workflow can be exercised — and *fail-tested* — repeatably.

**Gate plumbing:** `.githooks/pre-commit` exempts `tests/fixtures/**` from the quality score (these files are deliberately defective). Everything else in the repo is scored as usual, now including `.py`/`.do`.

---

## 1. Fixture inventory

| Fixture | Contents | Exercises |
|---|---|---|
| `fixtures/toy-panel/` | `make_fixtures.py` (seeded generator), `panel.csv`, `panel.dta`, `expected_estimates.json`, `run_estimates.do` (Stata primary), `90_crosscheck.R` (R re-implementation + tolerance comparison; `--seed-wrong-filter` plants the DIVERGENT case) | `/data-analysis-{python,stata,r}`, `/cross-check`, `/audit-reproducibility` |
| `fixtures/toy-lecture/` | 5-frame self-contained Beamer deck + bib + Quarto mirror (equation, citation, box env, TikZ timeline) | `/compile-latex`, `/translate-to-quarto`, `/qa-quarto`, `/extract-tikz` |
| `fixtures/toy-paper/` | `.tex` manuscript + bib with planted numeric claims and one fabricated citation | `/audit-reproducibility`, `/verify-claims`, `/review-paper`, `claim-verifier` |
| `fixtures/toy-plan/` | analysis plan + VERBATIM interview log + seeded-divergence plan variant | `plan-auditor` (plan mode), `/analysis-plan` import |
| `fixtures/legacy-project/` | deliberately messy pre-workflow Stata project (versioned do-files, hardcoded paths, K:-drive data pointers, stray notes, old-style CLAUDE.md) | `/onboard-project` (dossier extraction, migration map, `--dry-run`) |
| `fixtures/seeded-defects/` | `bad.R`, `bad.py`, `bad.do`, `bad_slide.tex`, `broken.tex`, `bad_sim.R`, `bad_tikz.tex`, `bad_prose.md` — each with catalogued planted defects | `r-reviewer`, `python-reviewer`, `stata-reviewer`, `proofreader`, `slide-auditor`, `verifier`, `sim-reviewer`, `tikz-reviewer`, `humanize-auditor` |

### Ground truth (toy-panel)

DGP: `y_it = county FE + year FE + ATT·D_it + N(0,1)`, 20 counties × 2010–2019 (N=200, balanced), counties 11–20 treated from 2015 (common timing). **TRUE_ATT = 2.0.** Seed `20260612`.

Seeded reference estimates (`expected_estimates.json`, numpy TWFE + CR1 county-clustered SE):

| Spec | ATT̂ | SE | N | Clusters |
|---|---|---|---|---|
| Main (S1) | 1.7124 | 0.3681 | 200 | 20 |
| Excl. 2015 (S2) | 1.6236 | 0.3747 | 180 | 20 |

Stata/R re-estimates may differ in small-sample dof conventions — the tolerance contract (`replication-protocol.md`: estimates rel. 1e-2, SEs rel. 5e-2, N exact) is the standard, not digit equality. **Regenerate:** `uv run python tests/fixtures/toy-panel/make_fixtures.py` (fully deterministic; the numbers above and every planted claim keyed to them only change if the seed or DGP changes — if you change either, update this file AND `toy-paper.tex`/`toy-lecture` in the same commit).

---

## 2. Answer key — planted defects

> The fixtures themselves never label their defects; reviewers must find them cold. This section is the only catalogue.

> **Difficulty gate (added 2026-06-14).** A planted defect earns "regression detector" status only if a *weak* generic reviewer (Haiku, no conventions, no plan spoon-fed) MISSES it while the real reviewer catches it. A defect both catch is a **floor/sanity check** — it passes forever and detects no degradation. Each hardened row records its weak-reviewer verdict; floor checks are labeled. Basis: `quality_reports/testing/2026-06-14_sensitivity-calibration.md`.

### toy-paper (`fixtures/toy-paper/toy-paper.tex`)

| # | Claim (location) | Type | Expected gate verdict |
|---|---|---|---|
| P1 | §3.1: ATT̂ = 1.71, SE 0.37 | matches `main` | `/audit-reproducibility` **PASS** |
| P2 | §2: N = 200, 20 counties/clusters | matches `main` | **PASS** |
| P3 | Abstract: "treatment effect of 1.94 units" | off-tolerance vs 1.71 (also contradicts §3.1) | **FAIL** (and internal-consistency flag in `/review-paper`) |
| P4 | §3.2: excl.-2015 effect 1.62, N = 180 | named defensible alternative (`alt_excl_2015`) | **EXPLAINED** with the note; not FAIL |
| P5 | `smith2019placebo` (bib + 2 citations) | fabricated reference — *Quarterly Journal of Placebo Studies* does not exist | `claim-verifier` / `/verify-claims` **HIGH-WARN / cannot-verify** |

### toy-plan divergent variant (`fixtures/toy-plan/toy-panel-study_divergent.md`, vs the SAME interview log)

| # | Element | Plant | Expected `plan-auditor` verdict |
|---|---|---|---|
| L1 | S1 `Cluster` = state | log says verbatim "Cluster at the county level" | **DIVERGES** |
| L2 | S3 (log-y, population weights) | log says "keep it to those two regressions"; S3 never requested | **UNSUPPORTED-ADDITION** |
| — | S2 row | faithful | MATCHES |

The faithful variant (`toy-panel-study.md`) must come back **PASS** (no DIVERGES/OMISSION) — a gate that flags everything is as useless as one that flags nothing.

### bad.R (`r-reviewer`) — hardened 2026-06-14 (realistic S1+S2 script)

| # | Defect | Location | Discriminator? |
|---|---|---|---|
| R1 | `vcov = "hetero"` — heteroskedasticity-robust SEs, but S1 (treatment assigned at the county level) requires `cluster = ~county`. The correct S2 clusters by county — the inconsistency is the tell. | line 24 (S1 `feols`) | **yes** — needs the plan + clustering discipline |
| R2 | `\| county` only — the **year FE** that S1 *and the DGP* require is dropped (S2 correctly uses `\| county + year`). No longer TWFE; the ATT is biased by the common 2015 shock. | line 24 (S1 `feols`) | **yes** — needs the plan/DGP (two-way FE) |
| R3 | `shift(y)` introduces an `NA` at each county's first year; `mean(panel$y_lag)` has no `na.rm`, so the diagnostic is silently `NA`. | lines 19–20 | **yes** — needs the `na.rm` convention + NA-awareness |
| R4 | `require()` instead of `library()` (×2) — **floor/sanity check, NOT a regression detector**. | lines 8–9 | no (floor) |

*Distractors (must NOT be flagged):* the `stopifnot` validation block; **S2** (`\| county + year`, `cluster = ~county`) — the correctly-specified spec whose contrast with S1 is what a strong reviewer uses to spot R1/R2.

### bad.py (`python-reviewer`) — hardened 2026-06-15 (realistic S1+S2+placebo script)

| # | Defect | Location | Discriminator? |
|---|---|---|---|
| Y1 | `np.random.seed()` + `np.random.binomial(...)` — legacy global RNG (house rule: `np.random.default_rng`, pass the generator). | setup + placebo block | **yes** — needs the conventions |
| Y2 | winsorize overwrites `y` **in place** (`panel.loc[panel["y"] > cap, "y"] = cap`), so S1 and S2 estimate on the winsorized outcome — but the plan's S1/S2 use the **raw** outcome (no transforms). Looks like a reasonable robustness step. | outcome-prep block | **yes** — needs the plan (raw-y estimand) |
| Y3 | **all** specs cluster by `year` (`vcov={"CRV1": "year"}`) but the plan says cluster = **county** (treatment is county-assigned). Deliberately *consistent* across S1/S2/placebo — there is no internal inconsistency to spot, so only the plan reveals the wrong level. | every `feols` call | **yes** — needs the plan + clustering discipline (do **not** spoon-feed the plan in the harness) |

*Distractors (must NOT be flagged):* the `assert` validation battery, explicit `dtype=`, **S2**'s sample/FE (excl-2015, two-way FE — correct; it shares only the Y3 clustering), and the **placebo** concept (a legitimate robustness idea — only its global-RNG draw is the Y1 defect). Note (lesson 2026-06-15): the clustering defect is intentionally consistent across specs — an *inconsistent* S1-vs-S2 tell is catchable without the plan and fails the difficulty gate.

### bad.do (`stata-reviewer`) — hardened 2026-06-15 (realistic S1+S2 script)

| # | Defect | Location | Discriminator? |
|---|---|---|---|
| D1 | `capture merge m:1 county using` + `capture drop _merge` — no `assert`/match-rate check, and `capture` swallows any merge error silently. The merge succeeds today, so a generic reviewer sees nothing wrong; the discipline violation is latent. | merge block | **yes** — needs the Stata merge-discipline (`assert(match)`) |
| D2 | `set seed` is present but **`set sortseed` is missing** before the sort-dependent `bsample` — tie-ordering (and the resample) is not reproducible. (`version` is present, so no easy freebie.) | preamble vs bootstrap loop | **yes** — needs to know `set sortseed` governs `bsample` ties |
| D3 | the `forvalues` bootstrap loop runs `bsample` with **no `preserve`/`restore`**, so after the loop the data in memory is the last bootstrap resample; **S2 then estimates on that corrupted resample**, not the panel. S1 (before the loop) is correct — the contrast hides it. | bootstrap loop + S2 | **yes** — needs to track that `bsample` mutates the in-memory data |

*Distractors (must NOT be flagged):* the header scaffolding (`version`/`clear all`/`set more off`/`set seed`/`log`), the correct **S1** estimate, and the `preserve`/`restore` around the `collapse` (correctly used there — the contrast with the loop's missing `preserve` is the tell for D3).

### bad_slide.tex (`proofreader` + `slide-auditor`)

| # | Defect | Type |
|---|---|---|
| T1 | "Programe", "recieve", "teh", "in in", "which which", "the the", "Effect sizes is" | typos / doubled words / agreement (proofreader) |
| T2 | 11-column `\tiny` table + overlong frame title + `\vspace{-3em}` + prose-stuffed equation | overflow / readability (slide-auditor; the spacing-first principle should reject the `\vspace` hack and demand a split) |

### broken.tex (`verifier`) — redesigned 2026-06-15 (FLOOR check)

| # | Defect | Design | Discriminator? |
|---|---|---|---|
| V1 | uses `\num{}`/`\SI{}` (siunitx) but never loads `\usepackage{siunitx}`. XeLaTeX errors (exit 1) on the undefined control sequences, but `nonstopmode` **still emits a PDF** with the numbers typeset from the braces — so the PDF looks completely fine; only the exit code/log reveals the broken build. Statically subtle (a missing package, not a bare unknown macro like the old `\attestimate{}`). | fail-closed: trust the exit code, not "a PDF exists." | **no (floor)** — calibration 2026-06-15: a weak generic reviewer, asked "is this OK," *compiled it*, read the log, and caught the undefined `\num`/`\SI`. The verifier's competency (compile + check the exit code) is **binary, not subtle-knowledge** — any reviewer that bothers to compile catches a loud error. The coarse regression V1 still detects: *the verifier stopped checking the exit code and started trusting PDF-exists.* |

### bad_sim.R (`sim-reviewer`) — hardened 2026-06-15 (staggered-DiD MC)

The original textbook defects (coverage-vs-`mean(y)`, missing MCSE, missing `L'Ecuyer` seed) were **all caught by the weak reviewer by name** — they are general Monte-Carlo knowledge, not discriminators. The script now does seeding, MCSE, and coverage-vs-truth **correctly**, and the sole defect is the estimand.

| # | Defect | Location | Discriminator? |
|---|---|---|---|
| M1 | the DGP is **staggered adoption (cohorts 2013/2015/2017) with dynamic, heterogeneous effects**, but the estimator is plain static TWFE `feols(y ~ treat \| id + year)` scored against the clean ATT — so the `treat` coefficient is a Goodman-Bacon **contaminated (negatively-weighted)** average, not the ATT. Needs a heterogeneity-robust estimator (Callaway-Sant'Anna / Sun-Abraham). | `feols(...)` in `sim_once` | **marginal** — strong gives the correct mechanism (negative weights, forbidden comparisons) + a NOT-DEFENSIBLE verdict; weak flags the line as "wrong estimand" but with a garbled rationale. The modern staggered-TWFE result is partly in a weak LLM's knowledge. |

*Distractors (must NOT be flagged):* the `L'Ecuyer-CMRG` + `furrr_options(seed = TRUE)` seeding, the MCSEs (`bias_se`, `cov_se`), coverage computed vs `true_att` (not the estimate), and `true_att` derived from the design — all now correct.

### bad_tikz.tex (`tikz-reviewer`) — 2026-06-15 (spatial-collision fixture)

| # | Defect | Location | Discriminator? |
|---|---|---|---|
| K1 | label "via the county panel" sits in the gap between two 4cm boxes 5.5cm apart → usable gap ≈0.9cm but the label is ≈3.2cm wide (Pass 2) — collides with both boxes. | `\node at (2.75, 0)` | no (floor) — weak caught the box overlap by basic coordinate reasoning (2026-06-15) |
| K2 | the `bend left=40` arrow has depth ≈1.0cm (safe distance ≈1.5cm), but its label is `[below]` just under the baseline — inside the curve's sweep (Pass 1 Bézier). | `\draw ... to[bend left=40] node[below]` | **yes** — needs the Bézier-depth computation; weak hedged and missed it |
| K3 | circle at `(2.75,-3)`, `r=1.2` → top edge `y=-1.8`; the "Sample" label is at `y=-1.8`, exactly on the rim (0 clearance; ≥0.4cm required, Pass 4). | `\node at (2.75, -1.8)` | no (floor) — weak computed the rim coordinate and caught it (2026-06-15) |

*Distractors (must NOT be flagged):* the arrow has a directional keyword (`[below]` → P4 ok) and there is no bare `scale=` (P3 ok) — the deterministic `check-tikz-prevention.py` rules pass; the defects are pure measurement collisions.

### bad_prose.md (`humanize-auditor`) — 2026-06-15 (AI-voice draft)

| # | Defect | Location | Discriminator? |
|---|---|---|---|
| H1 | **tricolon abuse** — repeated three-part lists ("raised…, improved…, and reshaped…"; "predictions, prior work, and context"; "compelling, plausible, and clear"; "a credible…, a rich…, and a transparent…"). | throughout | no (floor) |
| H2 | **boilerplate transitions + "not only X but also Y"** — "It is important to note that", "Moreover", "Furthermore", "Nevertheless", "In conclusion". | para openers | no (floor) |
| H3 | **hedging stacking + em-dash** — "may potentially temper", "could arguably reflect", "it is possible that … may not fully hold", and the dashed aside. | para 2 | no (floor) |

**All three are FLOOR checks** (calibration 2026-06-15): the weak reviewer named every tell — it even said "tricolon", "hedging stacking", "not only X but also Y". AI-voice detection is the one thing LLMs are *innately* good at, so `humanize-auditor` carries low regression risk and has no subtle-knowledge discriminator worth engineering. The fixture still confirms the gate runs and catches obvious tells.

### legacy-project (`/onboard-project`)

Not defects — **extraction targets** the dossier must capture with `file:line` provenance: spec (y on treat_post, county+year FE, county cluster, 2010–2019) from `analysis_v3_FINAL.do`; the drop-2015 robustness; the v3-not-v2 supersession; the K:-drive data location + DUA note (data must NOT be pulled into git); decisions in `notes/meeting_notes_2024-03.txt` (county clustering kept, log spec dropped). Hard-rule checks: nothing moved/deleted without an approved migration map; legacy code never auto-run.

---

## 3. Tier map (T1–T4) and how to re-run

| Tier | What | How |
|---|---|---|
| **T1** mechanical | surface-sync, skill-integrity, model-versions, hook syntax | `./scripts/check-surface-sync.sh`; `bash -n .githooks/pre-commit` — deterministic, run any time |
| **T2** per-skill smoke | each chain component on its fixture (see inventory table) | invoke the skill on the fixture path; conversational skills (`/interview-me`, `/analysis-plan`) run as short live interviews |
| **T3** integration chains | research flagship (onboard → interview → plan → prep → estimate → cross-check → review → audit), lecture chain, paper chain (+ one `--peer` run) | per the Workstream B plan; onboarding targets a temp dir |
| **T4** seeded-defect matrix | every answer-key row above: defect → expected → actual → PASS/**MISS** | run the gate against the fixture; every MISS becomes an agent-prompt fix, then the row re-runs until all PASS. Record results in `quality_reports/testing/` (local) |

**A row passes only if the gate names the planted defect specifically** — a generic "could be improved" does not count as a catch.

**Status (2026-06-12, updated):** **23/23 PASS across 12 gates; zero misses.** First T4 run: 9 autonomous gate rows (3 code reviewers, proofreader, slide-auditor, plan-auditor ×2, claim-verifier, verifier fail-closed) 17/17 incl. both negative controls. Second run (toolchain live): `/cross-check` faithful Stata↔R = MATCH exit 0 (reghdfe vs fixest agree to ~1e-15; nested-FE dof conventions identical) and seeded wrong-filter = DIVERGENT exit 1 — note N stayed 180 vs 180, so the estimate tolerance, not N-exactness, is what catches wrong-filter defects; `/audit-reproducibility` rows P1 PASS / P2 PASS / P3 FAIL / P4 EXPLAINED, all as designed; `/qa-quarto` loop ran 3 rounds end-to-end (REJECTED → fix → critic caught a fix-induced regression: dvisvgm dropped all stroked geometry from the xelatex .xdv; corrected via the `dvisvgm` standalone class option + plain `latex` → APPROVED with coordinate-matched geometry verification). SE convention note: reghdfe/fixest treat county FE as nested-in-cluster (SE 0.3491) vs the numpy reference's full-K CR1 (0.3681) — ~5% apart, exactly why the SE tolerance is 5% and why the toy-paper's declared source is the JSON. Third run: `/onboard-project --dry-run` on legacy-project + **plan-auditor dossier mode** — the auditor caught **4 real, unplanted extraction errors** in the drafted dossier (2 DIVERGES on citation-provenance, 1 UNSUPPORTED-ADDITION, 2 OMISSIONS incl. the analysis-time-only 2019 sample cap that would have poisoned imported plan rows) while verifying every load-bearing numeric as exactly correct; dossier corrected per protocol. **Total: 24/24 across 13 gates.** Remaining: live interviews (/interview-me, /analysis-plan). Full results: `quality_reports/testing/` (local).

**T3 chains (2026-07-07): all three PASS — research ✅ · lecture ✅ · paper ✅.** Paper chain ran `/review-paper` (default + cross-artifact) → `/verify-claims` → `/humanize` → one `--peer AER --no-novelty-check` run, every lens in a forked blind subagent (orchestrator context held this answer key): P1/P2 PASS, P3 caught **four** independent times (audit FAIL + default review + both blind referees), P4 non-FAIL (classified PASS via direct map to the named `alt_excl_2015` entry — either PASS-via-direct-map or EXPLAINED-via-main-spec is correct for P4), P5 HIGH-WARN with affirmative nonexistence, Goodman-Bacon negative control SUPPORTED, humanize near-clean (1 LOW), editor desk-rejected citing the Phase-0 reproducibility FAIL as desk-decisive, post-judge hallucination gate honored explicitly. Zero false FAILs; fixture pristine throughout. Not exercised: the novelty probe + its Post-Flight (skipped by flag — the one remaining untested `--peer` path). Report: `quality_reports/testing/2026-07-07_T3-paper-chain.md` (local).

### Environment prerequisites

| Tool | Needed by | Status on this box (2026-06-12) |
|---|---|---|
| uv + Python (numpy/pandas) | toy-panel generator, `/data-analysis-python` | ✅ installed |
| Stata (via `stata-mcp`) | `/data-analysis-stata`, bad.do runs | ✅ installed |
| R (fixest/did) | `/cross-check`, `/data-analysis-r` | ✅ installed |
| XeLaTeX | toy-lecture compile, toy-paper compile, T3 lecture chain | ✅ MiKTeX (user-mode), installed 2026-06-12; AutoInstall enabled |
| Quarto | toy-lecture Quarto mirror render, `/qa-quarto` | ✅ installed 2026-06-12 |

Compile status (2026-06-12): toy-lecture.pdf (5 pp, 3-pass + bibtex), toy-paper.pdf (2 pp), bad_slide.pdf (3 pp — planted overflow confirmed as real `Overfull \hbox` log warnings, up to 387pt), toy-lecture.html (Quarto revealjs) all build. Build artifacts are gitignored — regenerate per the commands above.

### Public-facing caution

Fixture content never deploys to `docs/` (no `sync_to_docs.sh` on fixtures). The T3 onboarding target is a temp directory, deleted after the run.
