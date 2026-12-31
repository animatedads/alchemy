#!/bin/bash
# overlay.sh PACKAGE_FOLDER... -- an estate made of links to main, with your unpublished packages in it.  Prints its path.  Claude (Opus 5.6)
#   . env.sh first.   Use:  export REPO_ROOT=$(bash tools/overlay.sh /work/rexxos_x_v0.1-dev2)      Nothing is put into the real checkout.
set -euo pipefail; : "${BENCH:?. env.sh first}"; O=$BENCH/overlay; rm -rf "${O:?}"; mkdir -p "$O/packages"
for f in "$ALCHEMY_REPO_ROOT"/*; do [ "$(basename "$f")" = packages ] || ln -s "$f" "$O/"; done
for f in "$ALCHEMY_REPO_ROOT"/packages/*; do ln -s "$f" "$O/packages/"; done
for f in "$@"; do f=$(cd "$f" && pwd); ln -sfn "$f" "$O/packages/$(basename "$f")"; done; echo "$O"
