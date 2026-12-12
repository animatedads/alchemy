#!/usr/bin/env bash
set -euo pipefail
: "${ALCHEMY_REPO_ROOT:?Autobuild repository required}"
here=$(cd "$(dirname "$0")/.." && pwd)
provider="$ALCHEMY_REPO_ROOT/packages/notnotes_estate_service_v0.1-dev15"
for f in tests/process/run_process.sh tests/process/mi_client.rex tests/process/mi_controller.rex; do
  test -f "$provider/$f" || { echo "Missing accepted provider: $f" >&2; exit 2; }
done
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
cp -a "$provider/." "$stage/"
mv "$stage/tests/process/mi_client.rex" "$stage/tests/process/mi_client_original.rex"
cp "$here/tests/mi_client.rex" "$stage/tests/process/mi_client.rex"
export REXX_PATH="$here/src:$stage/src:$stage/tests:${REXX_PATH:-}"
# The provider owns the real Grid/MI/Queue Fabric bootstrap and cleanup.
# Do not replace its SecurityManager, role, zoning or persistence authority.
bash "$stage/tests/process/run_process.sh" | tee "$stage/estate.log"
for marker in INITECH_ESTATE_ALICE_READ_PAGE_PASS INITECH_ESTATE_BOB_DENIED_PASS INITECH_ESTATE_US_DENIED_PASS NOTNOTES_PROCESS_MI_QF_SERVICE_CAPTURE_PASS; do
  grep -Fxq "$marker" "$stage/estate.log" || { echo "Missing native witness: $marker" >&2; exit 3; }
done
echo INITECH_ESTATE_NATIVE_PROCESS_PASS
