# estate_env.sh -- sourced by door.sh and tests/run_tests.sh: REXX_PATH and LD_LIBRARY_PATH from the
# estate packages.  The caller sets ROOT (this package's folder) first.
# Architecture: Tom Dyer.  Code: Claude (Opus 5.5) for oorexx_freecoder_rosetta, 18-24 Dec 2026;
# cut down for the door by Claude (Opus 5.6), 1 Jan 2027.
# PACKAGES: the folder holding the estate packages (default: Tom's Autobuild repo).
PACKAGES="${PACKAGES:-${ALCHEMY_PACKAGES:-$HOME/alchemy-autobuild/repo/packages}}"
export PACKAGES
REXX="${REXX:-rexx}"
paths=(
  "$ROOT/src"
  "$PACKAGES/oorexx_plan42_harvest_v0.1-dev1/src"
  "$PACKAGES/oorexx_logging_v0.7/src"
  "$PACKAGES/oorexx_crypto_v0.8.6/src"
  "$PACKAGES/runtime_reference_v0.4/src"
  "$PACKAGES/oorexx_foreign_runtime_v0.22.6/rexx"
  "$(cd "$(dirname "$(command -v "$REXX")")" && pwd)"
)
REXX_PATH="$(IFS=:; echo "${paths[*]}")"
export REXX_PATH
LD_LIBRARY_PATH="$PACKAGES/oorexx_foreign_runtime_v0.22.6/build:$PACKAGES/oorexx_crypto_v0.8.6/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
# rexx must load its own library and not another build's that stands in the caller's path
REXX_LIB_DIR="$(cd "$(dirname "$(readlink -f "$(command -v "$REXX")")")/.." && pwd)"
for d in "$REXX_LIB_DIR/lib64" "$REXX_LIB_DIR/lib"; do
  if compgen -G "$d/librexx.so*" > /dev/null; then LD_LIBRARY_PATH="$d:$LD_LIBRARY_PATH"; fi
done
export LD_LIBRARY_PATH
