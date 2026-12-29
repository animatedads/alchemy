#!/bin/sh
set -e
cd "$(dirname "$0")"
SNMP_DEPS=""
if [ -n "${ALCHEMY_REPO_ROOT:-}" ]; then
  SNMP_DEPS="$ALCHEMY_REPO_ROOT/packages/oorexx_snmp_v0.1-dev2/src:$ALCHEMY_REPO_ROOT/packages/oorexx_event_runtime_v0.1-dev1/src:$ALCHEMY_REPO_ROOT/packages/oorexx_snmp_wire_v0.1-dev1/src:"
fi
export REXX_PATH="$PWD/src:${SNMP_DEPS}$REXX_PATH"
rexx tests/run_tests.rex
rexx tests/run_state_tests.rex
rexx tests/run_fault_tests.rex
rexx tests/run_api_tests.rex
rexx tests/run_login_link_tests.rex
rexx tests/run_endpoint_tests.rex
rexx tests/run_control_tests.rex
rexx tests/run_pcap_tests.rex
rexx tests/run_device_tests.rex
rexx tests/run_cli_tests.rex
rexx tests/run_footgun_tests.rex
rexx tests/run_adversarial_tests.rex
rexx tests/run_bgp_tests.rex
rexx tests/run_ops_tests.rex
rexx tests/run_stp_security_tests.rex
rexx tests/run_vrf_qos_tests.rex
rexx tests/run_nat_acl_tests.rex
rexx tests/run_multi_admin_tests.rex
rexx tests/run_cme_tests.rex
rexx tests/run_aaa_tests.rex
rexx tests/run_wifi_tests.rex
rexx tests/run_webgui_tests.rex
rexx tests/run_hardening_tests.rex
rexx tests/run_duplicate_console_tests.rex
rexx tests/run_config_register_tests.rex
rexx tests/run_sample_config_tests.rex
rexx tests/run_tftp_tests.rex
rexx tests/run_ipv6_tests.rex
rexx tests/run_virtual_host_tests.rex
rexx tests/run_submode_ping_tests.rex
rexx tests/run_acl_address_tests.rex
rexx tests/run_tcp_tests.rex
rexx tests/run_mac_stp_fault_tests.rex
rexx tests/run_snmp_udp_tests.rex
rexx tests/run_arp_linkstate_tests.rex
rexx tests/run_virtual_host_tcp_tests.rex
rexx tests/run_ha_tests.rex
