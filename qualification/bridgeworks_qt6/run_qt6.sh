#!/bin/sh
# Architecture: Tom Dyer. Qualification: ChatGPT GPT-6.2.
# Use the existing ooDialog Qt6 kit, no alternate renderer.
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
: "${ALCHEMY_REPO_ROOT:?absolute path to accepted Alchemy checkout}"
: "${OOD_QT6_KIT:?absolute path to ooDialog Linux kit v0.21}"
: "${BRIDGEWORKS_EVIDENCE:?absolute path to a new evidence directory}"
platform=${QT_PLATFORM:-offscreen}
case "$platform" in offscreen|xcb) ;; *) echo "Unsupported platform: $platform" >&2; exit 2;; esac
root="$ALCHEMY_REPO_ROOT/packages"
game="$root/oorexx_bridgeworks_v0.1-dev1"
kit="$OOD_QT6_KIT"
for f in "$kit/lib/liboodqt.so" "$kit/rexx/ooDialog.cls" "$kit/rexx/js.cls" "$kit/tools/oodqt_test.rex" "$kit/VERSIONS.txt" "$game/bridgeworks_design.rex"; do
    test -f "$f" || { echo "Missing $f" >&2; exit 2; }
done
test ! -e "$BRIDGEWORKS_EVIDENCE" || { echo "Evidence directory already exists" >&2; exit 2; }
mkdir -p "$BRIDGEWORKS_EVIDENCE/shots"
ev=$(CDPATH= cd -- "$BRIDGEWORKS_EVIDENCE" && pwd)
cp "$kit/VERSIONS.txt" "$ev/kit-versions.txt"
rexx -v > "$ev/interpreter.txt" 2>&1
export LD_LIBRARY_PATH="$kit/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
ldd "$kit/lib/liboodqt.so" > "$ev/renderer-ldd.txt"
if grep -q 'not found' "$ev/renderer-ldd.txt"; then cat "$ev/renderer-ldd.txt"; exit 2; fi
for d in oorexx_game_core_v0.1-dev5 oorexx_physics_world_v0.1-dev51/rexx oorexx_materials_v0.1-dev5/src oorexx_maths_v0.21/rexx oorexx_units_v0.1-dev4/rexx oorexx_oodialog_designer_v0.32/src; do
    test -d "$root/$d" || { echo "Missing $d" >&2; exit 2; }
done
export REXX_PATH="$game:$root/oorexx_game_core_v0.1-dev5:$root/oorexx_physics_world_v0.1-dev51/rexx:$root/oorexx_materials_v0.1-dev5/src:$root/oorexx_maths_v0.21/rexx:$root/oorexx_units_v0.1-dev4/rexx:$root/oorexx_oodialog_designer_v0.32/src:$kit/rexx:$kit/packages/oorexx_win_resources/src:$kit/packages/oorexx_logging_stream_target_v0.1/src:$kit/packages/oorexx_logging_v0.7/src${REXX_PATH:+:$REXX_PATH}"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT HUP INT TERM
# Generate exactly the accepted application, not a surrogate Qt dialog.
cd "$game"
rexx bridgeworks_design.rex "$work/Bridgeworks.rex" > "$ev/generation.txt" 2>&1
test -s "$work/Bridgeworks.rex"
cp "$work/Bridgeworks.rex" "$ev/Bridgeworks.rex"
# Two separate native processes: supported and unsupported bridges.
for case in supported unsupported; do
    cp "$work/Bridgeworks.rex" "$work/$case.rex"
    cp "$here/$case.steps" "$work/$case.steps"
    : > "$work/$case.expect"
    # The existing player treats IDCANCEL as normal when expected output matches.
    if rexx "$kit/tools/oodqt_test.rex" --platform "$platform" --shots "$ev/shots" "$work/$case.rex" > "$ev/$case.log" 2>&1; then
        cat "$ev/$case.log"
    else
        cat "$ev/$case.log" >&2
        exit 1
    fi
done
for shot in bridge_empty bridge_road bridge_truss bridge_passed bridge_edit bridge_unbraced bridge_failed; do
    test -s "$ev/shots/$shot.png" || { echo "Missing screenshot $shot" >&2; exit 1; }
done
echo "PASS native Bridgeworks: $platform; evidence $ev"
