#!/bin/sh
# Checks the plan and the standing rules carry their key terms.  Claude (Opus 5.5).
set -eu
cd "$(dirname "$0")/.."
n=0
check() {
  grep -qF "$2" "$1" || { echo "FAIL $1 lacks: $2"; exit 1; }
  n=$((n+1)); echo "PASS $1: $2"
}
R=docs/STANDING_RULES.md; P=docs/PLAN.md; O=docs/PLAN_v0.7.md
check $R "Everything inside cats2 (ed209l), including rebooting and deallocating it, is"
check $R "Keys and the Auth, the Azure network security group, and every"
check $R "R6. ed209k may host LDAP and xtpd"
check $R "R7. The witness is a rolling role; ED209M holds it"
check $R "we should change to ed209m"
check $P "**G2 PASS**"
check $P "**G3 PASS**"
check $R "seventh field is the **seed list**"
check $R "R8. XTP through the firewalls"
check $R "commissioned port **62801**"
check $R "R11. MIs talk XTP Level 2 on their own machine"
check $R "On a node, UDP for XTP belongs to xtpd alone"
check $P "Standing rule R11"
check $P "**G5.1 PASS**"
check $R "running mi to mi is a level 2 operation"
check $R "F4 (\"GRID LINK DOWN from=MN1 to=MN2 code=XTP_FRAME_INVALID\") is therefore a defect to fix"
check $R "R9. ED209M (newyork1.rasenfalcon.com) is approved in full"
check $R "Everything inside ED209M is approved"
check $R "Status, 3 Dec 2026"
check $O "DONE 25 Nov 2026, 21:01 UTC"
check $P "Tom Dyer"
check $P "agreed by Tom"
check $P "**G4 BUILT AND ORDERED**"
check $R "R10. Only what exists counts"
check $R "if it's not in downloads and not on git"
check $P "rexxos_object_execution_v0.2-dev4"
check $P "ed209k stays thin"
check $P "REQ-00008343"
for g in G0 G1 G2 G3 G4 G5 G6; do check $P "**$g."; done
check $P "*Exit"
check $P "One milestone at a time."
check $P "Two failures on one milestone stop the work."
check $P "**A1, G1 (given 4 Dec):**"
check $P "**G1 PASS**"
check $P "## Changes in v0.9"
check $P "## Parked"
check $P "**G5.3 BUILT, REHEARSED AND ORDERED**"
check $P "JOB-POLL"
check $P "**G5.2 PASS**"
check $P "**G5.3b PASS**"
check $P "**S1. The service packages need IP sockets.**"
check $P "**S4. Placement proposal v0**"
check $P "**R12 (Tom, 9 Dec 14:13; corrected 14:26 in v0.20):**"
check $P "**R13 (Tom, 9 Dec 14:15):**"
check $P "**G5.3 ON ED209M: JOBS RUN, EXIT RULE FAILED**"
e=$(grep -c '^\*Exit' $P)
[ "$e" -ge 7 ] || { echo "FAIL $P has $e exit tests, wants 7"; exit 1; }
echo "PASS rexxos_grid_plan v0.21 ($n checks, $e exit tests)"
