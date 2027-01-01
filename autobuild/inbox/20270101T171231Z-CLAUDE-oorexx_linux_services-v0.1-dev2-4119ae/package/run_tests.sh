#!/bin/sh
# run_tests.sh -- oorexx_linux_services. Needs ALCHEMY_REPO_ROOT (the alchemy checkout). Architecture: Tom Dyer. Code: Claude (Opus 5.6).
set -e
cd "$(dirname "$0")"; P="$ALCHEMY_REPO_ROOT/packages"
: "${LINUX_SERVICES_CONFIGS:=$P/oorexx_linux_genuine_configs_v0.1-dev2/configs}"; export LINUX_SERVICES_CONFIGS
REXX_PATH="$PWD/src:$PWD/tests"
for d in oorexx_steel_cage_machines_v0.1-dev58/src oorexx_cisco_switch_v3.6.2/src oorexx_snmp_v0.1-dev2/src oorexx_event_runtime_v0.1-dev1/src oorexx_snmp_wire_v0.1-dev1/src oorexx_logging_v0.7/src wire_ui_server_v0.17/src oorexx_units_v0.1-dev4/rexx oorexx_maths_v0.21/rexx; do REXX_PATH="$REXX_PATH:$P/$d"; done
export REXX_PATH
for t in script box real_words shell switch faults pam_stacks authselect rights selinux labels; do rexx "tests/test_$t.rex"; done
sh tests/test_cage.sh
