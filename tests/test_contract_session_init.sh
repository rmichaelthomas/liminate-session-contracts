#!/bin/sh
# Tests for hooks/contract-session-init.sh
set -eu

HOOK="$(cd "$(dirname "$0")/.." && pwd)/hooks/contract-session-init.sh"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
export HOME="$TMP"          # sandbox the contracts dir
fail=0
check() { if [ "$1" = "$2" ]; then printf 'ok: %s\n' "$3"; else printf 'FAIL: %s (got [%s] want [%s])\n' "$3" "$1" "$2"; fail=1; fi; }

# Case A: session_id present
out=$(printf '%s' '{"session_id":"abc123-def","hook_event_name":"SessionStart"}' | sh "$HOOK")
printf '%s\n' "$out" | grep -q '"additionalContext"' && a=1 || a=0
check "$a" 1 "emits additionalContext when session_id present"
printf '%s\n' "$out" | grep -q 'abc123-def' && b=1 || b=0
check "$b" 1 "additionalContext mentions the session_id"
REPO="$(cd "$(dirname "$0")/.." && pwd)"
printf '%s\n' "$out" | grep -qF "$REPO/helper/contract_lifecycle.py" && b2=1 || b2=0
check "$b2" 1 "additionalContext names the helper by its absolute path"
printf '%s\n' "$out" | grep -qF "$REPO/references/" && b3=1 || b3=0
check "$b3" 1 "additionalContext names the references directory"
[ -f "$REPO/helper/contract_lifecycle.py" ] && b4=1 || b4=0
check "$b4" 1 "the named helper exists"
[ -d "$TMP/.liminate/contracts" ] && c=1 || c=0
check "$c" 1 "creates the contracts directory (via the helper)"
[ -f "$TMP/.liminate/contracts/abc123-def.limn" ] && d=1 || d=0
check "$d" 0 "does NOT create the contract file (trust model)"

# Case B: session_id absent
out2=$(printf '%s' '{"hook_event_name":"SessionStart"}' | sh "$HOOK")
[ -z "$out2" ] && e=1 || e=0
check "$e" 1 "emits no output when session_id absent"

# Case C: session_id contains path escape — must be silently rejected
out3=$(printf '%s' '{"session_id":"../escape","hook_event_name":"SessionStart"}' | sh "$HOOK")
[ -z "$out3" ] && f=1 || f=0
check "$f" 1 "emits no output when session_id would escape contracts dir"

# Case D: escaping session_id must not even create the contracts dir (guard precedes mkdir)
TMP2=$(mktemp -d)
trap 'rm -rf "$TMP" "$TMP2"' EXIT
out4=$(HOME="$TMP2" sh "$HOOK" <<EOF
{"session_id":"../escape2","hook_event_name":"SessionStart"}
EOF
)
[ -z "$out4" ] && g=1 || g=0
check "$g" 1 "escape-id emits no output (fresh HOME)"
[ ! -d "$TMP2/.liminate/contracts" ] && h=1 || h=0
check "$h" 1 "escape-id does NOT create contracts dir (guard precedes helper)"

exit "$fail"
