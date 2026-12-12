#!/usr/bin/env bash
# test_mi_agent.sh REXX_BIN ROOT - newshell_llm v0.1-dev12: an agent's proposals on an MI.
# nsh-agent runs with the MI profile and no PATH, as it will inside an MI. Reading
# works; a plan step that would start a program fails with the MI's reason; a
# protected call the MI's policy denies is refused. Architecture: Tom Dyer.
# Coding: Claude (Opus 5.5). No network.
set -u
REXX_BIN="$1"; ROOT="$2"
B="$ROOT/build/mi_agent"; rm -rf "$B"; mkdir -p "$B/ws" "$B/state"
printf '#!/bin/sh\necho hello\n' > "$B/ws/x.sh"; chmod +x "$B/ws/x.sh"
cat > "$B/mi.policy" <<P
allow grid-peer JobBoard submit *
allow grid-peer Workspace run:./* $B/ws
deny * * * *
P
cat > "$B/agent.conf" <<C
principal grid-peer
state $B/state
policy $B/mi.policy
provide mi Mi
provide ws Workspace $B/ws
provide fs FileSystem $B/ws
C
fails=0
step() {  # step NAME WANT-EXIT WANT-TEXT CODE...
  name="$1"; want="$2"; text="$3"; shift 3
  printf '%s\n' "$@" > "$B/p.rex"
  out=$(env PATH=/nonexistent NEWSHELL_PROFILE=MI REXX_PATH="${MI_REXX_PATH:-$REXX_PATH}" LD_LIBRARY_PATH="${MI_LD_PATH:-$LD_LIBRARY_PATH}" "$REXX_BIN" "$ROOT/bin/nsh-agent.rex" --config "$B/agent.conf" run "$B/p.rex" 2>"$B/err"); got=$?
  if [ "$got" = "$want" ] && printf '%s' "$out" | grep -q -- "$text"; then echo "ok   MI agent: $name (exit $got)"
  else echo "FAILED: MI agent: $name (exit $got, want $want, text '$text')"; printf '%s\n' "$out" | sed 's/^/   /' | tail -8; tail -5 "$B/err" | sed 's/^/   err: /'; fails=$((fails+1)); fi
}
step 'the MI and its mounts' 0 'profile' 'say mi~asTable' 'return mi~storage~mounts'
step 'listening sockets from /proc' 0 'port' 'return mi~net~listening'
step 'processes from /proc' 0 'comm' 'return mi~computer~processes'
step 'a plan step that starts a program fails with the reason' 1 'MI profile' \
     "plan = jobs~plan('one step')" "s = plan~step('x'); s~does(ws, 'run', .Array~of('./x.sh')); s~passIf('exitIs', 0)" 'return jobs~submit(plan)'
step 'a protected call the policy denies is refused' 2 'REFUSED' "return fs~create('new.txt')"
[ -e "$B/ws/new.txt" ] && { echo "FAILED: MI agent: the denied create made a file"; fails=$((fails+1)); }
grep -q 'MI REFUSED program x.sh' "${NEWSHELL_LOG:-/dev/null}" && echo "ok   MI agent: the refusal is in the NewShell log" \
  || { echo "FAILED: MI agent: no 'MI REFUSED program x.sh' in ${NEWSHELL_LOG:-no log}"; fails=$((fails+1)); }
[ "$fails" = 0 ] || exit 85
echo "TEST_MI_AGENT: ALL OK"
