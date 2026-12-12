#!/bin/sh
set -eu
HERE=$(cd "$(dirname "$0")/.." && pwd)
REPO=${ALCHEMY_REPO_ROOT:-$(cd "$HERE/../../.." && pwd)}
P="$REPO/packages"
[ -d "$P/oorexx_semantic_source_store/src" ] || { echo "missing SSC base source dependency" >&2; exit 2; }
[ -d "$P/oorexx_deployment_v0.1-dev5/src" ] || { echo "missing Deployment dependency" >&2; exit 2; }
command -v rexx >/dev/null 2>&1 || { echo "native ooRexx unavailable" >&2; exit 2; }
REXX_PATH="$HERE/src:$P/oorexx_semantic_source_store/src:$P/oorexx_deployment_v0.1-dev5/src:${REXX_PATH:-}"
export REXX_PATH
rexx -v | head -3
rexx "$HERE/tests/test_native.rex"
