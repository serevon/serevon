#!/usr/bin/env bash
# Fails when docs/rfc/README.md's table and the NNNN-*.md files disagree.
set -euo pipefail

dir=${1:-docs/rfc}
readme=$dir/README.md
[ -f "$readme" ] || { echo "error: $readme not found" >&2; exit 1; }
status=0

for f in "$dir"/[0-9][0-9][0-9][0-9]-*.md; do
  [ -e "$f" ] || continue
  name=$(basename "$f")
  [ "$name" = 0000-template.md ] && continue
  grep -E '^\|' "$readme" | grep -qF "($name)" || {
    echo "error: $name is missing from the table in $readme" >&2; status=1; }
done

# shortcut: links with parentheses in the file name are unsupported, never used here.
for name in $(grep -E '^\|' "$readme" | grep -oE '\]\([0-9]{4}-[^)]*\.md\)' | sed -E 's/^\]\((.*)\)$/\1/'); do
  [ -f "$dir/$name" ] || { echo "error: $readme links to $name, which does not exist" >&2; status=1; }
done

exit $status
