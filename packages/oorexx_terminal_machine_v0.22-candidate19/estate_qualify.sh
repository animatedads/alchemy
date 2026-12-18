#!/usr/bin/env bash
set -euo pipefail
: "${ALCHEMY_REPO_ROOT:?Autobuild repository root required}"
export ALCHEMY_OBJECTS_SRC="$ALCHEMY_REPO_ROOT/packages/alchemy_objects_v0.8/src"
export CRYPTO_SRC="$ALCHEMY_REPO_ROOT/packages/oorexx_crypto_v0.1/src"
export JOURNAL_POINTED_STATE_SRC="$ALCHEMY_REPO_ROOT/packages/oorexx_journal_pointed_state_v0.1/src"
for d in "$ALCHEMY_OBJECTS_SRC" "$CRYPTO_SRC" "$JOURNAL_POINTED_STATE_SRC"; do test -d "$d" || { echo "Missing dependency: $d" >&2; exit 2; }; done
cd "$(dirname "$0")"
sha256sum -c MANIFEST.sha256
"${REXX:-rexx}" -v
bash run_tests.sh
