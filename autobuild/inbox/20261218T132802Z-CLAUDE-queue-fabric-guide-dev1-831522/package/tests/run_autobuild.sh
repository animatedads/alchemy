#!/usr/bin/env bash
# run_autobuild.sh -- qualifies the Queue Fabric guide: its files (SHA256SUMS), then every example (run_examples.sh).
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 18 Dec 2026.
set -euo pipefail
PKG="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PKG"
sha256sum -c --quiet SHA256SUMS && echo "QF-GUIDE SHA256SUMS ok"
exec bash "$PKG/run_examples.sh"
