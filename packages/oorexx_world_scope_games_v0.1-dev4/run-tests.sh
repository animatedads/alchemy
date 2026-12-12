#!/bin/sh
set -eu
: "${ALCHEMY_REPO_ROOT:?Set ALCHEMY_REPO_ROOT to the estate clone}"
core="$ALCHEMY_REPO_ROOT/packages/oorexx_game_core_v0.1-dev8"
designer="$ALCHEMY_REPO_ROOT/packages/oorexx_oodialog_designer_v0.32/src"
test -f "$core/GameCore.cls"
test -f "$core/WorldScope.cls"
export PATH="$core:$PATH"
export REXX_PATH="$PWD:$core"
rexx kingdom-test.rex
rexx realm-content-test.rex
rexx presenter-test.rex
rexx realm-scope-test.rex
test -f "$core/Persistence.cls"
sh realm-progress-test.sh
# Strict separate graphical integration gate: no fake Designer or renderer.
test -f "$designer/OodDesigner.cls"
test -f "$designer/OodGame.cls"
export REXX_PATH="$PWD:$core:$designer"
rexx design-test.rex
