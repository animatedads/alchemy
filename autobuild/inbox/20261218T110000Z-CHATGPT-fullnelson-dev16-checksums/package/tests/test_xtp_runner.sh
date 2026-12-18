#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
emu="$root/packages/rexxos_grid_emulator_v0.1-dev22/bin"
mkdir -p "$emu"
cat > "$emu/grid-emulator" <<'STUB'
#!/bin/sh
set -eu
[ "${GRID_QF_CARRIER:-}" = xtp-udp ] || exit 1
printf '%s\n' 'AUDIT labelled items on MIs outside their label zones: 0' \
  'AUDIT SPLIT: commits at an epoch older than one already committed: 0' \
  'AUDIT PLATFORMS: refused: 0; MIs up without a declaration: 0' \
  'XTP over UDP' 'PLATFORM LOCAL SLOTS 4/4' > "$GRID_EVENTS"
if [ "${STUB_FAIL:-}" = yes ]; then
  echo synthetic-secret >> "$GRID_EVENTS"
fi
STUB
REPO_ROOT="$root" NELSON_EVIDENCE_DIR="$root/evidence" sh grid/run_xtp_estate.sh
for name in split failover fvey_xtp; do
  [ -f "$root/evidence/$name.events" ]
done
sh grid/verify_xtp_evidence.sh "$root/evidence"
printf '%s\n' tampered >> "$root/evidence/split.events"
if sh grid/verify_xtp_evidence.sh "$root/evidence" >/dev/null 2>&1; then
  echo 'FAIL: modified evidence accepted' >&2
  exit 1
fi
if REPO_ROOT="$root" NELSON_EVIDENCE_DIR="$root/evidence" sh grid/run_xtp_estate.sh >/dev/null 2>&1; then
  echo 'FAIL: existing evidence directory accepted' >&2
  exit 1
fi
if REPO_ROOT="$root" STUB_FAIL=yes NELSON_EVIDENCE_DIR="$root/failure" sh grid/run_xtp_estate.sh >"$root/output" 2>&1; then
  echo 'FAIL: secret marker accepted' >&2
  exit 1
fi
[ -f "$root/failure/split.events" ]
[ ! -e "$root/failure/SHA256SUMS" ]
if sh grid/verify_xtp_evidence.sh "$root/failure" >/dev/null 2>&1; then
  echo 'FAIL: incomplete evidence accepted' >&2
  exit 1
fi
if grep -Fq synthetic-secret "$root/output"; then
  echo 'FAIL: marker printed' >&2
  exit 1
fi
echo 'NELSON XTP RUNNER CONTRACT PASS'
