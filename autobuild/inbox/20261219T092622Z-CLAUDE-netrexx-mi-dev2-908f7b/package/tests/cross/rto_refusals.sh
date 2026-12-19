#!/bin/bash
# rto_refusals.sh WORKDIR CLASSPATH -- every case rto_tamper.rex writes must be refused by the ooRexx admit
# (alchemy_rto_core dev6, rto_oorexx_admit.rex) and the NetRexx one (RtoCross admit) with the same RTO_ code
# (text that is not JSON: both refuse, see below).
# Needs WORKDIR/n.json (a good NetRexx capture), rexx on PATH and REXX_PATH set.  Exit 0 only if every case agrees.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 18 Dec 2026.
W="$1"; CP="$2"; HERE="$(cd "$(dirname "$0")" && pwd)"
K=$(printf 'aa%.0s' $(seq 32)); KO=$(printf 'bb%.0s' $(seq 32))
: > "$W/cases.txt"
rexx "$HERE/rto_tamper.rex" "$W/n.json" "$W" || exit 1
bad=0; n=0
while read -r name f ep key; do
  kk=$K; [ "$key" = other ] && kk=$KO
  o=$(cd "$HERE" && rexx rto_oorexx_admit.rex "$f" "$ep" "$kk")
  r=$(java -cp "$CP" RtoCross admit "$f" "$ep" "$kk" 2>/dev/null)
  oc=$(echo "$o" | grep -o 'RTO_[A-Z_]*' | head -1); nc=$(echo "$r" | grep -o 'RTO_[A-Z_]*' | head -1)
  verdict=same
  if [ "$name" = not-json ]; then
    # ooRexx refuses text that is not JSON inside json.cls, before AlchemyRTO sees it, so it gives no RTO_ code;
    # NetRexx (as the cREXX MI) says RTO_SCHEMA.  Here both must refuse.
    if echo "$o" | grep -q REFUSED && [ "$nc" = RTO_SCHEMA ]; then verdict="both refuse (ooRexx in json.cls)"; oc=json.cls
    else verdict=DIFFER; bad=$((bad+1)); fi
  elif [ -z "$oc" ] || [ "$oc" != "$nc" ]; then verdict=DIFFER; bad=$((bad+1)); fi
  n=$((n+1))
  printf '  %-16s ooRexx %-17s NetRexx %-17s %s\n' "$name" "${oc:-[${o:0:40}]}" "${nc:-[${r:0:40}]}" "$verdict"
done < "$W/cases.txt"
echo "  $n cases, $bad differ"
[ "$bad" = 0 ] && [ "$n" -gt 0 ]
