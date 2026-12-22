#!/usr/bin/env bash
# Self-test for the check scripts: good and bad fixtures, each must pass or fail as expected.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fails=0

# expect <pass|fail> <name> <command...>
expect() {
  want=$1 name=$2; shift 2
  if "$@" >"$tmp/out" 2>&1; then got=pass; else got=fail; fi
  if [ "$got" = "$want" ]; then echo "ok   $name"; else
    echo "FAIL $name (wanted $want, got $got)"; sed 's/^/     /' "$tmp/out"; fails=$((fails + 1))
  fi
}

# index checks: <script> <dir>; row format differs only by the template/README names
for kind in adr rfc; do
  s=$here/check-$kind-index.sh
  d=$tmp/$kind
  mkdir -p "$d"
  printf '# Index\n\n| ID | Title | Status |\n|---|---|---|\n' >"$d/README.md"
  expect pass "$kind: empty index" "$s" "$d"

  : >"$d/0001-first.md"
  expect fail "$kind: file missing from table" "$s" "$d"

  printf '| [0001](0001-first.md) | First | accepted |\n' >>"$d/README.md"
  expect pass "$kind: file listed" "$s" "$d"

  printf '| [0002](0002-gone.md) | Gone | accepted |\n' >>"$d/README.md"
  expect fail "$kind: row points at missing file" "$s" "$d"
done
: >"$tmp/rfc/0000-template.md"
sed -i.bak '/0002-gone/d' "$tmp/rfc/README.md"
expect pass "rfc: template is ignored" "$here/check-rfc-index.sh" "$tmp/rfc"

# DCO check in a throwaway repo
r=$tmp/repo
git init -q "$r"
cd "$r"
git config user.name Jane
git config user.email jane@example.com
git commit -q --allow-empty -m base
base=$(git rev-parse HEAD)
git commit -q --allow-empty -s -m signed
expect pass "dco: signed commit" "$here/check-dco.sh" "$base..HEAD"
git commit -q --allow-empty -m unsigned
expect fail "dco: unsigned commit" "$here/check-dco.sh" "$base..HEAD"
git reset -q --hard HEAD~1
git commit -q --allow-empty -m "Signed" -m "Signed-off-by: Other <other@example.com>"
expect fail "dco: sign-off by someone else" "$here/check-dco.sh" "$base..HEAD"
git reset -q --hard HEAD~1
git commit -q --allow-empty -m "Upper" -m "Signed-off-by: Jane <JANE@Example.com>"
expect pass "dco: email case ignored" "$here/check-dco.sh" "$base..HEAD"
expect fail "dco: no range given" "$here/check-dco.sh"

[ "$fails" -eq 0 ] && echo "all checks behave" || { echo "$fails failed"; exit 1; }
