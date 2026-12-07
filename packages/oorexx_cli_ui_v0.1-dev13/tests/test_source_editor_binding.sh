#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
: "${ALCHEMY_REPO_ROOT:?Exact estate checkout required}"
SE="$ALCHEMY_REPO_ROOT/packages/oorexx_source_editor_v0.1-dev9"
AF="$ALCHEMY_REPO_ROOT/packages/oorexx_atomic_file_v0.1-dev1"
[ -f "$SE/src/SourceEditor.cls" ] && [ -f "$AF/native/Makefile" ] || { echo 'FAIL exact Source Editor/Atomic File closure absent' >&2; exit 2; }
python3 - "$SE/integration.json" <<'VERIFY'
import json, sys
with open(sys.argv[1]) as f:
    pkg = json.load(f)["package"]
assert pkg["name"] == "oorexx_source_editor" and pkg["version"] == "0.1-dev9"
VERIFY
REXX=$(command -v rexx) || exit 2
REXX_HOME=${REXX_HOME:-$(CDPATH= cd -- "$(dirname "$(readlink -f "$REXX")")/.." && pwd)}
[ -f "$REXX_HOME/include/oorexxapi.h" ] || { echo 'FAIL ooRexx headers absent' >&2; exit 2; }
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT HUP INT TERM
cp -R "$AF/native" "$WORK/native"
make -s -C "$WORK/native" clean
make -s -C "$WORK/native" OOREXX_ROOT="$REXX_HOME"
export LD_LIBRARY_PATH="$WORK/native:$REXX_HOME/lib:$REXX_HOME/lib64"
STD=
for dir in "$REXX_HOME/bin" "$REXX_HOME/share/ooRexx" "$REXX_HOME/lib/ooRexx"; do
  if [ -f "$dir/json.cls" ] && [ -f "$dir/rxregexp.cls" ]; then STD=$dir; break; fi
done
[ -n "$STD" ] || { echo 'FAIL selected runtime lacks standard classes' >&2; exit 2; }
export REXX_PATH="$ROOT/rexx:$SE/src:$AF/src:$AF/src/providers:$STD"
cd "$WORK"
"$REXX" "$ROOT/tests/test_source_editor_binding.rex" "$ROOT/rexx/CliUiCompletionPresentation.cls"
