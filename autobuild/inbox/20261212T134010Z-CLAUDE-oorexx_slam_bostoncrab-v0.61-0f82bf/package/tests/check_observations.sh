#!/bin/sh
# check_observations.sh - concept objects and reader~readObservations (v0.40):
# compile, then run tests/check_observations.rex on the package folder.
# Architecture: Tom Dyer. Code: Claude (Opus 5.5).
cd "$(dirname "$0")/.."
: "${ALCHEMY_REPO_ROOT:?set ALCHEMY_REPO_ROOT to your animatedads/alchemy checkout}"; export ALCHEMY_REPO_ROOT
. wordnet/env.sh
rexx compile.rex . > /dev/null || exit 1
rexx tests/check_observations.rex . wordnet/wn_map.words
