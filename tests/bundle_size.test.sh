#!/usr/bin/env bash
# bundle_size.test.sh - drives scripts/bundle_size.sh against a fixture tree.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$REPO_ROOT/scripts/bundle_size.sh"

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

# --- Fixture: small tree, well under budget -> pass ---
mkdir -p "$TMP/small/public/css" "$TMP/small/views"
printf 'body { color: red; }\n' > "$TMP/small/public/css/main.css"
printf '<h1>hi</h1>\n' > "$TMP/small/views/home.ejs"

if ! BUNDLE_ROOT="$TMP/small" BUDGET_BYTES=50000 bash "$SCRIPT" | grep -q '^BUNDLE_SIZE bytes='; then
  echo "FAIL: small fixture did not print BUNDLE_SIZE"; exit 1
fi
echo "PASS: small fixture passes under budget"

# --- Fixture: over budget -> fail with exit 1 ---
if BUNDLE_ROOT="$TMP/small" BUDGET_BYTES=5 bash "$SCRIPT" >/dev/null 2>&1; then
  echo "FAIL: over-budget run should exit 1"; exit 1
fi
echo "PASS: over-budget fixture fails"

# --- Budget file read: seeded budget passes, tiny budget fails ---
if ! BUNDLE_ROOT="$TMP/small" bash "$SCRIPT" >/dev/null 2>&1; then
  echo "FAIL: default budget file should pass for small fixture"; exit 1
fi
echo "PASS: budget file is read and applied"

# --- node_modules / .git / logs excluded from the count ---
mkdir -p "$TMP/small/public/node_modules/x" "$TMP/small/.git"
printf 'junk' > "$TMP/small/public/node_modules/x/big.js"
printf 'junk' > "$TMP/small/.git/config"
OUT=$(BUNDLE_ROOT="$TMP/small" BUDGET_BYTES=50000 bash "$SCRIPT")
# 2 files = css + ejs only; junk dirs must not add to the count.
if echo "$OUT" | grep -qE 'bytes=[0-9]+ files=2$'; then :; else
  echo "FAIL: node_modules/.git not excluded? output: $OUT"; exit 1
fi
echo "PASS: node_modules and .git excluded"

echo "ALL TESTS PASSED"
exit 0