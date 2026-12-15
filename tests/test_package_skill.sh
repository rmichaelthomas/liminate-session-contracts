#!/bin/sh
# Tests for scripts/package-skill.sh: the zip holds the whole skill, and the
# helper works from the unpacked copy alone.
set -eu

REPO="$(cd "$(dirname "$0")/.." && pwd)"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
fail=0
check() { if [ "$1" = "$2" ]; then printf 'ok: %s\n' "$3"; else printf 'FAIL: %s (got [%s] want [%s])\n' "$3" "$1" "$2"; fail=1; fi; }

zip=$(sh "$REPO/scripts/package-skill.sh" 2>/dev/null | head -1)
[ -f "$zip" ] && a=1 || a=0
check "$a" 1 "builds the zip"

list=$(unzip -Z1 "$zip")
for f in SKILL.md helper/contract_lifecycle.py references/session_pack.json \
         references/session_contract_template.limn references/save-procedure.md \
         hooks/contract-session-init.sh docs/TRUST-BOUNDARY.md examples/research_contract.limn; do
  printf '%s\n' "$list" | grep -qx "liminate-session-contracts/$f" && b=1 || b=0
  check "$b" 1 "contains $f"
done
printf '%s\n' "$list" | grep -q '__pycache__\|^liminate-session-contracts/tests/\|benchmarks/\|docs/superpowers' && c=1 || c=0
check "$c" 0 "leaves out tests, benchmarks, caches and design notes"

unzip -q "$zip" -d "$TMP/unpacked"
p=$(HOME="$TMP" python3 "$TMP/unpacked/liminate-session-contracts/helper/contract_lifecycle.py" path --session-id pkg-test)
[ "$p" = "$TMP/.liminate/contracts/pkg-test.limn" ] && d=1 || d=0
check "$d" 1 "the unpacked helper resolves the contract path"

exit "$fail"
