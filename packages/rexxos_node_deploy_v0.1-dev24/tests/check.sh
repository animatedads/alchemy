#!/bin/sh
# Checks the node deployer bundle as published: its checksum, then the deployer's own
# test (a full APPLY on a fake AlmaLinux 10.3 root, run twice) from a scratch unpack.
# Claude (Opus 5.5); dev13 Claude (Fable 5.2); dev14-dev24 Claude (Opus 5.5).  Needs no root.
set -eu
cd "$(dirname "$0")/.."
sha256sum -c rexxos-node-deploy-0.1-dev24.tar.gz.sha256
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT HUP INT TERM
tar -C "$W" -xzf rexxos-node-deploy-0.1-dev24.tar.gz
B="$W/rexxos-node-deploy-0.1-dev24"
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

# dev14 (G5.3): the kit's own job tests, run from the bundle's kit, then the rehearsal evidence
K="$W/kit"; mkdir -p "$K"; tar -C "$K" -xzf "$B/grid/rexxos-machine-install-candidate3-g5.tar.gz"
G="$K/ed209_rexxos_machine_install_candidate3_g5/grid"
(cd "$K/ed209_rexxos_machine_install_candidate3_g5" && sha256sum -c --quiet MANIFEST.sha256) || { echo "FAIL kit manifest"; exit 1; }
# dev22 (G6): the Queue Fabric runs over XTP dev38 sessions in process; build its native library from the kit
OOREXX_INCLUDE="$B/runtime/oorexx/include" bash "$G/installer/rebuild_native_xtp.sh" "$G" >"$W/native.log" 2>&1 || { tail -20 "$W/native.log"; echo "FAIL the kit's native XTP build (dev22)"; exit 1; }
tail -1 "$W/native.log"
KP="$G/deps/qf:$G/deps:$G/deps/alchemy:$G/deps/memory-fabric-dev9/src:$G/deps/storage:$G/xtp/dev38/rexx:$G/deps/socket-provider-dev14/src:$G/deps/fast/lib:$G/grid:$G/rto2:$G/host:$B/runtime/oorexx/bin"
KL="$B/runtime/oorexx/lib:$G/xtp/dev38/lib:$G/deps/fast"
mkdir -p "$W/gj" "$W/gf"
out=$(REXX_PATH="$KP" LD_LIBRARY_PATH="$KL" "$B/runtime/oorexx/bin/rexx" "$G/tests/test_grid_jobs.rex" "$W/gj" 2>&1) || true
echo "$out" | tail -1
echo "$out" | grep -q '^RESULT pass=[0-9]* fail=0$' || { echo "$out" | tail -30; echo "FAIL the job store test (dev14)"; exit 1; }
out=$(REXX_PATH="$KP" LD_LIBRARY_PATH="$KL" "$B/runtime/oorexx/bin/rexx" "$G/tests/test_grid_jobs_result_frame.rex" "$W/gf" 2>&1) || true
echo "$out" | tail -1
echo "$out" | grep -q '^RESULT PASS$' || { echo "$out" | tail -30; echo "FAIL the job result frame test (dev14)"; exit 1; }
out=$(REXX="$B/runtime/oorexx/bin/rexx" LD_LIBRARY_PATH="$KL" bash "$G/tests/test_grid_jobs_handler.sh" 2>&1) || true
echo "$out" | tail -1
echo "$out" | grep -q '^RESULT PASS$' || { echo "$out" | tail -30; echo "FAIL the JOB-POLL handler test (dev14)"; exit 1; }
grep -q 'EXIT-TEST PASS' evidence/exit-test-final.log || { echo "FAIL G5.3 exit-test evidence (dev14)"; exit 1; }
grep -q 'timed_out=1' evidence/edge-jobs.txt && grep -q 'truncated=1' evidence/edge-jobs.txt && grep -q 'rc=7' evidence/edge-jobs.txt || { echo "FAIL edge job evidence (dev14)"; exit 1; }
grep -q 'agent ended: 0' evidence/f13-mu-outage.txt && grep -q 'consecutive=1' evidence/f13-mu-outage.txt || { echo "FAIL F13 evidence (dev14)"; exit 1; }
grep -q 'grid      NO CHANGE' evidence/plan-g53.log || { echo "FAIL G5.3 plan evidence (dev14)"; exit 1; }
grep -q 'part 2: 10 jobs ran on 2 MI' evidence/exit-test-dev15.log || { echo "FAIL dev15 exit-test evidence"; exit 1; }
grep -q "call SysSleep' hold" "$B/grid_jobs.rex" || { echo "FAIL dev15 --hold"; exit 1; }
out=$(sh "$B/tests/test_order_run.sh" "$B" 2>&1) || true
echo "$out" | tail -1
echo "$out" | grep -q '^RESULT PASS$' || { echo "$out"; echo "FAIL the order runner test (dev16)"; exit 1; }
grep -q 'EXIT-TEST PASS' evidence/ed209m-g53b.txt || { echo "FAIL G5.3b evidence (dev16)"; exit 1; }
# dev22 (G6): the request handler as a class, route selection and path health through libxtp dev38, the install contract
out=$(REXX="$B/runtime/oorexx/bin/rexx" LD_LIBRARY_PATH="$KL" bash "$G/tests/test_qf_xtp_handler.sh" 2>&1) || true
echo "$out" | tail -1
echo "$out" | grep -q '^PASS XTP carrier-observed source binding$' || { echo "$out" | tail -20; echo "FAIL the request handler test (dev22)"; exit 1; }
out=$(REXX="$B/runtime/oorexx/bin/rexx" LD_LIBRARY_PATH="$B/runtime/oorexx/lib" bash "$G/tests/test_grid_xtp_path_health.sh" 2>&1) || true
echo "$out" | tail -1
echo "$out" | grep -q '^PASS Grid observes persistent XTP path health' || { echo "$out" | tail -20; echo "FAIL the path health test (dev22)"; exit 1; }
out=$(bash "$K/ed209_rexxos_machine_install_candidate3_g5/tests/test_install_contract.sh" 2>&1) || true
echo "$out" | tail -1
echo "$out" | grep -q '^PASS installer shell/python validation' || { echo "$out" | tail -20; echo "FAIL the install contract test (dev22)"; exit 1; }
! grep -Eiq '^[[:space:]]*address[[:space:]]+(system|command)' "$G"/host/*.rex "$G"/host/*.cls "$G"/deps/qf/*.cls || { echo "FAIL a shell call in the grid programs (dev22)"; exit 1; }
[ ! -e "$G/xtp/qf-xtp-rpc" ] || { echo "FAIL qf-xtp-rpc is still in the kit (dev22)"; exit 1; }
grep -q '^PASS G6 grid from real MI images' evidence/g6-image-grid.log && grep -q '^PASS no child process' evidence/g6-image-grid.log && grep -q "^PASS the job called the other MI's NSH service" evidence/g6-image-grid.log || { echo "FAIL G6 image grid evidence (dev22)"; exit 1; }
grep -q '^PASS Queue Fabric over in-process XTP sessions, L2 bridge, two MIs' evidence/g6-l2-bridge-tap.log || { echo "FAIL G6 L2 bridge evidence (dev22)"; exit 1; }
grep -q '^PASS D-client' evidence/g6-deadline.log && grep -q '^PASS D-server' evidence/g6-deadline.log || { echo "FAIL G6 deadline evidence (dev22)"; exit 1; }
echo "PASS G6 kit tests and evidence (dev22)"
# dev23: G6 releases named for ED209M and ed209a, and the field order G6_A parses and passes the guard words
grep -q '^grid_release=ed209m-g6-1$' "$B/etc/nodes/ed209m.conf" && grep -q '^grid_release=ed209a-g6-1$' "$B/etc/nodes/ed209a.conf" || { echo "FAIL G6 release names (dev23)"; exit 1; }
grep -q '^ORDER G6_A$' "$B/orders/G6_A.order" && grep -q 'G54-TEST PASS' "$B/orders/G6_A.order" || { echo "FAIL order G6_A (dev23)"; exit 1; }
! grep -Eiq 'firewall-cmd|iptables|sshd|reboot|setenforce|systemctl enable|rexxos-mu-forwarder|/etc/grid/commissioning|--grid-keys' "$B/orders/G6_A.order" || { echo "FAIL order G6_A names a guarded word (dev23)"; exit 1; }
echo "PASS G6 releases and order G6_A (dev23)"
grep -q 'QueueMiRetentionPolicy~new("STANDALONE",256,131072,0,1024)' "$G/host/grid-mn-agent.rex" && grep -q 'QueueMiRetentionPolicy~new("STANDALONE",256,131072,0,1024)' "$G/host/grid-mn-jobs.rex" && grep -q '::class QueueMiRetentionPolicy public' "$G/deps/qf/ObjectQueueFabric.cls" || { echo "FAIL MI senders not in MI mode (dev24)"; exit 1; }
echo "PASS MI senders use ChatGPT's bounded history in MI mode (dev24)"
mkdir -p "$W/qfm"
out=$(REXX_PATH="$KP" LD_LIBRARY_PATH="$KL" "$B/runtime/oorexx/bin/rexx" "$G/tests/test_qf_sender_memory.rex" "$W/qfm" 2>&1) || true
echo "$out" | tail -1
echo "$out" | grep -q '^RESULT PASS$' || { echo "$out"; echo "FAIL the Queue Fabric sender memory test (dev24: MI mode, ChatGPT bounded history)"; exit 1; }
grep -q 'EXIT-TEST PASS' evidence/exit-test-f14.log || { echo "FAIL F14 rehearsal evidence (dev21)"; exit 1; }
echo "PASS rexxos_node_deploy v0.1-dev24"
grep -q 'G54-TEST PASS' evidence/g54-test-ed209t-g6h.log || { echo "FAIL G5.4 rehearsal evidence (dev21)"; exit 1; }
grep -q 'GRID: every MI registered with heartbeat acks' evidence/apply-g54-ed209t-g6h.log && grep -q 'MI MN3-ED209T: unit active' evidence/apply-g54-ed209t-g6h.log || { echo "FAIL three-MI rehearsal evidence (dev21)"; exit 1; }
echo "PASS G5.4 rehearsal evidence (dev21)"
grep -q 'GRID_XTP_FORWARDER_READY .* udp_port=0' evidence/apply-forwarder-ed209t-g6i.log || { echo "FAIL forwarder rehearsal evidence (dev21, F15b)"; exit 1; }
echo "PASS forwarder rehearsal evidence (dev21)"
grep -q 'GRID MEM PARTIAL .* from=GRID.MN.MN1-ED209T' evidence/two-mu-rehearsal.log && grep -q 'MI MN1-ED209U: unit active, registered 1, .* MI links 3/3' evidence/two-mu-rehearsal.log || { echo "FAIL two-MU rehearsal evidence (dev21)"; exit 1; }
echo "PASS two-MU rehearsal evidence (dev21)"
