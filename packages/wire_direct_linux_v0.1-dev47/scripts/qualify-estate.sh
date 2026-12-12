#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT"
: "${WIRE_CONFORMANCE_ROOT:?set WIRE_CONFORMANCE_ROOT to wire_ui_renderer_conformance_v0.4}"
: "${IMAP_SRC:?set IMAP_SRC to accepted oorexx_imap/src}"
: "${WIRE_SERVER_SRC:?set WIRE_SERVER_SRC to accepted Wire UI server source}"
: "${ALCHEMY_OBJECTS_SRC:?set ALCHEMY_OBJECTS_SRC to accepted Alchemy Objects source}"
: "${CRYPTO_SRC:?set CRYPTO_SRC to accepted Crypto source}"
for dir in "$WIRE_CONFORMANCE_ROOT" "$WIRE_SERVER_SRC" "$ALCHEMY_OBJECTS_SRC" "$CRYPTO_SRC" "$IMAP_SRC"; do
  test -d "$dir" || { echo "FAIL: missing dependency directory $dir"; exit 1; }
  printf 'Estate dependency: %s\n' "$dir"
done
REXX_BIN=${REXX_BIN:-$(command -v rexx)}
RXBIN=$(dirname "$(readlink -f "$REXX_BIN")")
export REXX_PATH="$ROOT/rexx:$WIRE_SERVER_SRC:$ALCHEMY_OBJECTS_SRC:$CRYPTO_SRC:$IMAP_SRC:$RXBIN${REXX_PATH:+:$REXX_PATH}"
BACKEND=${WIRE_TEST_BACKEND:-headless}
export WIRE_TEST_BACKEND="$BACKEND"
case "$BACKEND" in
 headless) PROBE=build; ;;
 gtk4) PROBE=build/gtk; pkg-config --exists gtk4 || { echo 'FAIL: GTK4 development files required'; exit 1; }; ;;
 *) echo "Unknown WIRE_TEST_BACKEND=$BACKEND"; exit 1;;
esac
export LD_LIBRARY_PATH="$ROOT/$PROBE${REXX_LIB:+:$REXX_LIB}${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
mkdir -p "$PROBE"
# The native ABI probe is required, never silently skipped.
if [ -z "${OOREXX_API_DIR:-}" ]; then
  for d in "$RXBIN/../include" /usr/local/include /usr/include /usr/include/oorexx /opt/oorexx/include; do
    if [ -f "$d/oorexxapi.h" ]; then OOREXX_API_DIR=$d; break; fi
  done
fi
: "${OOREXX_API_DIR:?ooRexx development headers required for native estate callback test}"
test -f "$OOREXX_API_DIR/oorexxapi.h"
# Compile the real GTK probe during managed headless qualification too.
# Compilation never substitutes for the separate GTK display execution.
if [ "$BACKEND" = gtk4 ] || [ "${WIRE_REQUIRE_GTK4:-0}" = 1 ]; then
  pkg-config --exists gtk4 || { echo 'FAIL: GTK4 development files required'; exit 1; }
  mkdir -p build/gtk
  ${CC:-cc} -std=c11 -Wall -Wextra -Werror -fPIC -DWIRE_WITH_GTK4 -Iinclude $(pkg-config --cflags gtk4) -c src/wire_gtk4_renderer.c -o build/gtk/renderer.o
  ${CXX:-c++} -std=c++17 -Wall -Wextra -Werror -fPIC -shared -DWIRE_NATIVE_GTK4 -Iinclude -I"$OOREXX_API_DIR" -I"$OOREXX_API_DIR/platform/unix" $(pkg-config --cflags gtk4) tests/wire_estate_native_probe.cpp src/wire_rexx_event_bridge.cpp build/gtk/renderer.o $(pkg-config --libs gtk4) -o build/gtk/libwire_estate_native_probe.so
  echo "PASS GTK estate probe compilation and link"
fi
if [ "$BACKEND" = headless ]; then
  ${CC:-cc} -std=c11 -Wall -Wextra -Werror -fPIC -Iinclude -c src/wire_test_renderer.c -o "$PROBE/renderer.o"
  ${CXX:-c++} -std=c++17 -Wall -Wextra -Werror -fPIC -shared -Iinclude -I"$OOREXX_API_DIR" -I"$OOREXX_API_DIR/platform/unix" tests/wire_estate_native_probe.cpp src/wire_rexx_event_bridge.cpp "$PROBE/renderer.o" -o "$PROBE/libwire_estate_native_probe.so"
fi
echo "Estate callback backend=$BACKEND"
"$REXX_BIN" -v
"$REXX_BIN" tests/test_estate_view.rex "$WIRE_CONFORMANCE_ROOT/fixtures/canonical_input.json" "$ROOT/$PROBE/estate-transcript.json"
python3 "$WIRE_CONFORMANCE_ROOT/tools/compare_transcript.py" "$WIRE_CONFORMANCE_ROOT/fixtures/expected_transcript.json" "$ROOT/$PROBE/estate-transcript.json"
"$REXX_BIN" tests/test_estate_server.rex
"$REXX_BIN" tests/test_mailreader_roundtrip.rex
"$REXX_BIN" tests/test_ui_proxy.rex
"$REXX_BIN" tests/test_event_detail_dev45.rex
"$REXX_BIN" tests/test_builder_runtime_dev47.rex
"$REXX_BIN" tests/test_mailreader_imap_roundtrip.rex
python3 tests/test_event_context_dev42.py
python3 tests/test_definition_gate_dev42.py
