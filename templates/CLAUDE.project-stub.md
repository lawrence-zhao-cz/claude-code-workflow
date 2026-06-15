# CLAUDE.md — {{PROJECT_NAME}}

**Project:** {{PROJECT_NAME}}
**Institution:** {{INSTITUTION}}
**Created:** {{CREATED_DATE}} (from the academic-workflow template)
**Workflow updates:** pull from the template with `./scripts/update-workflow.sh` (machinery only).

> This is a **research project**, scaffolded by `/new-project`. The workflow machinery lives in this *engine* folder; the project content coauthors share lives in `shared/`. See the two-folder map below.

---

## Two-folder layout

```
<this engine folder>/            ← PRIVATE (your Dropbox, Mac↔PC). Claude runs HERE.
├── .claude/  CLAUDE.md  MEMORY.md      machinery + project config
├── quality_reports/                    INTERNAL: plans, logs, reviews — NOT shared
├── templates/  scripts/  Preambles/  Bibliography_base.bib
└── shared/   ──────────────────────────  ← SHARED with coauthors (Dropbox nested share)
    ├── README.md
    ├── data/      {{DATA_LAYOUT_NOTE}}
    ├── code/{python,stata,R}
    ├── results/{tables,figures}
    ├── paper/   (.tex + .pdf)
    └── slides/  (.tex + .pdf)
```

**Only `shared/` is shared with coauthors.** Everything else stays private.

---

## DATA POLICY (read before touching any data)

{{DATA_MODE_NOTE}}

**Standing boundary (all projects):** data — even when shareable among coauthors — must **never** go to anyone outside the coauthor circle, **to Claude/the model**, or anywhere else **without explicit per-instance consent**.

- Claude does **not** read raw / row-level data files into context. It works through code it *writes* and the user (or local execution) *runs*, and ingests only aggregated / disclosure-cleared **outputs**.
- Raw + processed microdata are **gitignored** (`shared/data/**` for shareable data; an external `$DATA_HOME` for restricted data) — never committed.
- Anything built on the data passes disclosure clearance (`/disclosure-check`) before it goes **external** (a draft sent out, a slide, a commit to a public repo, an email).
- A coauthor joining gets a `/coauthor-brief` (access steps), never a data drop. Restricted-data terms: see [`.claude/rules/confidential-data.md`](.claude/rules/confidential-data.md).

---

## Core Principles

- **Plan first** — enter plan mode before non-trivial tasks; save plans to `quality_reports/plans/`.
- **Verify after** — compile/render and confirm output at the end of every task.
- **Quality gates** — nothing ships below 80/100.
- **[LEARN] tags** — when corrected, append `[LEARN:category]` to [MEMORY.md](MEMORY.md).

---

## Commands

```bash
# Compile slides (XeLaTeX 3-pass + bibtex)
cd shared/slides && TEXINPUTS=../../Preambles:$TEXINPUTS xelatex -interaction=nonstopmode <talk>.tex
BIBINPUTS=../..:$BIBINPUTS bibtex <talk> && xelatex <talk>.tex && xelatex <talk>.tex

# Compile the paper
cd shared/paper && TEXINPUTS=../../Preambles:$TEXINPUTS xelatex -interaction=nonstopmode <paper>.tex   # (+ bibtex, 3-pass)

# Analysis pipelines (code in shared/code/)
uv run python shared/code/python/00_run_all.py     # data prep
# Stata estimation runs via stata-mcp (see .mcp.json);  R cross-check: Rscript shared/code/R/90_crosscheck.R

# Quality score (must be >= 80 to commit)
python3 scripts/quality_score.py shared/paper/<paper>.tex

# Pull workflow updates from the template (machinery only, review-gated)
./scripts/update-workflow.sh --dry-run
```

---

## Language Roles (per-task; skills read these)

| Role | Default | Tooling |
| --- | --- | --- |
| **Data prep** | **Python** (pandas/polars) | `shared/code/python/` → `/data-analysis-python` |
| **Estimation** | **Stata** (`reghdfe`/`csdid`, `esttab`) | `shared/code/stata/` → `/data-analysis-stata` |
| **Cross-check / replication** | **R** (`fixest`/`did`) | `shared/code/R/` → `/cross-check` |

Replication is continuous: data-prep validation, independent re-implementation (`/cross-check`), auto cross-check after estimation, pre-submission audit (`/audit-reproducibility`), accepted-article deposit (`/replication-package`).

---

## Skills Quick Reference

The full skill table is in the template README. Most-used here:
- **Analysis:** `/analysis-plan` `/data-analysis-python` `/data-analysis-stata` `/cross-check` `/audit-reproducibility` `/disclosure-check`
- **Paper:** `/review-paper` (`--peer`) `/verify-claims` `/proofread` `/humanize` `/respond-to-referees`
- **Slides:** `/create-lecture` `/compile-latex` `/qa-quarto` `/slide-excellence`
- **Project:** `/interview-me` `/coauthor-brief` `/commit` `/checkpoint` `/learn`

---

## Quality Thresholds

| Score | Checkpoint | Meaning |
|-------|------|---------|
| 80 | Commit | Good enough to save |
| 90 | PR / share with coauthors | Ready to circulate |
| 95 | Excellence | Aspirational |

Enforced by `/commit` and the `.githooks/pre-commit` quality gate (run `./scripts/install-hooks.sh` once). Bypass sparingly with `SKIP_QUALITY_GATE=1` or `--no-verify`.

---

## Current Project State

| Component | Status | Location | Notes |
| --- | --- | --- | --- |
| Research question | TODO | — | run `/interview-me` to specify |
| Analysis plan | TODO | `scripts/analysis_plans/` | run `/analysis-plan` |
| Data | TODO | `shared/data/` | {{DATA_LAYOUT_NOTE}} |
| Paper | TODO | `shared/paper/` | — |
| Slides | TODO | `shared/slides/` | — |
