#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT"
: "${WIRE_CONFORMANCE_ROOT:?set WIRE_CONFORMANCE_ROOT to wire_ui_renderer_conformance_v0.4}"
: "${IMAP_SRC:?set IMAP_SRC to accepted oorexx_imap/src}"
REXX_BIN=${REXX_BIN:-$(command -v rexx)}
RXBIN=$(dirname "$(readlink -f "$REXX_BIN")")
export REXX_PATH="$ROOT/rexx:$RXBIN${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$ROOT/build${REXX_LIB:+:$REXX_LIB}${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
mkdir -p build
# The native ABI probe is required, never silently skipped.
if [ -z "${OOREXX_API_DIR:-}" ]; then
  for d in "$RXBIN/../include" /usr/local/include /usr/include /usr/include/oorexx /opt/oorexx/include; do
    if [ -f "$d/oorexxapi.h" ]; then OOREXX_API_DIR=$d; break; fi
  done
fi
: "${OOREXX_API_DIR:?ooRexx development headers required for native estate callback test}"
test -f "$OOREXX_API_DIR/oorexxapi.h"
${CC:-cc} -std=c11 -Wall -Wextra -Werror -fPIC -Iinclude -c src/wire_test_renderer.c -o build/wire_test_renderer.o
${CXX:-c++} -std=c++17 -Wall -Wextra -Werror -fPIC -shared -Iinclude -I"$OOREXX_API_DIR" -I"$OOREXX_API_DIR/platform/unix" tests/wire_estate_native_probe.cpp src/wire_rexx_event_bridge.cpp build/wire_test_renderer.o -o build/libwire_estate_native_probe.so
"$REXX_BIN" -v
"$REXX_BIN" tests/test_estate_view.rex "$WIRE_CONFORMANCE_ROOT/fixtures/canonical_input.json" "$ROOT/build/estate-transcript.json"
python3 "$WIRE_CONFORMANCE_ROOT/tools/compare_transcript.py" "$WIRE_CONFORMANCE_ROOT/fixtures/expected_transcript.json" "$ROOT/build/estate-transcript.json"
"$REXX_BIN" tests/test_estate_server.rex
"$REXX_BIN" tests/test_mailreader_roundtrip.rex
"$REXX_BIN" tests/test_ui_proxy.rex
"$REXX_BIN" tests/test_mailreader_imap_roundtrip.rex
python3 tests/test_event_context_dev42.py
python3 tests/test_definition_gate_dev42.py
