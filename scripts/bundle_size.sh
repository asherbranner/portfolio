#!/usr/bin/env bash
# bundle_size.sh - computes total bytes of the shipped app surface.
# The server serves: public/ (static assets) and views/ (EJS templates).
# Excludes node_modules, .git, logs. Prints 'BUNDLE_SIZE bytes=<n> files=<n>'.
# Fails (exit 1) when bytes exceeds BUDGET_BYTES (default from tests/bundle_budget.txt).

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUNDLE_ROOT="${BUNDLE_ROOT:-$REPO_ROOT}"
BUDGET_FILE="${BUDGET_FILE:-$REPO_ROOT/tests/bundle_budget.txt}"

# Read budget from file (first non-comment line), or use env override.
if [[ -n "${BUDGET_BYTES:-}" ]]; then
  BUDGET="$BUDGET_BYTES"
elif [[ -f "$BUDGET_FILE" ]]; then
  BUDGET=$(grep -v '^#' "$BUDGET_FILE" | grep -v '^$' | head -1)
else
  echo "ERROR: no budget file at $BUDGET_FILE and BUDGET_BYTES not set" >&2
  exit 1
fi

# Measure shipped surface: public/ + views/ (the files the server actually serves).
TOTAL_BYTES=0
FILE_COUNT=0

for dir in public views; do
  if [[ -d "$BUNDLE_ROOT/$dir" ]]; then
    while IFS= read -r f; do
      sz=$(stat -c%s "$f" 2>/dev/null || echo 0)
      TOTAL_BYTES=$((TOTAL_BYTES + sz))
      FILE_COUNT=$((FILE_COUNT + 1))
    done < <(find "$BUNDLE_ROOT/$dir" -type f \
      ! -path '*/node_modules/*' \
      ! -path '*/.git/*' \
      ! -name '*.log')
  fi
done

echo "BUNDLE_SIZE bytes=$TOTAL_BYTES files=$FILE_COUNT"

if (( TOTAL_BYTES > BUDGET )); then
  echo "FAIL: bundle size $TOTAL_BYTES exceeds budget $BUDGET" >&2
  exit 1
fi

exit 0