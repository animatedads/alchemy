#!/bin/sh
set -eu
cd "$(dirname "$0")"
root="${ALCHEMY_REPO_ROOT:?set ALCHEMY_REPO_ROOT to estate checkout}/packages"
for d in oorexx_game_core_v0.1-dev6 oorexx_physics_world_v0.1-dev51/rexx oorexx_materials_v0.1-dev5/src oorexx_maths_v0.21/rexx oorexx_units_v0.1-dev4/rexx oorexx_oodialog_designer_v0.32/src; do
  test -d "$root/$d" || { echo "Missing dependency $d" >&2; exit 2; }
done
export REXX_PATH="$PWD:$root/oorexx_game_core_v0.1-dev6:$root/oorexx_physics_world_v0.1-dev51/rexx:$root/oorexx_materials_v0.1-dev5/src:$root/oorexx_maths_v0.21/rexx:$root/oorexx_units_v0.1-dev4/rexx:$root/oorexx_oodialog_designer_v0.32/src${REXX_PATH:+:$REXX_PATH}"
command -v rexx
rexx test.rex
rexx test_design.rex

rexx test_modes.rex
