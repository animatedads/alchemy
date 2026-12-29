#!/bin/sh
# Alchemy Autobuild v0.5.6 acceptance. Author: Claude (Fable 5.2), 2026-12-29. Architecture: Tom Dyer.
# v0.5.6's own tests, then v0.5.4's acceptance (which runs v0.5.2's, v0.5.1's and v0.5's) unchanged.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=${ALCHEMY_REPO_ROOT:-$(cd "$HERE/../.." && pwd)}
export ALCHEMY_REPO_ROOT="$REPO"
[ -f "$REPO/packages/alchemy_autobuild_v0.5.4/alchemy_autobuild.py" ] || {
  echo "FAIL: v0.5.6 is built on v0.5.4, and packages/alchemy_autobuild_v0.5.4 is not in $REPO" >&2
  exit 2
}
cd "$HERE"
python3 -m unittest -v tests.test_parallel tests.test_bootstrap
sh "$REPO/packages/alchemy_autobuild_v0.5.4/run_tests.sh"
