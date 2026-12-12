#!/bin/sh
# Estate-native regression. Shell prepares fixture paths, ooRexx owns all logic.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
REXX=$(printenv REXX_BIN || echo rexx)
REPO=$(printenv REPO_ROOT || printf '%s' "$ROOT/../..")
CRYPTO_ROOT=$(printenv CRYPTO_ROOT || printf '%s' "$REPO/packages/oorexx_crypto_v0.8.6/src")
SITE_ROOT=$(printenv SITE_ROOT || printf '%s' "$REPO/packages/rasenfalcon_delivery_v0.4.5/website")
[ -f "$SITE_ROOT/content/site.json" ] || { echo 'NO_SITE_DEPENDENCY' >&2;exit 2; }
[ -f "$CRYPTO_ROOT/crypto.cls" ] || { echo 'NO_CRYPTO_DEPENDENCY' >&2;exit 2; }
BIN=$(dirname "$(command -v "$REXX")")
export REXX_PATH="$ROOT/native:$CRYPTO_ROOT:$BIN:$(printenv REXX_PATH || true)"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT HUP INT TERM
FIXTURE="$WORK/candidate.json"
"$REXX" "$ROOT/tests/make_fixture.rex" "$SITE_ROOT" "$FIXTURE"
"$REXX" "$ROOT/native/publisher_gate.rex" validate "$FIXTURE"
"$REXX" "$ROOT/tests/test_native_admission.rex" "$FIXTURE"
"$REXX" "$ROOT/tests/test_grid_service_contract.rex" "$FIXTURE"
"$REXX" "$ROOT/tests/test_native_pipeline.rex" "$FIXTURE" "$SITE_ROOT" "$WORK/private"
"$REXX" "$ROOT/native/publisher_stage.rex" production "$FIXTURE" "$SITE_ROOT" "$WORK/prod-stage" > "$WORK/denied.txt" && { echo 'FAIL production stage allowed'; exit 1; }
"$REXX" "$ROOT/native/publisher_preview.rex" production "$WORK/private.stage" "$SITE_ROOT" "$WORK/prod-preview" >> "$WORK/denied.txt" && { echo 'FAIL production preview allowed'; exit 1; }
grep -q 'USAGE:' "$WORK/denied.txt"
echo 'PASS all native publisher qualification on ooRexx'
