#!/bin/sh
# Compare upstream tests without editing application/domain or persistence source.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
: "${ALCHEMY_REPO_ROOT:?estate checkout required}"
APP="$ALCHEMY_REPO_ROOT/packages/notnotes_mini_approval_app_v0.1-dev19"
[ -f "$APP/integration.json" ] && [ -f "$APP/tests/test_cli_ui_screen.rex" ] && [ -f "$APP/tests/test_tps_designer.rex" ]
python3 - "$APP/integration.json" <<'PY2'
import json,sys
with open(sys.argv[1]) as f:
    assert json.load(f)['package']['version']=='0.1-dev19'
PY2
REXX=$(command -v rexx)
REXX_HOME=${REXX_HOME:-$(CDPATH= cd -- "$(dirname "$(readlink -f "$REXX")")/.." && pwd)}
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT HUP INT TERM
mkdir "$WORK/app"
cp -R "$APP/src" "$APP/vendor" "$APP/tests" "$WORK/app/"
cd "$WORK/app"
export REXX_PATH="$PWD:$PWD/src:$PWD/vendor/notnotes:$PWD/vendor/nosql:$PWD/vendor/cliui/rexx:$PWD/vendor/pdf/src:$PWD/vendor/spreadsheet:$PWD/vendor/instrumentation:$PWD/vendor/time/src:$PWD/vendor/connect:$REXX_HOME/share/ooRexx:$REXX_HOME/bin"
export LD_LIBRARY_PATH="$REXX_HOME/lib:$REXX_HOME/lib64"
export MININOTES_DB_BACKEND=file
run_tests() {
  for name in test_cli_ui_screen test_tps_designer test_cli_projection test_bounded_cli_corpus; do
    echo "NotNotes dev19 $1 $name"
    MININOTES_DB_ROOT="$WORK/$1-$name" "$REXX" "tests/$name.rex"
  done
}
run_tests original
mv vendor/cliui "$WORK/original-cli"
cp -R "$ROOT" vendor/cliui
run_tests candidate
echo 'PASS unmodified NotNotes dev19 screen, designer, projection and bounded corpus both vendor versions; explicit file-backend fixture only'
