#!/bin/sh
# Reproduce a pre-existing consumer failure, then compare ephemeral repaired source.
# This is evidence of a blocker, not an application release or source edit.
set -eu
: "${ALCHEMY_REPO_ROOT:?estate checkout required}"
APP="$ALCHEMY_REPO_ROOT/packages/notnotes_mini_approval_app_v0.1-dev18"
CLI="$ALCHEMY_REPO_ROOT/packages/oorexx_cli_ui_v0.1-dev13"
[ -f "$APP/tests/test_cli_ui_screen.rex" ] && [ -f "$APP/tests/test_tps_designer.rex" ] && [ -f "$CLI/VERSION" ]
[ "$(cat "$CLI/VERSION")" = "0.1-dev13" ]
command -v rexx >/dev/null
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT HUP INT TERM
mkdir "$WORK/app" "$WORK/app/tests"
cp -R "$APP/src" "$APP/vendor" "$WORK/app/"
cp "$APP/tests/test_cli_ui_screen.rex" "$APP/tests/test_tps_designer.rex" "$WORK/app/tests/"
mv "$WORK/app/vendor/cliui" "$WORK/original-cli"
cp -R "$WORK/original-cli" "$WORK/app/vendor/cliui"
cd "$WORK/app"
REXX_HOME=${REXX_HOME:-$(CDPATH= cd -- "$(dirname "$(readlink -f "$(command -v rexx)")")/.." && pwd)}
export REXX_PATH="$PWD:$PWD/src:$PWD/vendor/notnotes:$PWD/vendor/nosql:$PWD/vendor/cliui/rexx:$PWD/vendor/pdf/src:$PWD/vendor/spreadsheet:$PWD/vendor/instrumentation:$PWD/vendor/time/src:$PWD/vendor/connect:$REXX_HOME/share/ooRexx:$REXX_HOME/bin"
export LD_LIBRARY_PATH="$REXX_HOME/lib:$REXX_HOME/lib64"
export MININOTES_DB_BACKEND=file
replace_cli() {
  rm -rf "$WORK/app/vendor/cliui"
  cp -R "$1" "$WORK/app/vendor/cliui"
}
blocked_probe() {
  name=$1
  rc=0
  MININOTES_DB_ROOT="$WORK/$name" rexx tests/test_cli_ui_screen.rex >"$WORK/$name.log" 2>&1 || rc=$?
  [ "$rc" -ne 0 ] || { echo "FAIL expected known blocker absent: $name"; exit 1; }
  cat "$WORK/$name.log"
  grep -q 'Error 35 running .*MiniNotesApp.cls line 799' "$WORK/$name.log"
  grep -q 'Error 35.1:' "$WORK/$name.log"
  echo "BLOCKED unmodified $name: upstream MiniNotesApp.cls parse error rc=$rc"
}
blocked_probe original-vendor
replace_cli "$CLI"
blocked_probe dev13-vendor
echo 'PASS same pre-existing parse blocker with both UI versions'
# Exactly three known source escapes; never change accepted source or other app content.
python3 - <<'PY'
from pathlib import Path
import hashlib
p=Path('src/MiniNotesApp.cls')
data=p.read_bytes()
assert hashlib.sha1(b'blob '+str(len(data)).encode()+b'\0'+data).hexdigest() == '41ce8e206f8bd7f2a623c2564dfbedebf6ac4cbb'
lines=data.splitlines(keepends=True)
for index in (58,798,1206):
    assert lines[index].count(bytes([92,92])) == 1
    lines[index]=lines[index].replace(bytes([92,92]),bytes([92]),1)
p.write_bytes(b''.join(lines))
PY
probe() {
  label=$1; name=$2; file=$3
  rc=0
  MININOTES_DB_ROOT="$WORK/$label-$name" rexx "$file" >"$WORK/$label-$name.log" 2>&1 || rc=$?
  cat "$WORK/$label-$name.log"
  printf '%s\n' "$rc" >"$WORK/$label-$name.rc"
}
replace_cli "$WORK/original-cli"
probe syntax-only-original screen tests/test_cli_ui_screen.rex
probe syntax-only-original designer tests/test_tps_designer.rex
replace_cli "$CLI"
probe syntax-only-dev13 screen tests/test_cli_ui_screen.rex
probe syntax-only-dev13 designer tests/test_tps_designer.rex
for test in screen designer; do
  old=$(cat "$WORK/syntax-only-original-$test.rc")
  new=$(cat "$WORK/syntax-only-dev13-$test.rc")
  if [ "$old" -eq 0 ]; then
    [ "$new" -eq 0 ] || { echo "FAIL CLI UI regression: $test old=$old dev13=$new"; exit 1; }
    echo "PASS syntax-only corrected consumer $test: both vendors"
  else
    echo "BLOCKED syntax-only corrected consumer $test: original rc=$old dev13 rc=$new; no consumer acceptance asserted"
  fi
done
echo 'PASS diagnostic: upstream source defect reproduced; temporary differential evidence above'
