#!/usr/bin/env bash
# branch_audit.test.sh -- offline test for scripts/branch_audit.sh.
# Builds a synthetic repo in mktemp -d, runs the audit against it, asserts statuses.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SCRIPT="$REPO_ROOT/scripts/branch_audit.sh"

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=t@example.com
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=t@example.com

cd "$TMP"
git init -q -b main .
echo one > file.txt
git add file.txt
git commit -qm "initial"

# merged branch: branched off main, then merged back into main.
git checkout -qb feature/merged
echo two >> file.txt
git commit -qam "feature work"
git checkout -q main
git merge -q --no-ff feature/merged -m "merge feature"

# divergent branch: branched off main, never merged (stays active).
git checkout -qb feature/divergent
echo three >> file.txt
git commit -qam "divergent work"

# stale branch: old committer date, ahead of main, never merged.
git checkout -qb feature/stale main
echo four >> file.txt
GIT_COMMITTER_DATE="$(date -d '30 days ago' --rfc-2822 2>/dev/null || date -v-30d '+%Y%m%d%H%M.%S')" git commit -qam "old work" --date="30 days ago" 2>/dev/null || {
  # portable fallback: use a fixed old epoch via env override
  GIT_COMMITTER_DATE="@1600000000 +0000" git commit -qam "old work"
}

cd "$REPO_ROOT"

OUT=$(bash "$SCRIPT" "$TMP")

fail() { echo "FAIL: $1"; exit 1; }

echo "$OUT" | grep -q "^merged feature/merged " || fail "expected 'merged feature/merged' line, got: $OUT"
echo "$OUT" | grep -qE "^active feature/divergent |^stale feature/divergent " || fail "expected active/stale for divergent, got: $OUT"
echo "$OUT" | grep -q "^stale feature/stale " || fail "expected 'stale feature/stale', got: $OUT"

# Read-only guarantee: the script must contain no deletion command.
if grep -qE "branch -[dD]|push .*--delete" "$SCRIPT"; then
  fail "script contains a deletion command"
fi

echo OK
