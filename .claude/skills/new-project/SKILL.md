---
name: new-project
description: Scaffold a NEW research project from this template in the two-folder layout (private engine + Dropbox-shared `shared/` child). Use when the user says "start a new project", "set up a new project", "new project from the template", "scaffold a project", or "bootstrap a project". For adopting an EXISTING messy project instead, use /onboard-project.
argument-hint: "[project-name] [parent-dir]"
allowed-tools: ["Read", "Bash", "Glob"]
disable-model-invocation: true
---

# New Project from Template

Stand up a brand-new research project from this template as **engine (private machinery) + `shared/` (Dropbox folder shared with coauthors)**, with data handling correct by default. Greenfield only — `/onboard-project` handles existing projects (both land in the same layout via the shared `scripts/scaffold-project.sh`).

## Pre-Flight (collect BEFORE running — a script can't stop to ask)

Gather and **echo back** for confirmation:

1. **Project name** — `$1` if given (e.g. `2026_AutoTransactions`).
2. **Parent dir** — `$2` if given; default `~/Research`. The project is created at `<parent>/<name>`.
3. **Data mode** — decides where microdata lives:
   - `shared` — shareable among coauthors, stored on Dropbox (`shared/data/`, gitignored).
   - `public` — OK to share publicly once disclosure-cleared.
   - `restricted` *(default, safe)* — microdata lives OUTSIDE Dropbox/git (`$DATA_HOME`); only cleared outputs + codebook reach `shared/`. Required when the DUA forbids consumer cloud or not all coauthors are covered (see [`confidential-data.md`](../../rules/confidential-data.md)).
4. **Institution** *(optional)* — fills the CLAUDE.md header.

**Standing data boundary (always applies, every mode):** "shareable" means within the coauthor circle only — never outside the coauthors, **never to Claude/the model**, never elsewhere, without explicit per-instance consent. Claude does not read raw data into context; it works through code it writes + the user runs. This goes into the project's CLAUDE.md.

## Steps

Step 1: **Confirm the Pre-Flight** values with the user (one short echo; proceed on "yes").

Step 2: **Run the bootstrap:**
```bash
./scripts/new-project.sh "<name>" "<parent>" --data-mode <mode> [--institution "<inst>"]
```
This clones the template, wires `upstream`, resets memory/state, generates `CLAUDE.md` from `templates/CLAUDE.project-stub.md`, builds the `shared/` subtree (DUA-aware), sets `.gitignore` + the research pre-commit hook, prunes template-development content, and makes the initial commit.

Step 3: **Verify** (read-only):
   - `git -C <dest> log --oneline -1` shows the scaffold commit; `git -C <dest> remote -v` shows `upstream`.
   - `shared/` subtree exists; for `restricted`, `shared/data/` holds only `docs/` + `README.md` (no microdata).
   - `git -C <dest> status` is clean; nothing data-shaped is tracked (`git -C <dest> ls-files shared/data`).

Step 4: **Report next steps** (the script prints these): Dropbox-share only `shared/`; open Claude Code in the engine; set `$DATA_HOME` (restricted) or place data in `shared/data/` (shared); then `/interview-me` → `/analysis-plan`.

## Examples

### Example 1: Shareable-data project
**User says:** "Start a new project 2026_AutoTransactions; data is shareable among my coauthors on Dropbox."
**Pre-Flight:** name=`2026_AutoTransactions`, parent=`~/Dropbox/Research`, data-mode=`shared`.
**Action:** `./scripts/new-project.sh "2026_AutoTransactions" "~/Dropbox/Research" --data-mode shared`
**Result:** `~/Dropbox/Research/2026_AutoTransactions/` with engine + `shared/data/{raw,processed,docs}` (gitignored), scaffold commit, upstream wired.

### Example 2: Restricted-data project
**User says:** "New project for the FSRDC analysis — the data can't leave the secure server."
**Pre-Flight:** data-mode=`restricted`.
**Result:** `shared/data/` holds only `docs/` + an access-request README; microdata stays external (`$DATA_HOME`).

## Troubleshooting

**Error:** `destination already exists`
**Cause:** a folder of that name is already at the parent path.
**Solution:** pick a new name, or remove/rename the existing folder.

**Error:** initial commit aborted by the pre-commit hook.
**Cause:** the research pre-commit gate (data-leak guard / quality score) failed.
**Solution:** read the hook output; usually something data-shaped was staged — unstage it. The scaffold itself stages no data.

**Want updates later?** From the project: `./scripts/update-workflow.sh --dry-run` then `--apply` (overlays `.claude`/`scripts`/`templates` only; never `CLAUDE.md`/`MEMORY.md`).
