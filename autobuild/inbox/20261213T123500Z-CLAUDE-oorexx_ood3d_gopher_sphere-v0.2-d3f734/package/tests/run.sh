#!/bin/sh
# ood3d sphere: activation test through LLM Gopher.
# Architecture: Tom Dyer. Author: Claude (Opus 5.5), 2026-12-13.
# Use: GOPHER=/path/to/gopher SPHERE_ZIP=/path/to/packaged-sphere.zip sh tests/run.sh
set -eu
: "${GOPHER:?set GOPHER to the LLM Gopher v0.21-dev1+ launcher}"
: "${SPHERE_ZIP:?set SPHERE_ZIP to the packaged ood3d sphere}"
TMP=${TMPDIR:-/tmp}/ood3d-sphere-test.$$
ENVROOT="$TMP/env"
mkdir -p "$TMP"
trap 'rm -rf "$TMP"' EXIT HUP INT TERM

"$GOPHER" sphere resolve ood3d --override "$SPHERE_ZIP" > "$TMP/resolve.json"
grep -q '"sphere": "ood3d"' "$TMP/resolve.json"

"$GOPHER" sphere load ood3d --override "$SPHERE_ZIP" --env "$ENVROOT" > "$TMP/load.json"
export LLM_GOPHER_ENV="$ENVROOT"

"$GOPHER" --profile ood3d context ood3d --full > "$TMP/context.json"
for id in ops.ood3d.start ref.ood3d.commands ref.ood3d.rexx-api ref.ood3d.hosts ops.ood3d.scope ops.ood3d.build-and-test
do
  grep -q "$id" "$TMP/context.json"
done

"$GOPHER" --profile ood3d search pointer-events --sphere ood3d > "$TMP/hosts.json"
grep -q 'ref.ood3d.hosts' "$TMP/hosts.json"

"$GOPHER" --profile ood3d search REQ-00011313 --sphere ood3d > "$TMP/rule.json"
grep -q 'ops.ood3d.scope' "$TMP/rule.json"

"$GOPHER" --profile ood3d search column-major --sphere ood3d > "$TMP/cols.json"
grep -q 'ref.ood3d.commands' "$TMP/cols.json"

"$GOPHER" --profile ood3d search mapToGlobal --sphere ood3d > "$TMP/qt.json"
grep -q 'ref.ood3d.hosts' "$TMP/qt.json"

echo 'PASS OOD3D GOPHER SPHERE v0.2'
