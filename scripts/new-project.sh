#!/usr/bin/env bash
#
# new-project.sh — greenfield front door. Scaffolds a NEW project from this
# template in the two-folder layout, prunes template-development content, and
# makes the initial commit. (For an EXISTING project, use /onboard-project.)
#
# Usage:
#   new-project.sh NAME [PARENT_DIR] [--data-mode shared|restricted|public] [--institution "Name"]
# Defaults: PARENT_DIR=~/Research, --data-mode restricted (safe).
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

NAME=""; PARENT="$HOME/Research"; DATA_MODE="restricted"; INSTITUTION=""
POS=0
while [ $# -gt 0 ]; do
    case "$1" in
        --data-mode) DATA_MODE="$2"; shift 2;;
        --institution) INSTITUTION="$2"; shift 2;;
        --*) echo "new-project: unknown option '$1'" >&2; exit 2;;
        *) if [ "$POS" -eq 0 ]; then NAME="$1"; else PARENT="$1"; fi; POS=$((POS+1)); shift;;
    esac
done
[ -n "$NAME" ] || { echo "Usage: new-project.sh NAME [PARENT_DIR] [--data-mode ...] [--institution ...]" >&2; exit 2; }
PARENT="${PARENT/#\~/$HOME}"
DEST="$PARENT/$NAME"

# 1. Scaffold the shared two-folder core.
bash "$SCRIPT_DIR/scaffold-project.sh" \
    --name "$NAME" --parent "$PARENT" --data-mode "$DATA_MODE" \
    ${INSTITUTION:+--institution "$INSTITUTION"}

cd "$DEST"

# 2. Prune template-DEVELOPMENT content (machinery stays; see plan Q2).
echo "── new-project: pruning template-development content ──"
# NB: engine scripts/ and templates/ are deliberately left identical to the
# template so `update-workflow.sh` (which overlays .claude/scripts/templates from
# upstream) stays a clean no-op. The sample analysis pipeline under scripts/R is
# harmless noise (project code lives in shared/code/), so it's kept, not pruned.
PRUNE=(
    tests guide docs .github master_supporting_docs explorations
    "Slides/HelloWorld.tex" "Quarto/HelloWorld.qmd"
    CHANGELOG.md
)
for p in "${PRUNE[@]}"; do
    git rm -r --quiet --ignore-unmatch -- "$p" >/dev/null 2>&1 || true
    rm -rf -- "$p" 2>/dev/null || true
done

# 3. Replace the template README with a minimal project README.
cat > README.md <<EOF
# $NAME

Research project scaffolded from the academic-workflow template ($(date +%Y-%m-%d 2>/dev/null || echo)).

- **This (engine) folder** holds the workflow machinery + internal reports — private.
- **\`shared/\`** holds the project (data, code, results, paper, slides) — shared with coauthors via Dropbox.
- See [CLAUDE.md](CLAUDE.md) for the data policy, commands, and current state.
- Pull workflow updates from the template: \`./scripts/update-workflow.sh --dry-run\`.
EOF

# 4. Initial commit (runs the research pre-commit hook: data-leak + quality gates).
git add -A
git commit -q -m "chore: scaffold $NAME from academic-workflow template

Two-folder layout (engine + shared/), data-mode=$DATA_MODE. Template wired as
the 'upstream' remote for workflow updates (scripts/update-workflow.sh)." \
    || { echo "new-project: initial commit failed (see hook output above)" >&2; exit 1; }

# 5. Next steps.
cat <<EOF

✓ New project ready: $DEST   (data-mode: $DATA_MODE)

Next:
  1. Dropbox-share ONLY the 'shared/' subfolder with your coauthors (nested share);
     confirm the parent (engine) folder stays private.
  2. Open Claude Code in the engine folder ($DEST).
  3. Run ./scripts/install-hooks.sh  (already configured here, but safe to re-run).
$( [ "$DATA_MODE" = restricted ] && echo "  4. Set \$DATA_HOME (microdata location) in .claude/state/personal-memory.md;" && echo "     write the access steps in shared/data/README.md." || echo "  4. Place data in shared/data/ (raw/, processed/) — it is gitignored, never committed." )
  5. Specify the project: /interview-me  →  /analysis-plan
EOF
