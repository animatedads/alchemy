#!/bin/sh
# Exercise existing real consumer tests without editing either accepted package.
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
rm -rf "$WORK/app/vendor/cliui"
cp -R "$CLI" "$WORK/app/vendor/cliui"
cd "$WORK/app"
REXX_HOME=${REXX_HOME:-$(CDPATH= cd -- "$(dirname "$(readlink -f "$(command -v rexx)")")/.." && pwd)}
export REXX_PATH="$PWD:$PWD/src:$PWD/vendor/notnotes:$PWD/vendor/nosql:$PWD/vendor/cliui/rexx:$PWD/vendor/pdf/src:$PWD/vendor/spreadsheet:$PWD/vendor/instrumentation:$PWD/vendor/time/src:$PWD/vendor/connect:$REXX_HOME/share/ooRexx:$REXX_HOME/bin"
export LD_LIBRARY_PATH="$REXX_HOME/lib:$REXX_HOME/lib64"
export MININOTES_DB_BACKEND=file
MININOTES_DB_ROOT="$WORK/screen" rexx tests/test_cli_ui_screen.rex
MININOTES_DB_ROOT="$WORK/designer" rexx tests/test_tps_designer.rex
echo 'PASS isolated Mini NotNotes dev18 with accepted CLI UI dev13 (file-backend fixtures only)'
