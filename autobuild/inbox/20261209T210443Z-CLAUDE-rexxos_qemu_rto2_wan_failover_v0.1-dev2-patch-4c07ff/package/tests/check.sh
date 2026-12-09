#!/usr/bin/env bash
# Patch package check: manifest, the evidence of both regressions, and no raw-state replay left in the job.
set -euo pipefail
cd "$(dirname "$0")/.."
sha256sum -c --quiet MANIFEST.sha256
grep -q 'PASS local RTO2 ACTIVE/SPARE external kill' evidence/failover-dev5.log
grep -q 'PASS local RTO2 continuous pair' evidence/reform-dev5.log
grep -q 'applyReplayEnvelope' guest/rto2-count-job.rex
! grep -q 'app~applyReplay(inbound\["state"\]' guest/rto2-count-job.rex
grep -q '::constant VERSION "0.1-dev5"' rto2/AlchemyRTO.cls
echo "PASS rexxos_qemu_rto2_wan_failover v0.1-dev2 patch"
