#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
awk -F '\t' '
NR == 1 { if ($0 != "id\trole\towner\tprevious") exit 1; next }
{
  if (NF != 4 || seen[$1]++ || $1 !~ /^RFC[0-9]+$/) exit 1
  actual[$1]=$2 ":" $3 ":" $4
}
END {
  if (actual["RFC3678"] != "SOCKET_API:NATIVE_BINDING:-" ||
      actual["RFC9776"] != "HOST_IGMP:HOST_STACK:RFC3376" ||
      actual["RFC9777"] != "HOST_MLD:HOST_STACK:RFC3810" ||
      actual["RFC4604"] != "SSM_HOST_REQUIREMENTS:HOST_STACK:-" ||
      actual["RFC4607"] != "SSM_ARCHITECTURE:NETWORK:-" ||
      actual["RFC7761"] != "PIM_ROUTING:ROUTER:RFC4601" || NR != 7) exit 1
}' "$ROOT/STANDARDS.tsv"
while IFS="$(printf '\t')" read -r id role owner previous; do
  [ "$id" != id ] || continue
  grep -F "$id" "$ROOT/PACKAGE.json" >/dev/null
  grep -F "RFC ${id#RFC}" "$ROOT/REFERENCES.md" >/dev/null
done < "$ROOT/STANDARDS.tsv"
echo 'PASS IP multicast standards register and package references'
