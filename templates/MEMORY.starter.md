# Project Memory

Corrections and learned facts that persist across sessions for THIS project.
When a mistake is corrected, append a `[LEARN:category]` entry below.

> Starter seeded from the workflow template — a few broadly-useful research-doing
> lessons are kept; template-maintenance lessons were dropped. This file now
> accumulates *this project's* learnings.

---

## Workflow

[LEARN:workflow] For non-trivial tasks: enter plan mode → check MEMORY.md → (for ambiguous/large tasks) write a requirements spec with MUST/SHOULD/MAY → save the plan to `quality_reports/plans/` → get approval → implement. Plans/specs/logs live on disk so they survive context compression.

[LEARN:workflow] Spec-then-plan catches ambiguity before planning and reduces rework. Use AskUserQuestion (3–5 questions) for genuinely ambiguous asks; otherwise infer and state the assumption in one line.

## Data & reproducibility

[LEARN:data] Standing boundary — project data never leaves the coauthor circle (incl. to Claude) without explicit per-instance consent. Work data through code you write + the user runs; ingest only aggregated/cleared outputs. Disclosure-clear anything before it goes external.

[LEARN:replication] Cross-language tolerance (Stata↔R/Python): point estimate rel ≤ 1e-2, SE rel ≤ 5e-2, N exact. A gap inside an estimator convention (e.g. nested-FE vs full-K CR1 dof) is **EXPLAINED with a named alternative**, not a FAIL. Record each numeric claim's provenance in a passport (`quality_reports/passports/<slug>.yaml`).

[LEARN:replication] Onboard→plan provenance seam: when `/analysis-plan` imports from a dossier, every dossier-confirmed answer the plan relies on (incl. cleaning filters) must be written into the interview log tagged `[from dossier]` — the forked plan-auditor reads only the log.

## Cost / model routing

[LEARN:routing] Match model tier to cognitive demand: Haiku for mechanical work, Sonnet for review/critique, Opus for high-judgment (estimation review, claim-verifier, editor/referees, plan-auditor). Tune `effort` before swapping tiers. Don't demote claim-verifier / referees to save cost.

## Verification (three complementary patterns — don't collapse them)

[LEARN:pattern] (1) Critic→fixer loop (presentation/structural parity, e.g. `/qa-quarto`); (2) cross-artifact review (paper claims ↔ the code/outputs that produced them); (3) fresh-context CoVe verifier (`/verify-claims`, `claim-verifier`) for factual/citation hallucination. Each enforces independence differently.
