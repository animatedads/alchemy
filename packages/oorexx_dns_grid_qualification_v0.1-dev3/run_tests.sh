#!/bin/sh
# Host test orchestration only. No shell calls inside the MI service.
set -eu
pkg=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo=${REPO_ROOT:-${ALCHEMY_REPO_ROOT:-}}
[ -n "$repo" ] || { echo 'FAIL REPO_ROOT required'; exit 2; }
dns="$repo/packages/oorexx_dns_server_v0.1-dev7/src"
grid="$repo/packages/rexxos_grid_emulator_v0.1-dev18/bin/grid-emulator"
[ -f "$dns/DnsSnapshot.cls" ] || { echo 'FAIL accepted DNS dev7 missing'; exit 2; }
[ -x "$grid" ] || { echo 'FAIL accepted grid dev18 launcher missing'; exit 2; }
export REPO_ROOT="$repo"
export REXX_PATH="$pkg:$dns${REXX_PATH:+:$REXX_PATH}"
"${REXX_BIN:-rexx}" -v
# Re-run the accepted DNS dev7 default suite in the same Autobuild job before
# attaching the engine to the emulator service. Socket and DNSSEC suites remain
# separately gated by their provider/dependency closure.
DNS_SOCKET_TESTS=0 DNS_DNSSEC_TESTS=0 sh "$dns/../tests/run_tests.sh"
"${REXX_BIN:-rexx}" "$pkg/test_probe.rex" "$pkg/requests.txt"
# The actual grid gate is mandatory; no mock or local substitute is accepted.
"$grid" "$pkg/dns_processes.scn"

# Independent scenario: the fixture switch executes but is not yet committed.
"$grid" "$pkg/dns_uncommitted_switch.scn"
