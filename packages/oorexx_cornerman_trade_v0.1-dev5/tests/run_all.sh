#!/bin/sh
# sh tests/run_all.sh          for Autobuild: lists of seven chapters, so the four books take seconds
# sh tests/run_all.sh whole    before a version is sent: the whole lists
# One set of books for both tests: the door class by itself, then the plugin in a process of its own with the real core.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01.
set -eu
here=$(cd "$(dirname "$0")/.." && pwd); w=$(mktemp -d); trap 'rm -rf "$w"' EXIT; cd "$here"
T="${TARIFF_PKG:-$ALCHEMY_REPO_ROOT/packages/oorexx_trade_tariff_v0.1-dev6}"
TRADE_TARIFF_BOOK="${TRADE_TARIFF_BOOK:-$w/tariff}"; export TRADE_TARIFF_BOOK
if [ "${1:-}" != whole ]; then
  mkdir -p "$w/little"; cp -R "$T/src" "$T/tools" "$w/little/"; rexx "$T/tools/little.rex" "$T/data" "$w/little/data" 02 04 61 68 72 85 87
  TRADE_SHORT=1; export TRADE_SHORT
  T="$w/little"; TARIFF_PKG="$T"; export TARIFF_PKG; REXX_PATH="$T/src:$REXX_PATH"; export REXX_PATH
fi
rexx "$T/tools/make_book.rex" UK EU US AU
rexx tests/unit_trade.rex
sh tests/run_core.sh "$w/core"
