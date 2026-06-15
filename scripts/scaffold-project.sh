#!/usr/bin/env bash
#
# scaffold-project.sh — SHARED CORE for standing up a project from this template
# in the two-folder layout (private engine + Dropbox-shared `shared/` child).
#
# Used by:
#   • /new-project  (greenfield: scaffold + prune template-dev content)
#   • /onboard-project  (existing project: scaffold, then import the legacy files)
#
# It does NOT prune template-dev content and does NOT import any files — those
# belong to the callers. It clones, wires `upstream`, resets memory/state,
# generates CLAUDE.md, builds the `shared/` subtree (DUA-aware), sets ignores +
# the research pre-commit hook. It does NOT commit (the caller commits).
#
# Usage:
#   scaffold-project.sh --name NAME --parent DIR [options]
# Options:
#   --data-mode {shared|restricted|public}   default: restricted (safe)
#       shared      microdata in shared/data/ (gitignored); coauthors only
#       public      shared/data/ ; OK to share publicly once cleared
#       restricted  microdata EXTERNAL ($DATA_HOME, not Dropbox/git); shared/data/ = docs + access README
#   --institution "Name"                      default: (unset)
#   --template-source PATH                    default: this script's repo root
#
set -euo pipefail

NAME=""; PARENT=""; DATA_MODE="restricted"; INSTITUTION=""; TEMPLATE_SOURCE=""
while [ $# -gt 0 ]; do
    case "$1" in
        --name) NAME="$2"; shift 2;;
        --parent) PARENT="$2"; shift 2;;
        --data-mode) DATA_MODE="$2"; shift 2;;
        --institution) INSTITUTION="$2"; shift 2;;
        --template-source) TEMPLATE_SOURCE="$2"; shift 2;;
        *) echo "scaffold-project: unknown arg '$1'" >&2; exit 2;;
    esac
done

[ -n "$NAME" ]   || { echo "scaffold-project: --name is required" >&2; exit 2; }
[ -n "$PARENT" ] || { echo "scaffold-project: --parent is required" >&2; exit 2; }
case "$DATA_MODE" in shared|restricted|public) ;; *) echo "scaffold-project: --data-mode must be shared|restricted|public" >&2; exit 2;; esac

# Resolve the template source (committed HEAD is what gets cloned).
if [ -z "$TEMPLATE_SOURCE" ]; then
    TEMPLATE_SOURCE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fi
[ -d "$TEMPLATE_SOURCE/.git" ] || { echo "scaffold-project: template source is not a git repo: $TEMPLATE_SOURCE" >&2; exit 2; }

PARENT="${PARENT/#\~/$HOME}"          # expand a leading ~
mkdir -p "$PARENT"
DEST="$PARENT/$NAME"
[ -e "$DEST" ] && { echo "scaffold-project: destination already exists: $DEST" >&2; exit 2; }

echo "── scaffold: cloning template → $DEST ──"
git clone --quiet "$TEMPLATE_SOURCE" "$DEST"
cd "$DEST"

# upstream = the template (for `update-workflow.sh`); drop the cloned origin.
git remote rename origin upstream
echo "  upstream → $TEMPLATE_SOURCE"

# ── reset memory / internal state ──────────────────────────────────────────
cp templates/MEMORY.starter.md MEMORY.md
rm -f quality_reports/did_validation.md
find quality_reports -type f ! -name '.gitkeep' -delete 2>/dev/null || true
mkdir -p .claude/state && : > .claude/state/personal-memory.md
printf '%% Bibliography for %s — add project references here.\n' "$NAME" > Bibliography_base.bib

# ── per-mode data strings ──────────────────────────────────────────────────
case "$DATA_MODE" in
  shared)
    DATA_MODE_NOTE="**This project's data is shareable among coauthors and stored on Dropbox** (\`shared/data/\`). It is NOT public."
    DATA_LAYOUT_NOTE="raw/ + processed/ here (gitignored), docs/ = codebook";;
  public)
    DATA_MODE_NOTE="**This project's data may be shared publicly once disclosure-cleared.** It lives in \`shared/data/\`."
    DATA_LAYOUT_NOTE="raw/ + processed/ here (gitignored until cleared), docs/ = codebook";;
  restricted)
    DATA_MODE_NOTE="**This project's data is RESTRICTED.** Microdata lives OUTSIDE this repo and outside Dropbox (\`\$DATA_HOME\`, recorded in \`.claude/state/personal-memory.md\`); only disclosure-cleared outputs + the codebook reach \`shared/\`. See \`.claude/rules/confidential-data.md\`."
    DATA_LAYOUT_NOTE="docs/ + access README only; microdata external (\$DATA_HOME)";;
