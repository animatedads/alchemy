#!/bin/sh
# Checks the node deployer bundle as published: its checksum, then the deployer's own
# test (a full APPLY on a fake AlmaLinux 10.3 root, run twice) from a scratch unpack.
# Claude (Opus 5.5); dev13 Claude (Fable 5.2).  Needs no root.
set -eu
cd "$(dirname "$0")/.."
sha256sum -c rexxos-node-deploy-0.1-dev13.tar.gz.sha256
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT HUP INT TERM
tar -C "$W" -xzf rexxos-node-deploy-0.1-dev13.tar.gz
B="$W/rexxos-node-deploy-0.1-dev13"
"$B/runtime/oorexx/bin/rexx" -v | head -1
out=$(REXX_PATH="$B/runtime/oorexx/bin" LD_LIBRARY_PATH="$B/runtime/oorexx/lib" "$B/runtime/oorexx/bin/rexx" "$B/tests/test_fake_rhel.rex" "$B" 2>&1) || true
echo "$out" | tail -3
echo "$out" | grep -q '^RESULT pass=[0-9]* fail=0$' || { echo "FAIL the deployer's fake AlmaLinux test"; exit 1; }
out=$(REXX_PATH="$B/src:$B/runtime/oorexx/bin" LD_LIBRARY_PATH="$B/runtime/oorexx/lib" "$B/runtime/oorexx/bin/rexx" "$B/tests/test_proc_read.rex" "$B" 2>&1) || true
echo "$out" | tail -1
echo "$out" | grep -q '^RESULT fail=0$' || { echo "FAIL the /proc read test"; exit 1; }
out=$(REXX_PATH="$B/runtime/oorexx/bin" LD_LIBRARY_PATH="$B/runtime/oorexx/lib" "$B/runtime/oorexx/bin/rexx" "$B/tests/test_grid_plan.rex" "$B" 2>&1) || true
echo "$out" | tail -1
echo "$out" | grep -q '^RESULT pass=[0-9]* fail=0$' || { echo "FAIL the grid step plan test (dev13)"; exit 1; }
grep -q 'GRID: every MI registered with heartbeat acks' evidence/apply2.log || { echo "FAIL rehearsal evidence"; exit 1; }

out=$(REXX_PATH="$B/src:$B/runtime/oorexx/bin" LD_LIBRARY_PATH="$B/runtime/oorexx/lib" "$B/runtime/oorexx/bin/rexx" "$B/tests/test_mi_build.rex" "$B" 2>&1) || true
echo "$out" | tail -1
echo "$out" | grep -q '^RESULT pass=[0-9]* fail=0$' || { echo "FAIL the mi_build test (dev13)"; exit 1; }
grep -q 'TEST_OK\|MI_TEST_END ok=3 bad=0' evidence/mibuild/mi-build-run.log || { echo "FAIL mi_build rehearsal evidence"; exit 1; }
grep -q 'GRID: every MI registered with heartbeat acks' evidence/apply-layers-f10.log || { echo "FAIL layered grid rehearsal evidence"; exit 1; }
grep -q 'apply: stop rexxos-mu-forwarder' evidence/apply-f11.log && grep -q 'GRID: every MI registered with heartbeat acks' evidence/apply-f11.log || { echo "FAIL forwarder rehearsal evidence (dev13)"; exit 1; }
grep -q 'MI links 1/1' evidence/plan-f4b.log && grep -q 'grid      NO CHANGE' evidence/plan-f4b.log || { echo "FAIL F4 rehearsal evidence (dev13)"; exit 1; }
grep -q 'GRID LINK UP from=MN1-ED209T to=MN2-ED209T' evidence/mi-links-f4.txt || { echo "FAIL MI-to-MI link evidence (dev13)"; exit 1; }
echo "PASS rexxos_node_deploy v0.1-dev13"
