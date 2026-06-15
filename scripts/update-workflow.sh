#!/usr/bin/env bash
#
# update-workflow.sh — pull workflow MACHINERY updates from the template into
# this project, without touching project-owned content.
#
# Overlays ONLY  .claude/  scripts/  templates/  from `upstream`.
# NEVER touches  CLAUDE.md  or  MEMORY.md  (project-owned — would clobber your
# project config / learnings). Review-gated: default is a dry-run summary;
# pass --apply to overlay (staged, NOT committed — you review then commit).
#
# Usage:
#   update-workflow.sh [--dry-run] [--apply] [--branch main]
#
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

MODE="dry-run"; BRANCH="main"
while [ $# -gt 0 ]; do
    case "$1" in
        --dry-run) MODE="dry-run"; shift;;
        --apply) MODE="apply"; shift;;
        --branch) BRANCH="$2"; shift 2;;
        *) echo "update-workflow: unknown arg '$1'" >&2; exit 2;;
    esac
done

git remote get-url upstream >/dev/null 2>&1 || {
    echo "update-workflow: no 'upstream' remote. Add the template as upstream:" >&2
    echo "    git remote add upstream <template-repo-path-or-url>" >&2; exit 2; }

echo "── fetching upstream ($BRANCH) ──"
git fetch --quiet upstream "$BRANCH"
REF="upstream/$BRANCH"
PATHS=(.claude scripts templates)

echo ""
echo "── machinery changes vs $REF (.claude / scripts / templates) ──"
if git diff --quiet HEAD "$REF" -- "${PATHS[@]}"; then
    echo "  ✓ already up to date — nothing to overlay."; exit 0
fi
git diff --stat HEAD "$REF" -- "${PATHS[@]}"

# Highlight NEW skills/agents/rules (dirs/files in upstream not in HEAD).
echo ""
echo "── new in $REF ──"
for kind in skills agents rules hooks; do
    new="$(comm -13 \
        <(git ls-tree -r --name-only HEAD     -- ".claude/$kind" 2>/dev/null | sort) \
        <(git ls-tree -r --name-only "$REF"   -- ".claude/$kind" 2>/dev/null | sort) || true)"
    [ -n "$new" ] && { echo "  $kind:"; printf '    + %s\n' $new; }
done

if [ "$MODE" = "dry-run" ]; then
    echo ""
    echo "Dry run. To overlay the machinery (staged, not committed):  ./scripts/update-workflow.sh --apply"
    echo "(CLAUDE.md and MEMORY.md are never overlaid — they're project-owned.)"
    exit 0
fi

echo ""
echo "── overlaying machinery from $REF (CLAUDE.md / MEMORY.md untouched) ──"
git checkout "$REF" -- "${PATHS[@]}"
# Safety: ensure project-owned files were not pulled in via the paths above.
git restore --staged --worktree CLAUDE.md MEMORY.md 2>/dev/null || true
git add "${PATHS[@]}"
echo ""
echo "✓ Machinery overlaid and STAGED (not committed). Review, then:"
echo "    git commit -m 'chore: pull workflow updates from template ($REF)'"
echo "  Re-run your project's analysis if a skill you rely on changed."
