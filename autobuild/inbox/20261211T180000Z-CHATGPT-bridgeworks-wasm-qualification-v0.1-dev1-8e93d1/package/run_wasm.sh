#!/bin/sh
# Architecture Tom Dyer; qualification ChatGPT GPT-6.2.
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
root=${ALCHEMY_REPO_ROOT:?Autobuild estate checkout required}/packages
game="$root/oorexx_bridgeworks_v0.1-dev1"
# Only preinstalled, estate-managed dependencies; do not fetch from the network.
wasm=${OOD_WASM_ROOT:-}
if [ -z "$wasm" ]; then
  for candidate in "$ALCHEMY_REPO_ROOT/../oorexx/oodialog-wasm" "$ALCHEMY_REPO_ROOT/../../oorexx/oodialog-wasm" "$HOME/oorexx/oodialog-wasm" "$HOME/oodialog-wasm"; do
    if [ -f "$candidate/tools/oodtest.py" ] && [ -f "$candidate/site/serve.mjs" ]; then wasm=$candidate; break; fi
  done
fi
test -n "$wasm" || { echo "BLOCKED: set OOD_WASM_ROOT to the existing ooDialog/WASM v0.37.0 checkout with ooRexx/WASM 0.2.5 web distribution" >&2; exit 2; }
test -f "$wasm/tools/oodtest.py"
test -f "$wasm/site/serve.mjs"
grep -Fq 'v0.37.0' "$wasm/README.md" || { echo "Wrong ooDialog/WASM release" >&2; exit 2; }
py=${OOD_WASM_PYTHON:-python3}
"$py" -c 'import playwright.sync_api'
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT HUP INT TERM
mkdir -p "$work/port" "$work/files" "$here/evidence"
cp -r "$wasm/tools" "$wasm/site" "$wasm/dist" "$work/port/"
# Stage the accepted source files unmodified in one browser filesystem directory.
export REXX_PATH="$game"
for d in oorexx_game_core_v0.1-dev5 oorexx_physics_world_v0.1-dev51/rexx oorexx_materials_v0.1-dev5/src oorexx_maths_v0.21/rexx oorexx_units_v0.1-dev4/rexx oorexx_oodialog_designer_v0.32/src; do
  test -d "$root/$d"
  REXX_PATH="$REXX_PATH:$root/$d"
  for f in "$root/$d/"*.cls; do
    test -f "$f" || continue
    dest="$work/files/$(basename "$f")"
    if [ -f "$dest" ]; then cmp "$f" "$dest"; else cp "$f" "$dest"; fi
  done
done
export REXX_PATH
cp "$game/Bridgeworks.cls" "$work/files/"
rexx -v
node --version
git -C "$wasm" rev-parse HEAD
(cd "$game" && rexx bridgeworks_design.rex "$work/Bridgeworks.rex")
test -s "$work/Bridgeworks.rex"
# Exercise the exact generated application; no replacement physics or canvas.
for case in supported unsupported; do
  cp "$work/Bridgeworks.rex" "$work/$case.rex"
  cp "$here/$case.steps" "$work/$case.steps"
  : > "$work/$case.expect"
  "$py" "$work/port/tools/oodtest.py" --shots --tree "$work/files" "$work/$case.rex"
done
for shot in bridge_empty bridge_road bridge_truss bridge_passed bridge_edit bridge_unbraced bridge_failed; do
  png="$work/port/shots/$shot.png"
  test -s "$png"
  "$py" -c 'import sys; from pathlib import Path; assert Path(sys.argv[1]).read_bytes()[:8] == bytes.fromhex("89504e470d0a1a0a")' "$png"
  cp "$png" "$here/evidence/$shot.png"
  sha256sum "$here/evidence/$shot.png"
  echo "PNG_BASE64_BEGIN $shot"
  base64 "$png"
  echo "PNG_BASE64_END $shot"
done
echo "PASS: seven real ooDialog/WASM browser screenshots and both bridge outcomes"
