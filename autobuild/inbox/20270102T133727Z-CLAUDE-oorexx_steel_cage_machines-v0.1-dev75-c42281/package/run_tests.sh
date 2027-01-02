#!/bin/sh
# run_tests.sh -- oorexx_steel_cage_machines. Needs ALCHEMY_REPO_ROOT (the alchemy checkout).
# Architecture: Tom Dyer. Code: Claude (Fable 5.2). The folders are those of integration.json.
set -e
cd "$(dirname "$0")"
P="$ALCHEMY_REPO_ROOT/packages"
REXX_PATH="$PWD/src"
for d in oorexx_cisco_switch_v3.6.2/src oorexx_virtual_ad_v0.1-dev52/src runtime_reference_v0.4/src oorexx_foreign_runtime_v0.22.6/rexx oorexx_dns_server_v0.1-dev10/src oorexx_ldap_identity oorexx_crypto_v0.8.6/src oorexx_secret_broker_v0.2/src alchemy_objects_v0.8/src oorexx_snmp_v0.1-dev2/src oorexx_event_runtime_v0.1-dev1/src oorexx_snmp_wire_v0.1-dev1/src oorexx_logging_v0.7/src wire_ui_server_v0.17/src oorexx_units_v0.1-dev4/rexx oorexx_maths_v0.21/rexx runtime_reference_v0.4/src oorexx_foreign_runtime_v0.22.6/rexx oorexx_dns_server_v0.1-dev10/src msqlshim_v0.22-dev3 msqlshim_v0.22-dev3/src nosqlserver_v0.94-dev13/src; do REXX_PATH="$REXX_PATH:$P/$d"; done
export REXX_PATH
export LD_LIBRARY_PATH="${LD_LIBRARY_PATH:+$LD_LIBRARY_PATH:}$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.6/native"
rexx tests/test_machines.rex
rexx tests/test_mac.rex
rexx tests/test_aix.rex
rexx tests/test_shell_script.rex
rexx tests/test_shell_input.rex
rexx tests/test_shell_language.rex
rexx tests/test_shell_awk.rex
rexx tests/test_shell_date.rex
rexx tests/test_cage_calendar.rex
rexx tests/test_ps_time.rex
rexx tests/test_shell_text.rex
rexx tests/test_aix_machine.rex
rexx tests/test_mysql.rex
OS4="$PWD/src:$P/oorexx_cisco_switch_v3.6.2/src:$P/oorexx_as400_platform_v0.1-dev63/src"
for d in nosqlserver_v0.94-dev20/src alchemy_objects_v0.8/src oorexx_crypto_v0.1/src oorexx_asm_machine_v0.1-dev67/src oorexx_pl1_interpreter_v0.34/src oorexx_screen_designer_v0.1-dev10/plugins/screens oorexx_oodialog_designer_v0.84/src oorexx_terminal_machine_v0.22-candidate27/src oorexx_queue_fabric_v0.9-dev15/src oorexx_foreign_runtime_v0.22.6/rexx oorexx_text_extender_v0.1-dev1/src oorexx_storage_fabric_v0.1-dev24-zoning2/src oorexx_ldap_identity_v0.1-dev9 oorexx_cisco_switch_v3.6.2/src oorexx_cloud_emulator_v1.2.0/src oorexx_snmp_v0.1-dev2/src oorexx_event_runtime_v0.1-dev1/src oorexx_snmp_wire_v0.1-dev1/src oorexx_imap_v0.1-dev23/src oorexx_smtp_secure_stack_v0.1-dev9.2 oorexx_crypto_auth/src; do OS4="$OS4:$P/$d"; done
ESTATE_PACKAGES="$P" LD_LIBRARY_PATH="$P/oorexx_foreign_runtime_v0.22.6/build:$LD_LIBRARY_PATH" REXX_PATH="$OS4" rexx tests/test_ibmi.rex
ESTATE_PACKAGES="$P" LD_LIBRARY_PATH="$P/oorexx_foreign_runtime_v0.22.6/build:$LD_LIBRARY_PATH" REXX_PATH="$OS4" rexx tests/test_ha.rex
rexx tests/test_ps_format.rex
rexx tests/test_windows_policy.rex
rexx tests/test_ps_try.rex
rexx tests/test_win_programs.rex
rexx tests/test_ps_registry.rex
rexx tests/test_domain_join.rex
rexx tests/test_ps_remote.rex
rexx tests/test_ps_session.rex
rexx tests/test_ps_dns.rex
rexx tests/test_programs_everywhere.rex
rexx tests/test_http.rex
rexx tests/test_ps_scripts.rex
rexx tests/test_ps_start.rex
rexx tests/test_win_cmd.rex
rexx tests/test_ps_jobs.rex
rexx tests/test_ps_doors.rex
MSQ="$PWD/src:$P/oorexx_cisco_switch_v3.6.2/src:$P/mssqlshim_v0.1-dev32/src:$P/nosqlserver_v0.94-dev20/src:$P/alchemy_objects_v0.8/src:$P/oorexx_crypto_v0.8.6/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx"
REXX_PATH="$MSQ" rexx tests/test_mssql.rex
sh tests/test_cage.sh
