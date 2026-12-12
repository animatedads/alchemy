#!/usr/bin/env bash
set -euo pipefail
: "${ALCHEMY_REPO_ROOT:?Autobuild Git root required}"
here=$(cd "$(dirname "$0")/../.." && pwd)
export NOTNOTES_DEMO_ROOT="$here"
export GRID_REXX="$(command -v rexx)"
: "${GRID_REXX:?ooRexx native interpreter required}"
WORK="$(mktemp -d)"
export NOTNOTES_FIXTURE_ROOT="$WORK"
export MININOTES_DB_BACKEND=file
export MININOTES_DB_ROOT="$WORK/store"
cleanup() {
  # Only test-owned MI PIDs under this unique workspace, never global rexx.
  for pidfile in "$WORK"/grid/*.log.pid; do
    [ -f "$pidfile" ] || continue
    read -r pid < "$pidfile" || continue
    if [[ "$pid" =~ ^[0-9]+$ ]] && (( pid > 1 )); then
      kill -TERM "$pid" 2>/dev/null || true
    fi
  done
  rm -rf -- "$WORK"
}
trap cleanup EXIT
cd "$here"
rc=0
rexx tests/process/mi_controller.rex || rc=$?
for name in MI-NOTES MI-ALICE MI-BOB MI-US; do
  file="$WORK/grid/$name.1.log"
  if [ -f "$file" ]; then
    echo "--- $name (MI process stdout) ---"
    cat "$file"
  fi
done
[ "$rc" -eq 0 ] || exit "$rc"
grep -Fq 'NOTNOTES_PROCESS_RESIDENT_NATIVE_READY' "$WORK/grid/MI-NOTES.1.log"
grep -Fq 'NOTNOTES_PROCESS_ALICE_READ PASS' "$WORK/grid/MI-ALICE.1.log"
grep -Fq 'NOTNOTES_PROCESS_PRINCIPAL_SPOOF_DENIED PASS' "$WORK/grid/MI-ALICE.1.log"
grep -Fq 'NOTNOTES_PROCESS_MUTATION_DENIED PASS' "$WORK/grid/MI-ALICE.1.log"
grep -Fq 'NOTNOTES_PROCESS_BOB_DENIED PASS' "$WORK/grid/MI-BOB.1.log"
grep -Fq 'NOTNOTES_PROCESS_US_DENIED PASS' "$WORK/grid/MI-US.1.log"
echo 'NOTNOTES_PROCESS_MI_QF_SERVICE_CAPTURE_PASS'
