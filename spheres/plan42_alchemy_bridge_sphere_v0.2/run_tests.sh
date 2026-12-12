#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
grep -q "r13938" PLAN42_BRIDGE.md
grep -q "NOT RUN" PLAN42_BRIDGE.md
grep -q "CODELET:DEFINE" PLAN42_BRIDGE.md
echo "PASS Plan42 bridge knowledge sphere describes evidence and non-claims"
