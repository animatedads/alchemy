#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT"
case "${1:-xml}" in xml|wire) format=${1:-xml};; *) echo 'Usage: sh scripts/run-mailreader.sh [xml|wire]' >&2; exit 2;; esac
REXX_BIN=${REXX_BIN:-$(command -v rexx)}
RXBIN=$(dirname "$(readlink -f "$REXX_BIN")")
test -f build/app-gtk/libwire_application_host.so || { echo 'Run scripts/qualify-application-host.sh with GTK4 development files first' >&2; exit 1; }
export LD_LIBRARY_PATH="$ROOT/build/app-gtk${REXX_LIB:+:$REXX_LIB}${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export REXX_PATH="$ROOT/rexx:$RXBIN${REXX_PATH:+:$REXX_PATH}"
exec "$REXX_BIN" examples/mailreader/run.rex "examples/mailreader/mailreader.$format" gtk4
