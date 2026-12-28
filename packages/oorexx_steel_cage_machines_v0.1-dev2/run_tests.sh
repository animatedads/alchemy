#!/bin/sh
# run_tests.sh -- oorexx_steel_cage_machines. Needs ALCHEMY_REPO_ROOT (the alchemy checkout).
# Architecture: Tom Dyer. Code: Claude (Fable 5.2).
set -e
cd "$(dirname "$0")"
P="$ALCHEMY_REPO_ROOT/packages"
export REXX_PATH="$PWD/src:$P/oorexx_cisco_switch_v3.4/src:$P/oorexx_crypto_v0.8.6/src"
rexx tests/test_machines.rex
rexx tests/test_ps_format.rex
sh tests/test_cage.sh
