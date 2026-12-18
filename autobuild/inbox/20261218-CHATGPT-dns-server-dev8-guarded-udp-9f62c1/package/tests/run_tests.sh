#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
export REXX_PATH="$PWD/src:$PWD/qualification${REXX_PATH:+:$REXX_PATH}"
rexx tests/test_wire.rex
rexx tests/test_tcp_bounded.rex
rexx tests/test_typed.rex
rexx tests/test_inventory.rex
rexx tests/test_generation.rex
rexx tests/test_control.rex
rexx tests/test_snapshot.rex
rexx tests/test_malformed.rex
rexx tests/test_udp_guard.rex
rexx tests/test_publish_flip.rex
rexx tests/test_geo.rex
rexx tests/test_geo_generation.rex
if [ "${DNS_SOCKET_TESTS:-0}" = 1 ]; then
    python3 tests/test_loopback.py
    if [ "${DNS_DEADLINE_TESTS:-0}" = 1 ]; then
        python3 tests/test_tcp_write_probe.py
        if [ "${DNS_IPV6_TESTS:-0}" = 1 ]; then
            python3 tests/test_tcp_bounded_sockets.py --ipv6
        else
            python3 tests/test_tcp_bounded_sockets.py
        fi
    fi
    timeout 45 rexx tests/test_publish_socket.rex
    if [ "${DNS_IPV6_TESTS:-0}" = 1 ]; then
        python3 tests/test_dualstack.py
        if [ "${DNS_DEADLINE_TESTS:-0}" = 1 ]; then python3 tests/test_geo_sockets.py; fi
        sh tests/test_guard_sockets.sh
    fi
fi

if [ "${DNS_DNSSEC_TESTS:-0}" = 1 ]; then
    rexx tests/test_dnssec_load.rex
    rexx tests/test_dnssec_signer.rex
    rexx tests/test_signing_work.rex
    rexx tests/test_geo_signed.rex
    if [ "${DNS_SOCKET_TESTS:-0}" = 1 ]; then
        opt=
        if [ "${DNS_IPV6_TESTS:-0}" = 1 ]; then opt=--ipv6; fi
        python3 tests/test_dnssec_unbound.py $opt
        python3 tests/test_dnssec_unbound.py --generated $opt
        python3 tests/test_dnssec_unbound.py --staged $opt
    fi
fi
