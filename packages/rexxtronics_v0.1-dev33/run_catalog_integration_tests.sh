#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
UNITS_ROOT=${REXXTRONICS_UNITS_ROOT:-"$HERE/deps/oorexx_units_v0.1-dev4"}
MATHS_ROOT=${REXXTRONICS_MATHS_ROOT:-"$HERE/deps/oorexx_maths_v0.8"}
PHYSICS_ROOT=${REXXTRONICS_PHYSICS_ROOT:-"$HERE/deps/oorexx_physics_world_v0.1-dev16"}
PARTS_ROOT=${OOREXX_PARTS_ROOT:-}
MATERIALS_ROOT=${OOREXX_MATERIALS_ROOT:-}
MANUFACTURING_ROOT=${OOREXX_MANUFACTURING_ROOT:-}

[ -n "$PARTS_ROOT" ] && [ -f "$PARTS_ROOT/src/PartsCatalog.cls" ] || { echo "set OOREXX_PARTS_ROOT to Common Parts v0.1-dev10 root" >&2; exit 2; }
[ -n "$MATERIALS_ROOT" ] && [ -f "$MATERIALS_ROOT/src/MaterialsCatalog.cls" ] || { echo "set OOREXX_MATERIALS_ROOT to Materials v0.1-dev5 root" >&2; exit 2; }
[ -n "$MANUFACTURING_ROOT" ] && [ -f "$MANUFACTURING_ROOT/rexx/MachineDynamics.cls" ] || { echo "set OOREXX_MANUFACTURING_ROOT to Physical Manufacturing v0.1-dev2 root" >&2; exit 2; }

export REXX_PATH="$HERE/src:$PARTS_ROOT/src:$MATERIALS_ROOT/src:$MANUFACTURING_ROOT/rexx:$UNITS_ROOT/rexx:$MATHS_ROOT/rexx:$MATHS_ROOT/src:$PHYSICS_ROOT/rexx${REXX_PATH:+:$REXX_PATH}"
cd "$HERE/tests"
rexx test_parts_catalog_bridge.rex
rexx test_materials_conductor.rex
rexx test_materials_physics_projection.rex
rexx test_manufacturing_shared_identity.rex
rexx test_parts_dev7_projection.rex
rexx test_materials_dev4_resolution.rex
rexx test_catalog_motor_fail_closed.rex
rexx test_catalog_dc_motor_physics.rex
rexx test_physics_rotating_vibration_scope.rex
rexx test_catalog_laser_physics_photodiode.rex
