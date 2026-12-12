#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT"
REXX_BIN=${REXX_BIN:-$(command -v rexx)}
RXBIN=$(dirname "$(readlink -f "$REXX_BIN")")
if [ -z "${OOREXX_API_DIR:-}" ]; then
 for d in "$RXBIN/../include" /usr/local/include /usr/include /usr/include/oorexx /opt/oorexx/include; do
  if [ -f "$d/oorexxapi.h" ]; then OOREXX_API_DIR=$d; break; fi
 done
fi
: "${OOREXX_API_DIR:?ooRexx development headers required}"
export REXX_PATH="$ROOT/rexx:$RXBIN${REXX_PATH:+:$REXX_PATH}"
mkdir -p build/app-headless build/app-gtk
CC=${CC:-cc}; CXX=${CXX:-c++}
$CC -std=c11 -Wall -Wextra -Werror -fPIC -Iinclude -c src/wire_ui_loader.c -o build/app-headless/loader.o
$CC -std=c11 -Wall -Wextra -Werror -fPIC -Iinclude -c src/wire_test_renderer.c -o build/app-headless/renderer.o
$CXX -std=c++17 -Wall -Wextra -Werror -fPIC -shared -Iinclude -I"$OOREXX_API_DIR" -I"$OOREXX_API_DIR/platform/unix" src/wire_application_host.cpp src/wire_rexx_event_bridge.cpp build/app-headless/loader.o build/app-headless/renderer.o -o build/app-headless/libwire_application_host.so
for format in xml wire; do
 LD_LIBRARY_PATH="$ROOT/build/app-headless${REXX_LIB:+:$REXX_LIB}${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" "$REXX_BIN" examples/mailreader/run.rex "examples/mailreader/mailreader.$format" headless-test
done
if pkg-config --exists gtk4; then
 $CC -std=c11 -Wall -Wextra -Werror -fPIC -DWIRE_WITH_GTK4 -Iinclude $(pkg-config --cflags gtk4) -c src/wire_gtk4_renderer.c -o build/app-gtk/renderer.o
 $CXX -std=c++17 -Wall -Wextra -Werror -fPIC -shared -DWIRE_NATIVE_GTK4 -Iinclude -I"$OOREXX_API_DIR" -I"$OOREXX_API_DIR/platform/unix" src/wire_application_host.cpp src/wire_rexx_event_bridge.cpp build/app-headless/loader.o build/app-gtk/renderer.o $(pkg-config --libs gtk4) -o build/app-gtk/libwire_application_host.so
 echo 'PASS GTK4 ooRexx application host compilation and link'
else
 if [ "${WIRE_REQUIRE_GTK4:-0}" = 1 ]; then echo 'FAIL: GTK4 development files required'; exit 1; fi
 echo 'SKIP GTK4 application host link: development files unavailable'
fi
