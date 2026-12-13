#!/bin/sh
set -eu
: "${ALCHEMY_REPO_ROOT:?accepted estate checkout required}"
core="$ALCHEMY_REPO_ROOT/packages/oorexx_game_core_v0.1-dev8"
designer="$ALCHEMY_REPO_ROOT/packages/oorexx_oodialog_designer_v0.59/src"
test -f "$core/WorldScope.cls"
test -f "$designer/OodComponents.cls"
export REXX_PATH="$PWD/plugins/worldscope:$designer:$core${REXX_PATH:+:$REXX_PATH}"
rexx tests/settings-test.rex
rexx tests/designer-test.rex plugins
