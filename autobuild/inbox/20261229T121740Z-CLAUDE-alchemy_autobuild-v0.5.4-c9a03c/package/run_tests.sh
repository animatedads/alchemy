#!/bin/sh
# Alchemy Autobuild v0.5.4 acceptance. Author: Claude (Opus 5.6), 2026-12-29. Architecture: Tom Dyer.
# v0.5.4's own tests, then v0.5.2's acceptance (which runs v0.5.1's and v0.5's) unchanged.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=${ALCHEMY_REPO_ROOT:-$(cd "$HERE/../.." && pwd)}
export ALCHEMY_REPO_ROOT="$REPO"
cd "$HERE"
python3 -m unittest -v tests.test_queue
sh "$REPO/packages/alchemy_autobuild_v0.5.2/run_tests.sh"
