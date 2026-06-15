#!/usr/bin/env bash
#
# Pre-commit gate for a RESEARCH PROJECT scaffolded from the academic-workflow
# template. (Installed by scaffold-project.sh as .githooks/pre-commit; replaces
# the template's own hook, which also runs a template-doc "surface-sync" check
# that is meaningless for a research project.)
#
# Two gates on the STAGED changes, both abort the commit on failure:
#   1. Data-leak guard (ALWAYS): refuse to commit raw/restricted microdata or
#      anything under a data/ dir — the never-commit-data rule, enforced.
#   2. Quality score (>= 80) on staged .qmd/.tex/.R/.py/.do files with rubrics.
#
# Escape hatches (record the reason in the commit message):
#   SKIP_QUALITY_GATE=1 git commit ...   # skip only the quality score
#   git commit --no-verify ...           # skip ALL hooks (last resort)
# The data-leak guard has NO env bypass — use --no-verify if you truly must.
#
set -uo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || {
    echo "pre-commit: not inside a git work tree" >&2; exit 2; }
cd "$REPO_ROOT" || exit 2

FAIL=0
STAGED_ALL="$(git diff --cached --name-only --diff-filter=ACM 2>/dev/null)"

# ── Gate 1: data-leak guard ───────────────────────────────────────────────
# Block microdata formats and anything under a data/{raw,processed,restricted}
# path from ever entering history. .gitignore should already cover these; this
# is the backstop for a forced `git add`.
LEAK="$(printf '%s\n' "$STAGED_ALL" | grep -Ei '(^|/)data/(raw|processed|restricted)/|\.(dta|sav|por|rdata|rds)$|(^|/)(raw|restricted|confidential)/' || true)"
if [ -n "$LEAK" ]; then
    echo "✗ pre-commit DATA-LEAK GUARD: refusing to commit what looks like data:" >&2
    printf '    %s\n' "$LEAK" >&2
    echo "  Data must never be committed (see CLAUDE.md DATA POLICY). Unstage it:" >&2
    echo "    git restore --staged <file>" >&2
    echo "  If this is genuinely a non-data file misnamed, bypass with: git commit --no-verify" >&2
    FAIL=1
fi

# ── Gate 2: quality score ─────────────────────────────────────────────────
if [ "${SKIP_QUALITY_GATE:-0}" = "1" ]; then
    echo "── pre-commit: quality gate SKIPPED (SKIP_QUALITY_GATE=1) ──"
elif [ -f scripts/quality_score.py ]; then
    STAGED="$(printf '%s\n' "$STAGED_ALL" | grep -Ei '\.(qmd|tex|R|py|do)$' || true)"
    if [ -n "$STAGED" ]; then
        n="$(printf '%s\n' "$STAGED" | grep -c .)"
        echo "── pre-commit: quality score (>= 80) on ${n} staged file(s) ──"
        while IFS= read -r f; do
            [ -z "$f" ] && continue; [ -f "$f" ] || continue
            python3 scripts/quality_score.py "$f"; rc=$?
            if [ "$rc" -ne 0 ]; then
                echo "✗ quality gate: '$f' failed (rc=$rc — 2=compile/syntax failure, 1=score<80)." >&2
                FAIL=1
            fi
        done <<< "$STAGED"
    else
        echo "── pre-commit: no staged scoreable files (.qmd/.tex/.R/.py/.do) ──"
    fi
fi

if [ "$FAIL" -ne 0 ]; then
    echo "" >&2; echo "✗ pre-commit gate failed — commit aborted." >&2; exit 1
fi
echo "✓ pre-commit gates passed."
exit 0
