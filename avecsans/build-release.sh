#!/usr/bin/env bash
# Rebuilds the `release` branch: upstream/main, then every branch in
# avecsans/branches.txt (as pushed to origin), then the `avecsans` branch
# (this script, the branch list and the publish workflow).
#
# Run it in a worktree of the fork that may be switched to `release`, with
# a clean tree:
#
#   avecsans/build-release.sh             start over from upstream/main
#   avecsans/build-release.sh --continue  after resolving a conflict
#
# Conflicts between branches are recorded with git rerere, so each one only
# has to be resolved once, and CHANGELOG.md is merged by keeping both sides'
# additions. Nothing is pushed; see avecsans/README.md.
set -euo pipefail

publish_branch=avecsans

if [ -n "$(git status --porcelain --untracked-files=no)" ] && ! git rev-parse -q --verify MERGE_HEAD >/dev/null; then
  echo "The working tree has changes; commit or remove them first." >&2
  exit 1
fi

git config rerere.enabled true
git config rerere.autoupdate true

# Every pull request adds to the changelog's Unreleased section: keep both
# sides' lines instead of stopping at a conflict. Local to this clone.
attributes="$(git rev-parse --git-common-dir)/info/attributes"
mkdir -p "$(dirname "$attributes")"
grep -qx 'CHANGELOG.md merge=union' "$attributes" 2>/dev/null || echo 'CHANGELOG.md merge=union' >> "$attributes"

if [ "${1:-}" = "--continue" ]; then
  if git rev-parse -q --verify MERGE_HEAD >/dev/null; then
    if [ -n "$(git diff --name-only --diff-filter=U)" ]; then
      echo "Unresolved conflicts left:" >&2
      git diff --name-only --diff-filter=U >&2
      exit 1
    fi
    git commit --no-edit
  fi
  if [ "$(git branch --show-current)" != release ]; then
    echo "--continue expects the release branch to be checked out." >&2
    exit 1
  fi
else
  git fetch upstream
  git fetch origin --prune
  git checkout --no-track -B release upstream/main
fi

branches=$(git show "$publish_branch:avecsans/branches.txt" | sed -e 's/#.*//' -e 's/[[:space:]]//g' | grep -v '^$')

merge() {
  local ref=$1
  if git merge-base --is-ancestor "$ref" HEAD; then
    return
  fi
  echo "Merging $ref"
  if ! git merge --no-ff --no-edit "$ref"; then
    # rerere may have resolved every conflict from an earlier run.
    if [ -z "$(git diff --name-only --diff-filter=U)" ]; then
      git commit --no-edit
    else
      echo >&2
      echo "Conflict merging $ref. Resolve it, then run: avecsans/build-release.sh --continue" >&2
      exit 1
    fi
  fi
}

for branch in $branches; do
  merge "origin/$branch"
done
merge "$publish_branch"

echo
echo "release is upstream/main + $(echo "$branches" | wc -l) branches + $publish_branch."
echo "Push it with: git push --force-with-lease origin release"
