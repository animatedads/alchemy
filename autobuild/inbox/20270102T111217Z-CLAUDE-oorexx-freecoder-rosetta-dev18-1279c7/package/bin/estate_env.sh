# estate_env.sh -- sourced by run.sh, credit.sh and tests/run_tests.sh: REXX_PATH and LD_LIBRARY_PATH
# from the estate packages.  The caller sets ROOT (this package's folder) first.
# Architecture: Tom Dyer.  Code: Claude (Opus 5.5), free-coder chat, 18 Dec 2026 (in run.sh);
# moved here for dev9, 24 Dec 2026.
# PACKAGES: the folder holding the estate packages (default: Tom's Autobuild repo).
PACKAGES="${PACKAGES:-${ALCHEMY_PACKAGES:-$HOME/alchemy-autobuild/repo/packages}}"
export PACKAGES
REXX="${REXX:-rexx}"
REXX_BIN_DIR="$(cd "$(dirname "$(command -v "$REXX")")" && pwd)"
paths=(
  "$ROOT/src"
  "$PACKAGES/oorexx_plan42_harvest_v0.1-dev1/src"
  "$PACKAGES/oorexx_logging_v0.7/src"
  "$PACKAGES/oorexx_crypto_v0.8.6/src"
  "$PACKAGES/runtime_reference_v0.4/src"
  "$PACKAGES/oorexx_foreign_runtime_v0.22.6/rexx"
  "$PACKAGES/oorexx_ai_provider_anthropic_v0.5/src"
  "$PACKAGES/oorexx_ai_provider_openai_compat_v0.6/src"
  "$PACKAGES/oorexx_ai_access_v0.6/src"
  "$PACKAGES/oorexx_secret_broker_v0.2/src"
  "$PACKAGES/alchemy_objects_v0.8/src"
  "$REXX_BIN_DIR"
)
REXX_PATH="$(IFS=:; echo "${paths[*]}")"
export REXX_PATH
# Foreign Runtime native library and crypto's OpenSSL bridges, as oorexx_crypto_v0.8.6's own
# integration.json sets them. Without this the provider cannot load (rc 98) and hashing silently
# falls back to native ooRexx, which Tom's standing rule allows only as a fallover (dev4 fix).
LD_LIBRARY_PATH="$PACKAGES/oorexx_foreign_runtime_v0.22.6/build:$PACKAGES/oorexx_crypto_v0.8.6/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
# rexx must load its own library and not another build's that stands in the caller's path
REXX_LIB_DIR="$(cd "$(dirname "$(readlink -f "$(command -v "$REXX")")")/.." && pwd)"
for d in "$REXX_LIB_DIR/lib64" "$REXX_LIB_DIR/lib"; do
  if compgen -G "$d/librexx.so*" > /dev/null; then LD_LIBRARY_PATH="$d:$LD_LIBRARY_PATH"; fi
done
export LD_LIBRARY_PATH
