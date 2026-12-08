#!/usr/bin/env bash
# branch_audit.sh -- report-only audit of branches (never deletes anything).
# Prints one line per branch:
#   STATUS <branch> age=<days> ahead=<n> behind=<n> -- <verdict>
# STATUS is one of: default, merged, stale, active.
# Stale threshold: no commit in BRANCH_AUDIT_DAYS days (default 21).
set -euo pipefail

DAYS="${BRANCH_AUDIT_DAYS:-21}"
REPO_DIR="${1:-$(pwd)}"

cd "$REPO_DIR"

# Resolve the default branch without assuming: prefer origin/HEAD, then main, then master.
DEFAULT=""
if ref=$(git symbolic-ref -q refs/remotes/origin/HEAD 2>/dev/null); then
  DEFAULT="${ref#refs/remotes/origin/}"
fi
if [ -z "$DEFAULT" ]; then
  if git rev-parse -q --verify refs/heads/main >/dev/null 2>&1; then
    DEFAULT="main"
  elif git rev-parse -q --verify refs/heads/master >/dev/null 2>&1; then
    DEFAULT="master"
  else
    echo "branch_audit: could not resolve default branch (tried main, master)" >&2
    exit 1
  fi
fi

# Collect candidate branches: remote-tracking first, fall back to local.
BRANCHES=""
if git for-each-ref --format='%(refname)' refs/remotes/origin 2>/dev/null | grep -qv 'origin/HEAD$'; then
  BRANCHES=$(git for-each-ref --format='%(refname:strip=3)' refs/remotes/origin | grep -v '^HEAD$' || true)
else
  BRANCHES=$(git for-each-ref --format='%(refname:strip=2)' refs/heads || true)
fi

[ -z "$BRANCHES" ] && { echo "branch_audit: no branches found"; exit 0; }

NOW=$(date +%s)
echo "$BRANCHES" | while IFS= read -r branch; do
  [ -z "$branch" ] && continue
  # Resolve the commit to audit (remote-tracking ref when present, else local).
  if git rev-parse -q --verify "refs/remotes/origin/$branch" >/dev/null 2>&1; then
    TIP="refs/remotes/origin/$branch"
  else
    TIP="refs/heads/$branch"
  fi
  # Age in days from the tip commit's committer date.
  TS=$(git log -1 --format=%ct "$TIP")
  AGE=$(( (NOW - TS) / 86400 ))

  if [ "$branch" = "$DEFAULT" ]; then
    AHEAD=0
    BEHIND=0
    VERDICT="default branch"
  else
    # ahead/behind relative to the default branch.
    COUNTS=$(git rev-list --left-right --count "$TIP...refs/heads/$DEFAULT" 2>/dev/null \
             || git rev-list --left-right --count "$TIP...$DEFAULT" 2>/dev/null \
             || echo "0 0")
    AHEAD=${COUNTS%% *}
    BEHIND=${COUNTS##* }
    if git merge-base --is-ancestor "$TIP" "$DEFAULT" 2>/dev/null; then
      VERDICT="merged into $DEFAULT"
      STATUS="merged"
    elif [ "$AGE" -ge "$DAYS" ]; then
      VERDICT="no commit in ${AGE}d (>= ${DAYS}d threshold)"
      STATUS="stale"
    else
      VERDICT="recent activity (${AGE}d old)"
      STATUS="active"
    fi
  fi
  echo "$STATUS $branch age=$AGE ahead=$AHEAD behind=$BEHIND -- $VERDICT"
done
