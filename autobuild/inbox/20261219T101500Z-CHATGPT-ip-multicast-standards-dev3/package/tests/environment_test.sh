#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
SOCKET_ROOT=${SOCKET_PROVIDER_ROOT:-"$ROOT/../oorexx_socket_provider_v0.1-dev16"}
RXSOCK6_ROOT=${RXSOCK6_ROOT:-"$ROOT/../oorexx_socket_provider_rxsock6_v0.1-dev3"}
REXX_BIN=${REXX_BIN:-rexx}
REXXC_BIN=${REXXC_BIN:-rexxc}
OOREXX_ROOT=${OOREXX_ROOT:-/usr/local}
BASE_REXX_PATH="$OOREXX_ROOT/bin:$SOCKET_ROOT/src:$ROOT/src"
BASE_LD_PATH="$ROOT/lib:$OOREXX_ROOT/lib:$OOREXX_ROOT/lib/ooRexx"
if [ -f "$RXSOCK6_ROOT/vendor/rxsock6/socket6.cls" ]; then
  BASE_REXX_PATH="$BASE_REXX_PATH:$RXSOCK6_ROOT/vendor/rxsock6:$RXSOCK6_ROOT/src"
  BASE_LD_PATH="$BASE_LD_PATH:$RXSOCK6_ROOT/vendor/rxsock6"
  HAVE_RXSOCK6=1
else
  HAVE_RXSOCK6=0
fi
export REXX_PATH="$BASE_REXX_PATH${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$BASE_LD_PATH${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

sh "$ROOT/tests/test_standards.sh"

printf '%s\n' '--- Spiral 1 IPv4 socket/address/membership contract ---'
"$REXXC_BIN" "$SOCKET_ROOT/src/SocketProvider.cls"
"$REXXC_BIN" "$ROOT/src/IpMulticastSocketProvider.cls"
"$REXXC_BIN" "$ROOT/tests/test_multicast_address.rex"
"$REXX_BIN" "$ROOT/tests/test_multicast_address.rex"

printf '%s\n' '--- build native COTS multicast access binding ---'
make -C "$ROOT" clean all OOREXX_ROOT="$OOREXX_ROOT"
printf '%s\n' '--- explicit native dependency boundary ---'
"$REXXC_BIN" "$ROOT/src/IpMulticastNativeBinding.cls"

printf '%s\n' '--- RFC 3678 IPv4 direct access-class route ---'
"$REXX_BIN" "$ROOT/tests/test_rfc3678_access.rex" "${MCAST_GROUP:-239.255.42.17}" "${MCAST_ACCESS_PORT:-47017}" "${MCAST_INTERFACE:-lo}"

printf '%s\n' '--- live IPv4 SocketSelector -> explicit membership -> RFC3678 ---'
GROUP=${MCAST_LIVE_GROUP:-239.255.42.18}
PORT=${MCAST_LIVE_PORT:-47018}
IFACE=${MCAST_INTERFACE:-lo}
OUT=${TMPDIR:-/tmp}/oorexx-ipmcast-live.$$.out
trap 'kill ${RPID:-} ${R6PID:-} 2>/dev/null || true; rm -f "$OUT" "${OUT6:-}"' EXIT INT TERM
"$REXX_BIN" "$ROOT/tests/live_receiver.rex" "$GROUP" "$PORT" "$IFACE" >"$OUT" 2>&1 & RPID=$!
sleep 1
"$REXX_BIN" "$ROOT/tests/live_sender.rex" "$GROUP" "$PORT" "$IFACE" 'SPIRAL1-RFC3678-LIVE'
wait "$RPID"
cat "$OUT"
grep -F 'RECEIVED|SPIRAL1-RFC3678-LIVE' "$OUT"
grep -F 'LISTENER_CLOSED|MEMBERSHIP_STILL_JOINED' "$OUT"
grep -F 'LEFT|LEFT' "$OUT"
echo 'PASS live IPv4 SocketSelector RFC3678 multicast'

printf '%s\n' '--- IPv6 RFC 3678 / MLDv2 access route ---'
if [ "$HAVE_RXSOCK6" -ne 1 ]; then
  echo 'NOT_RUN IPv6 provider-object qualification: RxSock6 socket6.cls unavailable'
elif [ ! -r /proc/net/igmp6 ]; then
  echo 'NOT_RUN IPv6 live multicast: /proc/net/igmp6 unavailable'
else
  "$REXXC_BIN" "$ROOT/tests/test_ipv6_multicast_address.rex"
  "$REXX_BIN" "$ROOT/tests/test_ipv6_multicast_address.rex"
  "$REXX_BIN" "$ROOT/tests/test_rfc3678_access_ipv6.rex" "${MCAST6_ACCESS_GROUP:-ff02::114}" "${MCAST6_ACCESS_PORT:-47019}" "${MCAST6_ACCESS_INTERFACE:-lo}" "${MCAST6_ACCESS_SOURCE:-::1}"

  IFACE6=${MCAST6_INTERFACE:-eth0}
  if [ ! -r "/sys/class/net/$IFACE6/ifindex" ]; then
    echo "NOT_RUN IPv6 live multicast: interface $IFACE6 unavailable"
  else
    IDX6=$(cat "/sys/class/net/$IFACE6/ifindex")
    GROUP6=${MCAST6_LIVE_GROUP:-ff02::115}
    PORT6=${MCAST6_LIVE_PORT:-47020}
    OUT6=${TMPDIR:-/tmp}/oorexx-ipmcast-live6.$$.out
    "$REXX_BIN" "$ROOT/tests/live_receiver_ipv6.rex" "$GROUP6" "$PORT6" "$IFACE6" "$IDX6" >"$OUT6" 2>&1 & R6PID=$!
    sleep 1
    # Linux host membership evidence.  Convert only the fixed default group;
    # custom groups still get the wire qualification without this grep.
    if [ "$GROUP6" = 'ff02::115' ]; then
      grep -i 'ff020000000000000000000000000115' /proc/net/igmp6
    fi
    "$REXX_BIN" "$ROOT/tests/live_sender_ipv6.rex" "$GROUP6" "$PORT6" "$IFACE6" 'SPIRAL1-RFC3678-IPV6-LIVE' "$IDX6"
    wait "$R6PID"
    cat "$OUT6"
    grep -F 'RECEIVED|SPIRAL1-RFC3678-IPV6-LIVE' "$OUT6"
    grep -F 'LISTENER_CLOSED|MEMBERSHIP_STILL_JOINED' "$OUT6"
    grep -F 'LEFT|LEFT' "$OUT6"
    echo 'PASS live IPv6 SocketSelector RFC3678 multicast + host membership observation'
  fi
fi

printf '%s\n' '--- route/control-plane boundary ---'
echo 'INFO RFC 9776 IGMPv3 and RFC 9777 MLDv2 are host membership protocols reached through RFC 3678.'
echo 'INFO RFC 7761 / STD 83 PIM-SM is router/control-plane infrastructure, not an application socket method.'
echo 'PASS Spiral 1 IP multicast dev3 environment qualification completed'
