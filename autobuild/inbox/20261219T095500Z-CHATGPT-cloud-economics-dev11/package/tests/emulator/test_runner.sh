#!/usr/bin/env bash
# Unit-test the evidence wrapper only. This does not qualify the estate grid.
set -euo pipefail
BASE=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/grid/bin"
touch "$tmp/grid/bin/grid-emulator.rex"
cat > "$tmp/grid/bin/grid-emulator" <<'STUB'
#!/usr/bin/env bash
case ${RUNNER_CASE:?} in
  missing) exit 0 ;;
  failed) echo 'GRID SCENARIO FAIL'; exit 3 ;;
  incomplete) echo 'GRID SCENARIO PASS'; exit 0 ;;
  complete)
    sed -n 's/^EXPECT /EXPECT ok      /p' "$1"
    echo 'GRID SCENARIO PASS'
    ;;
esac
STUB
chmod +x "$tmp/grid/bin/grid-emulator"
export REPO_ROOT="$tmp" GRID_EMULATOR_ROOT="$tmp/grid" REXX_BIN=/bin/true
export GRID_EVIDENCE_LOG="$tmp/evidence"
for RUNNER_CASE in missing failed incomplete; do
  export RUNNER_CASE
  if bash "$BASE/tests/emulator/run_emulator.sh" > "$tmp/output" 2>&1; then
    echo "FAIL accepted $RUNNER_CASE" >&2; exit 1
  fi
done
export RUNNER_CASE=complete
bash "$BASE/tests/emulator/run_emulator.sh" > "$tmp/output" 2>&1
grep -Fxq 'GRID SCENARIO PASS' "$GRID_EVIDENCE_LOG"
echo 'PASS grid evidence wrapper unit tests (no estate execution)'
