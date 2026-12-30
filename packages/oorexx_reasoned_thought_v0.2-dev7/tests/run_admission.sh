#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
export REXX_PATH="$root/src"
rexx "$root/tests/test_evidence_admission_gpt6.rex"
rexx "$root/tests/test_admission_network_gpt6.rex"
