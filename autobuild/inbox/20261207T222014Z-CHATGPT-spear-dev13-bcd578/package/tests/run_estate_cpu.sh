#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
# Use unique private roots; retain journals for test inspection, never replay.
mkdir -p work
root=$(mktemp -d "$PWD/work/cpu-reference.XXXXXX")
mkdir -m 700 "$root/cpu" "$root/placement"
LD_LIBRARY_PATH="$PWD/native:${LD_LIBRARY_PATH:-}" rexx tests/estate_cpu_test.rex "$root"
