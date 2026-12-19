#!/bin/sh
set -eu
: "${ALCHEMY_REPO_ROOT:?accepted estate checkout required}"
core="$ALCHEMY_REPO_ROOT/packages/oorexx_game_core_v0.1-dev8"
designer="$ALCHEMY_REPO_ROOT/packages/oorexx_oodialog_designer_v0.59/src"
test -f "$core/WorldScope.cls"
test -f "$designer/OodComponents.cls"
ood3d="$ALCHEMY_REPO_ROOT/packages/oorexx_ood3d_v0.1.0-dev2/src"
test -f "$ood3d/ood3dScene.cls"
export REXX_PATH="$PWD/src:$ood3d:$PWD/plugins/worldscope:$designer:$core${REXX_PATH:+:$REXX_PATH}"
rexx tests/settings-test.rex
rexx tests/crate3d-test.rex
rexx tests/designer-test.rex plugins

rexx tests/play-session-test.rex
rexx tests/picking-test.rex
rexx tests/selection-test.rex
rexx tests/input-session-test.rex
rexx tests/inspection-test.rex
rexx tests/replay-test.rex
