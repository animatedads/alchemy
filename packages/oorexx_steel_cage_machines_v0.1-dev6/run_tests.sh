#!/bin/sh
# run_tests.sh -- oorexx_steel_cage_machines. Needs ALCHEMY_REPO_ROOT (the alchemy checkout).
# Architecture: Tom Dyer. Code: Claude (Fable 5.2). The folders are those of integration.json.
set -e
cd "$(dirname "$0")"
P="$ALCHEMY_REPO_ROOT/packages"
REXX_PATH="$PWD/src"
for d in oorexx_cisco_switch_v3.5/src oorexx_virtual_ad_v0.1-dev4/src oorexx_ldap_identity oorexx_crypto_v0.8.6/src oorexx_secret_broker_v0.2/src alchemy_objects_v0.8/src oorexx_snmp_v0.1-dev2/src oorexx_event_runtime_v0.1-dev1/src oorexx_snmp_wire_v0.1-dev1/src oorexx_logging_v0.7/src wire_ui_server_v0.17/src oorexx_units_v0.1-dev4/rexx oorexx_maths_v0.21/rexx runtime_reference_v0.4/src oorexx_foreign_runtime_v0.22.6/rexx oorexx_dns_server_v0.1-dev10/src msqlshim_v0.21.2 msqlshim_v0.21.2/src nosqlserver_v0.94-dev9/src; do REXX_PATH="$REXX_PATH:$P/$d"; done
export REXX_PATH
export LD_LIBRARY_PATH="${LD_LIBRARY_PATH:+$LD_LIBRARY_PATH:}$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.6/native"
rexx tests/test_machines.rex
rexx tests/test_mac.rex
rexx tests/test_aix.rex
rexx tests/test_aix_machine.rex
rexx tests/test_mysql.rex
rexx tests/test_ps_format.rex
rexx tests/test_domain_join.rex
sh tests/test_cage.sh
