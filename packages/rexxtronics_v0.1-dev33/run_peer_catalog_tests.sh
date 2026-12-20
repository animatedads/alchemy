#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PARTS_ROOT=${OOREXX_PARTS_ROOT:-}
MATERIALS_ROOT=${OOREXX_MATERIALS_ROOT:-}
MANUFACTURING_ROOT=${OOREXX_MANUFACTURING_ROOT:-}
UNITS_ROOT=${REXXTRONICS_UNITS_ROOT:-"$HERE/deps/oorexx_units_v0.1-dev4"}
MATHS_ROOT=${REXXTRONICS_MATHS_ROOT:-"$HERE/deps/oorexx_maths_v0.8"}
PHYSICS_ROOT=${REXXTRONICS_PHYSICS_ROOT:-"$HERE/deps/oorexx_physics_world_v0.1-dev16"}

[ -n "$PARTS_ROOT" ] && [ -f "$PARTS_ROOT/src/PartsCatalog.cls" ] || { echo "set OOREXX_PARTS_ROOT to Common Parts v0.1-dev10" >&2; exit 2; }
[ -n "$MATERIALS_ROOT" ] && [ -f "$MATERIALS_ROOT/src/MaterialsCatalog.cls" ] || { echo "set OOREXX_MATERIALS_ROOT to Materials v0.1-dev5" >&2; exit 2; }
[ -n "$MANUFACTURING_ROOT" ] && [ -f "$MANUFACTURING_ROOT/rexx/MachineDynamics.cls" ] || { echo "set OOREXX_MANUFACTURING_ROOT to Physical Manufacturing v0.1-dev2" >&2; exit 2; }

printf '%s\n' '== Materials v0.1-dev5 =='
(cd "$MATERIALS_ROOT" && REXX_PATH="$UNITS_ROOT/rexx${REXX_PATH:+:$REXX_PATH}" sh ./run_tests.sh)

# Common Parts dev10's supplied run_tests currently cannot complete unchanged.
# Known upstream boundaries in the supplied archive include metricBolt using g
# before construction, an older material-token assertion in
# test_manufacturing_boundary, invalid '::attribute ... get set' syntax in
# ManufacturedPartProjection.cls, an older metricBolt call shape in
# test_grok_dev5_extension, and a representative-family POISSON_RATIO request
# absent from the selected steel material under ooRexx 5.3.0 r13196. Do not
# patch the peer here; run only independent surfaces that do not cross them.
printf '%s\n' '== Common Parts v0.1-dev10 focused unaffected surfaces =='
export REXX_PATH="$PARTS_ROOT/src:$MATERIALS_ROOT/src:$HERE/src:$UNITS_ROOT/rexx:$MATHS_ROOT/rexx:$MATHS_ROOT/src:$PHYSICS_ROOT/rexx${REXX_PATH:+:$REXX_PATH}"
for t in \
  test_rexxtronics_factory.rex \
  test_units_sanity.rex \
  test_motion_manufacturing.rex \
  test_assemblies.rex \
  test_rugby_ball.rex \
  test_dev8_merge_coverage.rex \
  test_laser_parts.rex; do
  rexx "$PARTS_ROOT/tests/$t"
done

printf '%s\n' '== Physical Manufacturing v0.1-dev2 =='
export REXX_PATH="$MANUFACTURING_ROOT/rexx:$REXX_PATH"
for t in "$MANUFACTURING_ROOT"/tests/*.rex; do rexx "$t"; done
