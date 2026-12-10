#!/usr/bin/env bash
# Host qualification only. No deployment or activation.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export REXX_PATH="$ROOT/src:$(dirname "$(command -v rexx)")${REXX_PATH:+:$REXX_PATH}"
cd "$work"
rexx "$ROOT/tests/test_latest_value.rex"
rexx "$ROOT/tests/mi_native_bootstrap.rex" "$ROOT/tests/test_journal_compaction_distributed.rex MI"
rexx "$ROOT/tests/mi_native_bootstrap.rex" "$ROOT/tests/test_journal_compaction_edges.rex $work/edges"
echo 'PASS dev9 offline checkpoint and latest-value state'
