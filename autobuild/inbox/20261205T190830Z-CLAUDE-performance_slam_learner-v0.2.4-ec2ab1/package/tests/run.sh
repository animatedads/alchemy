#!/bin/sh
# run.sh [REPO_ROOT] - qualification for performance_slam_learner 0.2.4.
# Architecture: Tom Dyer.  Code: Claude (Opus 5.5).
# Runs in a scratch copy (the Learner writes work/ under its root).
# Needs ooRexx with Josep Maria Blasco's python.cls and a Python holding
# numpy, opencv, mediapipe and pocketsphinx: ORX_PYTHON, else the
# Learner's venv (~/.venvs/slam_learner, made by setup.sh). Without that
# Python the bridge suites are SKIPPED and only the pitfall lint runs.
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
repo=${1:-${ALCHEMY_REPO_ROOT:-$here/../..}}
crab=$(ls -d "$repo"/packages/oorexx_slam_bostoncrab_v* 2>/dev/null | sort -V | tail -1 || true)
if [ -n "$crab" ] && [ -f "$crab/tests/rexx_pitfalls.rex" ]; then
  rexx "$crab/tests/rexx_pitfalls.rex" "$here"/src/*.cls "$here"/bin/*.rex "$here"/tests/*.rex "$here"/tests/*.cls
else
  echo "SKIPPED: Boston Crab pitfall lint not found under $repo/packages"
fi
if [ -z "${ORX_PYTHON:-}" ] && [ -x "$HOME/.venvs/slam_learner/bin/python" ]; then
  ORX_PYTHON=$HOME/.venvs/slam_learner/bin/python; export ORX_PYTHON
fi
export GLOG_minloglevel=2 TF_CPP_MIN_LOG_LEVEL=3
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp -r "$here" "$work/pkg"
rm -rf "$work/pkg/work" "$work/pkg/libraries"
export REXX_PATH="$work/pkg/src:$work/pkg/vendor:$work/pkg/tests${REXX_PATH:+:$REXX_PATH}"
printf 'do m over .array~of("numpy", "cv2", "mediapipe", "pocketsphinx")\n  x = .py~import(m)\nend\nsay "BRIDGE-OK"\n::requires "python.cls"\n' > "$work/probe.rex"
if ! rexx "$work/probe.rex" 2>/dev/null | grep -q BRIDGE-OK; then
  echo "SKIPPED: the ooRexx/Python bridge cannot import numpy, cv2, mediapipe and pocketsphinx (run setup.sh, or set ORX_PYTHON)"
  exit 0
fi
cd "$work/pkg"
fails=0
rexx bin/learn.rex selftest > "$work/selftest.txt" 2>&1 || fails=$((fails + 1))
grep -E "SELFTEST\] (PASS|FAIL|T6)|passed" "$work/selftest.txt" || true
for t in test_captions test_extract_stub test_ingest_youtube test_performers; do
  if rexx "tests/$t.rex" > "$work/$t.txt" 2>&1 && grep -q "^0 failure(s)" "$work/$t.txt"; then
    echo "PASS $t ($(grep -c '^PASS' "$work/$t.txt") checks)"
  else
    echo "FAIL $t"; grep -E "^FAIL|SYNTAX" "$work/$t.txt" || tail -5 "$work/$t.txt"
    fails=$((fails + 1))
  fi
done
if [ "$fails" -gt 0 ]; then echo "FAIL: $fails suite(s)"; exit 1; fi
echo "PASS performance_slam_learner 0.2.4"
