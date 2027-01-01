#!/bin/sh
# One book for both tests: the door class by itself, then the plugin in a process of its own with the real core.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01.
set -eu
here=$(cd "$(dirname "$0")/.." && pwd); w=$(mktemp -d); trap 'rm -rf "$w"' EXIT; cd "$here"
T="${TARIFF_PKG:-$ALCHEMY_REPO_ROOT/packages/oorexx_trade_tariff_v0.1-dev2}"
TRADE_TARIFF_BOOK="${TRADE_TARIFF_BOOK:-$w/tariff}"; export TRADE_TARIFF_BOOK
rexx "$T/tools/make_book.rex"
rexx tests/unit_trade.rex
sh tests/run_core.sh "$w/core"
