#!/usr/bin/env bash
# Usage: check-dco.sh <commit-range>, e.g. origin/main..HEAD
# Fails when a non-merge commit has no Signed-off-by trailer matching its author email.
set -euo pipefail

[ $# -eq 1 ] || { echo "usage: $0 <commit-range>" >&2; exit 1; }
status=0

for c in $(git rev-list --no-merges "$1"); do
  email=$(git log -1 --format=%ae "$c")
  if ! git log -1 --format=%B "$c" | grep -iqE "^Signed-off-by: .*<$email>[[:space:]]*$"; then
    echo "error: $(git log -1 --format='%h %s' "$c") has no Signed-off-by for $email. Fix: git commit --amend -s, or git rebase --signoff." >&2
    status=1
  fi
done

exit $status
