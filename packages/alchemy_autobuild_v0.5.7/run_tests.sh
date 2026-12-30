#!/bin/sh
# Alchemy Autobuild v0.5.7 acceptance. Author: Claude (Opus 5.6), 2026-12-30. Architecture: Tom Dyer.
# This version's own tests, the installer's, and v0.5.6's queue tests run against this version.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=${ALCHEMY_REPO_ROOT:-$(cd "$HERE/../.." && pwd)}
export ALCHEMY_REPO_ROOT="$REPO"
V056="$REPO/packages/alchemy_autobuild_v0.5.6"
[ -f "$V056/alchemy_autobuild.py" ] || { echo "FAIL: v0.5.7 is built on v0.5.6, which is not in $REPO/packages" >&2; exit 2; }
export AUTOBUILD_UNDER_TEST="$HERE/alchemy_autobuild.py"
cd "$HERE"
python3 -W ignore::ResourceWarning -m unittest -v tests.test_one_runner tests.test_bootstrap
cd "$V056"
PYTHONDONTWRITEBYTECODE=1 python3 -W ignore::ResourceWarning -m unittest -v tests.test_parallel
