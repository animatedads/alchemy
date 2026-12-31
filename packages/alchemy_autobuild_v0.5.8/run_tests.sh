#!/bin/sh
# Alchemy Autobuild v0.5.8 acceptance. Author: Claude (Fable 5.2), 2026-12-31. Architecture: Tom Dyer.
# This version's own tests and the installer's; then v0.5.7's runner tests and v0.5.6's queue tests, run against this version.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=${ALCHEMY_REPO_ROOT:-$(cd "$HERE/../.." && pwd)}
export ALCHEMY_REPO_ROOT="$REPO"
for v in 0.5.7 0.5.6; do
  [ -f "$REPO/packages/alchemy_autobuild_v$v/alchemy_autobuild.py" ] || {
    echo "FAIL: v0.5.8 is built on v$v, which is not in $REPO/packages" >&2; exit 2; }
done
export AUTOBUILD_UNDER_TEST="$HERE/alchemy_autobuild.py"
export PYTHONDONTWRITEBYTECODE=1
cd "$HERE"
python3 -W ignore::ResourceWarning -m unittest -v tests.test_mend tests.test_bootstrap
cd "$REPO/packages/alchemy_autobuild_v0.5.7"
python3 -W ignore::ResourceWarning -m unittest -v tests.test_one_runner
cd "$REPO/packages/alchemy_autobuild_v0.5.6"
python3 -W ignore::ResourceWarning -m unittest -v tests.test_parallel
