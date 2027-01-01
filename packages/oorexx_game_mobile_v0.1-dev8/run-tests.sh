#!/bin/sh
# The tests that need no screen.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).
set -eu
: "${ALCHEMY_REPO_ROOT:?accepted estate checkout required}"
P="$ALCHEMY_REPO_ROOT/packages"; D="$P/oorexx_oodialog_designer_v0.101"
base="$PWD/src:$PWD/examples:$PWD/tests:$P/oorexx_game_core_v0.1-dev8:$P/oorexx_ood3d_v0.1.0-dev2/src"
REXX_PATH="$base" rexx tests/apitest.rex
REXX_PATH="$base" rexx tests/gamestest.rex
REXX_PATH="$base" rexx tests/soundtest.rex
REXX_PATH="$base" rexx tests/musictest.rex
REXX_PATH="$PWD/tests/stub3d:$base" rexx tests/marble3d.rex "${TMPDIR:-/tmp}/marble3d.$$"
REXX_PATH="$D/src:$base:$D" rexx tests/designertest.rex plugins
for a in Starfall Doubles Hopper Marble; do REXX_PATH="$P/oorexx_android_v0.1-dev65/assets/rexx" rexx "$P/oorexx_android_v0.1-dev63/tools/rxa.rex" check "dist/$a.rxa"; done
