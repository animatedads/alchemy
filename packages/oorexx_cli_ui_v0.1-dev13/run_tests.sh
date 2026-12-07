#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
CC=${CC:-cc}
command -v rexx >/dev/null || { echo "FAIL: ooRexx required" >&2; exit 2; }
BUILD=${CLIUI_BUILD_DIR:-$(mktemp -d)}
if [ -z "${CLIUI_BUILD_DIR:-}" ]; then trap 'rm -rf "$BUILD"' EXIT HUP INT TERM; fi
export REXX_PATH="$ROOT/rexx${REXX_PATH:+:$REXX_PATH}"
"$CC" -std=c11 -Wall -Wextra -Werror -I"$ROOT/include" "$ROOT/src/cliui_ansi.c" "$ROOT/src/cliui_posix.c" "$ROOT/tests/test_ansi.c" -o "$BUILD/test_ansi"
"$BUILD/test_ansi"
"$CC" -std=c11 -Wall -Wextra -Werror -I"$ROOT/include" "$ROOT/src/cliui_ansi.c" "$ROOT/tests/test_io.c" -o "$BUILD/test_io"
"$BUILD/test_io"
echo 'PASS native ANSI host-neutral I/O and key decoding'
python3 "$ROOT/tests/test_contract.py"
python3 "$ROOT/tests/test_rexx_shapes.py"
for name in document editor semantic editor_projection editor_controller mailreader list_detail_action prompt action_map form_screen bounded_renderer region_isolation completion_presentation; do
  rexx "$ROOT/tests/test_$name.rex"
done
rexx "$ROOT/examples/editor/editor.rex" "$ROOT/examples/editor/sample.rex"
