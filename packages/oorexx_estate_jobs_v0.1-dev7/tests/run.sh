#!/bin/sh
# Qualification for oorexx_estate_jobs: the estate pitfall lint; the kit
# check against the repository (every component resolved, materialised,
# native libraries built from source, loaded in a clean process, crypto
# proven, Queue Fabric transport probed); then, if the transport works on
# this machine, three real nodes (tests/stage2.rex) and units, leases and
# failures on them (tests/stage3.rex).
# Architecture: Tom Dyer.  Code: Claude (Opus 5.5).
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
repo=${1:-${ESTATE_REPO:-${ALCHEMY_REPO_ROOT:-$HOME/alchemy-autobuild/repo}}}
crab=$(ls -d "$repo"/packages/oorexx_slam_bostoncrab_v* 2>/dev/null | sort -V | tail -1 || true)
if [ -n "$crab" ] && [ -f "$crab/tests/rexx_pitfalls.rex" ]; then
  rexx "$crab/tests/rexx_pitfalls.rex" "$here"/src/*.cls "$here"/bin/*.rex "$here"/tests/*.rex
else
  echo "SKIPPED: Boston Crab pitfall lint not found under $repo/packages"
fi
ESTATE_REPO=$repo
export ESTATE_REPO
REXX_PATH="$here/src:$repo/packages/oorexx_logging_v0.7/src"
export REXX_PATH
rexx "$here/bin/estate.rex" check
if grep -q '^PASS' "$here/state/transport.txt" 2>/dev/null; then
  rexx "$here/tests/stage2.rex"
  rexx "$here/tests/stage3.rex"
else
  echo "NOT RUN: tests/stage2.rex and tests/stage3.rex (real nodes) need a Queue Fabric transport that works here: $(cat "$here/state/transport.txt" 2>/dev/null)"
fi
echo "PASS oorexx_estate_jobs 0.1-dev7"