esac

# ── generate CLAUDE.md from the stub ───────────────────────────────────────
CREATED_DATE="$(date +%Y-%m-%d 2>/dev/null || echo 'unknown')"
PROJECT_NAME="$NAME" INSTITUTION="${INSTITUTION:-(set in CLAUDE.md)}" CREATED_DATE="$CREATED_DATE" \
DATA_MODE_NOTE="$DATA_MODE_NOTE" DATA_LAYOUT_NOTE="$DATA_LAYOUT_NOTE" \
python3 - <<'PY'
import os
src = open("templates/CLAUDE.project-stub.md").read()
for k in ("PROJECT_NAME","INSTITUTION","CREATED_DATE","DATA_MODE_NOTE","DATA_LAYOUT_NOTE"):
    src = src.replace("{{%s}}" % k, os.environ[k])
open("CLAUDE.md","w").write(src)
PY

# ── build the shared/ subtree ──────────────────────────────────────────────
mkdir -p shared/code/python shared/code/stata shared/code/R \
         shared/results/tables shared/results/figures \
         shared/paper shared/slides shared/data/docs
for d in code/python code/stata code/R results/tables results/figures paper slides data/docs; do
    touch "shared/$d/.gitkeep"
done

if [ "$DATA_MODE" = "restricted" ]; then
    cat > shared/data/README.md <<EOF
# Data — RESTRICTED

The microdata for this project is **not** stored here or anywhere in Dropbox/git.
It lives in a DUA-approved / local-only location ('\$DATA_HOME', recorded per-machine
in the engine's '.claude/state/personal-memory.md').

**Coauthors:** to obtain access, follow the data provider's request process — ask the PI
for the '/coauthor-brief' with the exact steps. This folder holds only the codebook
('docs/') and disclosure-cleared outputs.
EOF
else
    mkdir -p shared/data/raw shared/data/processed
    touch shared/data/raw/.gitkeep shared/data/processed/.gitkeep
fi

# ── coauthor-facing README ─────────────────────────────────────────────────
cat > shared/README.md <<EOF
# $NAME — shared project folder

This Dropbox folder is shared with the project's coauthors. It holds the project's
data, code, results, paper, and slides. (The workflow machinery lives in a separate
private folder and is not shared.)

## Layout
- \`data/\`    — $DATA_LAYOUT_NOTE
- \`code/\`    — analysis scripts: \`python/\` (prep), \`stata/\` (estimation), \`R/\` (cross-check)
- \`results/\` — \`tables/\`, \`figures/\` (disclosure-cleared)
- \`paper/\`   — manuscript (.tex + .pdf)
- \`slides/\`  — presentation (.tex + .pdf)

## Please note
- **Data stays within this coauthor group.** Do not share it outside the coauthors
  or upload it to external services without the PI's explicit consent.
- Raw/processed microdata is **gitignored** — never committed to version control.
EOF

# ── extend .gitignore (data never committed) ───────────────────────────────
cat >> .gitignore <<EOF

# ── Project data ($DATA_MODE) — never commit microdata ──
shared/data/raw/
shared/data/processed/
EOF
if [ "$DATA_MODE" = "restricted" ]; then
    # Belt-and-suspenders: nothing under shared/data except docs + the README.
    cat >> .gitignore <<'EOF'
shared/data/*
!shared/data/docs/
!shared/data/docs/**
!shared/data/README.md
EOF
fi

# ── install the research pre-commit hook (no template surface-sync) ─────────
cp templates/pre-commit-research.sh .githooks/pre-commit
chmod +x .githooks/pre-commit
git config core.hooksPath .githooks

echo "✓ scaffold complete: $DEST  (data-mode=$DATA_MODE)"
echo "  (caller is responsible for any pruning/import and the initial commit)"
