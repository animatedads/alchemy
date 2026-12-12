#!/usr/bin/env bash
set -euo pipefail
BASE=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
NOW=1800072000
output=$(CLOUD_ECONOMICS_STATE="$(mktemp -d)" "$BASE/tools/cloud-cost" forecast-backtest node-uk "$BASE/fixtures/forecast_walkforward.tsv" "$NOW")
grep -q 'STATUS QUALIFIED' <<< "$output"
grep -q 'CAPACITY_AUTHORITY NONE BUY_AUTHORITY NONE' <<< "$output"
if CLOUD_ECONOMICS_STATE="$(mktemp -d)" "$BASE/tools/cloud-cost" forecast-backtest node-uk "$BASE/fixtures/forecast_walkforward.tsv" invalid >/dev/null 2>&1; then
 echo 'FAIL invalid injected epoch was accepted' >&2; exit 1
fi
echo 'PASS CLI price backtest and no economic/purchase authority'
