#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
REXX_PATH="$root/src" rexx "$root/tests/test_warrant_lifecycle_gpt6.rex"
