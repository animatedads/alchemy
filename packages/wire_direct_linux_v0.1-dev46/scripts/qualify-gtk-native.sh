#!/bin/sh
# Run on a real display or Xvfb with a window manager, e.g.
# xvfb-run -a -s "-screen 0 1920x1080x24" sh scripts/qualify-gtk-native.sh
# Both processes MUST share one session bus; never use an isolated bus per host.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT"
if [ "${1:-}" != "--same-bus" ]; then
  exec dbus-run-session -- sh "$0" --same-bus
fi
pkg-config --exists gtk4
: "${DISPLAY:?native display or Xvfb required}"
WIRE_REQUIRE_GTK4=1 sh scripts/build.sh
test -x build/test_gtk_native
logs=$(mktemp -d "$ROOT/build/gtk-native.XXXXXX")
printf 'Native qualification logs: %s\n' "$logs"
first=
cleanup() {
  if [ -n "$first" ]; then
    touch "$logs/release"
    kill "$first" 2>/dev/null || true
    wait "$first" 2>/dev/null || true
  fi
}
trap cleanup EXIT HUP INT TERM
./build/test_gtk_native examples/mailreader/mailreader.xml "$logs/release" >"$logs/first.log" 2>&1 &
first=$!
i=0
until grep -q '^READY ' "$logs/first.log"; do
  if ! kill -0 "$first" 2>/dev/null || [ "$i" -ge 30 ]; then cat "$logs/first.log"; exit 1; fi
  i=$((i+1)); sleep 1
done
timeout 30 ./build/test_gtk_native examples/mailreader/mailreader.wire >"$logs/second.log" 2>&1 || { cat "$logs/second.log"; exit 1; }
kill -0 "$first"
touch "$logs/release"
wait "$first"
first=
cat "$logs/first.log" "$logs/second.log"
echo 'PASS XML and .wire MailReader on one D-Bus session; concurrent hosts, normal viewport, final stable selection'
