#!/usr/bin/env bash
# Native dev13: mail through the real ooRexx Computer front and IntentionService, against a fake mailbox on 127.0.0.1.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 17 Dec 2026.
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
T=$(mktemp -d)
cleanup() { [[ -n ${srv:-} ]] && kill "$srv" 2>/dev/null; rm -rf -- "$T"; }
trap cleanup EXIT
export HOME="$T" XDG_CONFIG_HOME="$T/config"
rexx=${REXX_BIN:-rexx}
run() { "$rexx" "$root/Computer" "$*"; }
quiet() { set +e; out=$(run "$@" 2>&1); rc=$?; set -e; }
mkdir -p "$T/config/scotty-computer"
python3 "$root/tests/fake_mailbox.py" "$T/port" "$T/server.log" CODEX-PC & srv=$!
for i in $(seq 50); do [[ -s $T/port ]] && break; sleep 0.1; done
printf 'secret-codex-token\n' > "$T/tok"; chmod 600 "$T/tok"
printf 'url=http://127.0.0.1:%s/mcp\nprincipal=CODEX-PC\ntoken_file=%s\n' "$(cat "$T/port")" "$T/tok" > "$T/config/scotty-computer/mailbox.conf"

quiet 'check my mailbox'
[[ $rc == 0 && $out == *'MAILBOX CODEX-PC: 1 unread'* && $out == *REQ-00000101* ]] || { echo "$out"; exit 1; }
quiet 'show request REQ-00000101'
[[ $rc == 0 && $out == *'Please run toolcheck.'* ]] || { echo "$out"; exit 1; }
printf 'toolcheck PASS\n' > "$T/report.txt"
quiet "reply to REQ-00000101 with file $T/report.txt subject \"toolcheck: PASS\""
[[ $rc == 0 && $out == *'REPLIED REQ-'* && $out == *'IDENTITY CODEX-PC (confirmed by the server)'* ]] || { echo "$out"; exit 1; }
quiet 'mailbox whoami'
[[ $rc == 0 && $out == *'principal=CODEX-PC'* && $out != *secret-codex-token* ]] || { echo "$out"; exit 1; }
quiet 'help'
[[ $out == *'Computer check my mailbox'* ]] || { echo "$out"; exit 1; }
grep -q '"tool": "project.request.reply"' "$T/server.log"
echo 'PASS native dev13 mail'
