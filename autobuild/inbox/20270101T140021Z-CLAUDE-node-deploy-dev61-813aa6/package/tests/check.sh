#!/bin/sh
# Checks the node deployer bundle as published: its checksum, then the deployer's own
# test (a full APPLY on a fake AlmaLinux 10.3 root, run twice) from a scratch unpack.
# Claude (Opus 5.5); dev13 Claude (Fable 5.2); dev14-dev33 Claude (Opus 5.5); dev34-dev38 Claude (Fable 5.2); dev39-dev61 Claude (Opus 5.6).  Needs no root.
set -eu
cd "$(dirname "$0")/.."
sha256sum -c rexxos-node-deploy-0.1-dev61.tar.gz.sha256
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT HUP INT TERM
tar -C "$W" -xzf rexxos-node-deploy-0.1-dev61.tar.gz
B="$W/rexxos-node-deploy-0.1-dev61"
"$B/runtime/oorexx/bin/rexx" -v | head -1
out=$(REXX_PATH="$B/runtime/oorexx/bin" LD_LIBRARY_PATH="$B/runtime/oorexx/lib" "$B/runtime/oorexx/bin/rexx" "$B/tests/test_fake_rhel.rex" "$B" 2>&1) || true
echo "$out" | tail -3
echo "$out" | grep -q '^RESULT pass=[0-9]* fail=0$' || { echo "FAIL the deployer's fake AlmaLinux test"; exit 1; }
out=$(REXX_PATH="$B/src:$B/runtime/oorexx/bin" LD_LIBRARY_PATH="$B/runtime/oorexx/lib" "$B/runtime/oorexx/bin/rexx" "$B/tests/test_proc_read.rex" "$B" 2>&1) || true
echo "$out" | tail -1
echo "$out" | grep -q '^RESULT fail=0$' || { echo "FAIL the /proc read test"; exit 1; }
out=$(REXX_PATH="$B/runtime/oorexx/bin" LD_LIBRARY_PATH="$B/runtime/oorexx/lib" "$B/runtime/oorexx/bin/rexx" "$B/tests/test_grid_plan.rex" "$B" 2>&1) || true
echo "$out" | tail -1
echo "$out" | grep -q '^RESULT pass=[0-9]* fail=0$' || { echo "$out" | grep -v '^PASS' | head -60; [ -f /tmp/gridtest-last.err ] && tail -40 /tmp/gridtest-last.err; echo "FAIL the grid step plan test (dev13)"; exit 1; }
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
# dev25: where the dev25 Autobuild run segfaulted (grid_jobs_poll_frame build), each layer alone, for the log
for st in foreign clock; do REXX_PATH="$KP" LD_LIBRARY_PATH="$KL" "$B/runtime/oorexx/bin/rexx" tests/clock_probe.rex $st "$G/deps/qf/monotonic-linux-x86_64.bridge.json" 2>&1 | tail -2 || true; echo "probe $st rc=$?"; done
for pr in probe_crypto probe_transport; do REXX_PATH="$KP" LD_LIBRARY_PATH="$KL" "$B/runtime/oorexx/bin/rexx" tests/$pr.rex 2>&1 | tail -2; echo "$pr done"; done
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
# (dev23 checked the G6 release names; dev29 renames them for G7, checked below)
grep -q '^ORDER G6_A$' "$B/orders/G6_A.order" && grep -q 'G54-TEST PASS' "$B/orders/G6_A.order" || { echo "FAIL order G6_A (dev23)"; exit 1; }
! grep -Eiq 'firewall-cmd|iptables|sshd|reboot|setenforce|systemctl enable|rexxos-mu-forwarder|/etc/grid/commissioning|--grid-keys' "$B/orders/G6_A.order" || { echo "FAIL order G6_A names a guarded word (dev23)"; exit 1; }
echo "PASS G6 releases and order G6_A (dev23)"
grep -q 'QueueMiRetentionPolicy~new("STANDALONE",64,32768,0,128)' "$G/host/grid-mn-agent.rex" && grep -q 'QueueMiRetentionPolicy~new("STANDALONE",64,32768,0,128)' "$G/host/grid-mn-jobs.rex" && grep -q '::class QueueMiRetentionPolicy public' "$G/deps/qf/ObjectQueueFabric.cls" || { echo "FAIL MI senders not in MI mode (dev24)"; exit 1; }
echo "PASS MI senders use ChatGPT's bounded history in MI mode, with ChatGPT's sender policy (dev24, dev25)"
mkdir -p "$W/qfm"
out=$(REXX_PATH="$KP" LD_LIBRARY_PATH="$KL" "$B/runtime/oorexx/bin/rexx" "$G/tests/test_qf_sender_memory.rex" "$W/qfm" 2>&1) || true
echo "$out" | tail -1
echo "$out" | grep -q '^RESULT PASS$' || { echo "$out"; echo "FAIL the Queue Fabric sender memory test (dev24: MI mode, ChatGPT bounded history)"; exit 1; }
# dev25: Queue Fabric v0.9-dev8 (ChatGPT) taken whole, F14's renewals gone, deadlines on ChatGPT's monotonic clock
grep -q 'TRANSFER_RECEIPT_MISMATCH' "$G/deps/qf/ObjectQueueChannels.cls" && grep -q 'MI recovery refused' "$G/deps/qf/ObjectQueueFabric.cls" || { echo "FAIL Queue Fabric is not v0.9-dev8 (dev25)"; exit 1; }
! grep -Eq 'FABRIC_LIFE|ran *>= *100' "$G/host/grid-mn-agent.rex" "$G/host/grid-mn-jobs.rex" || { echo "FAIL an F14 renewal is still in the MI senders (dev25)"; exit 1; }
grep -q "::requires 'QueueXtpMonotonicClock.cls'" "$G/deps/qf/QueueXtpSessionWire.cls" && [ -f "$G/deps/qf/QueueXtpMonotonicClock.cls" ] && [ -f "$G/deps/qf/monotonic-linux-x86_64.bridge.json" ] || { echo "FAIL the wire is not on the monotonic clock (dev25)"; exit 1; }
grep -q 'monotonic-linux-x86_64.bridge.json' "$G/installer/verify_image.py" && grep -q 'bridge.json' "$G/scripts/build_grid_mn_initramfs.sh" || { echo "FAIL the MI image does not carry the monotonic clock's bridge (dev25)"; exit 1; }
grep -q '^PASS G6 grid from real MI images' evidence/g6-image-grid-dev25.log && grep -q '^PASS no child process' evidence/g6-image-grid-dev25.log || { echo "FAIL dev25 image grid evidence"; exit 1; }
grep -q '^PASS agent restarted on its own Queue Fabric root' evidence/g6-image-grid-soak-dev25.log && grep -q '^PASS G6 grid from real MI images' evidence/g6-image-grid-soak-dev25.log || { echo "FAIL dev25 soak and restart evidence"; exit 1; }
! grep -q 'removeTree(sourceRoot)' "$G/host/grid-mn-agent.rex" || { echo "FAIL the MI agent still deletes its Queue Fabric root (dev25)"; exit 1; }
grep -q 'if mgr == .nil then do' "$G/host/QueueXtpRequestHandler.cls" && grep -q "taken = mgr~get(peer\['dest_queue'\], admin)" "$G/host/QueueXtpRequestHandler.cls" || { echo "FAIL the receiver does not keep one manager (dev25)"; exit 1; }
grep -q '^PASS qualification: 30000 native XTP sends' evidence/g6-qualify-30000.log || { echo "FAIL the 30000-send qualification evidence (dev25)"; exit 1; }
grep -q "^PASS 30000 sends acknowledged" evidence/g6-qualify-30000.log && grep -q "^PASS nothing pending on the transmission queue at the end (depth 0)" evidence/g6-qualify-30000.log && grep -q "served 1500 ms" evidence/g6-receiver-per-request-comparison.log || { echo "FAIL dev25 qualification detail"; exit 1; }
echo "PASS Queue Fabric v0.9-dev8, no F14, monotonic deadlines (dev25)"
grep -q 'EXIT-TEST PASS' evidence/exit-test-f14.log || { echo "FAIL F14 rehearsal evidence (dev21, kept as history: F14 is gone in dev25)"; exit 1; }
grep -q 'G54-TEST PASS' evidence/g54-test-ed209t-g6h.log || { echo "FAIL G5.4 rehearsal evidence (dev21)"; exit 1; }
grep -q 'GRID: every MI registered with heartbeat acks' evidence/apply-g54-ed209t-g6h.log && grep -q 'MI MN3-ED209T: unit active' evidence/apply-g54-ed209t-g6h.log || { echo "FAIL three-MI rehearsal evidence (dev21)"; exit 1; }
echo "PASS G5.4 rehearsal evidence (dev21)"
grep -q 'GRID_XTP_FORWARDER_READY .* udp_port=0' evidence/apply-forwarder-ed209t-g6i.log || { echo "FAIL forwarder rehearsal evidence (dev21, F15b)"; exit 1; }
echo "PASS forwarder rehearsal evidence (dev21)"
grep -q 'GRID MEM PARTIAL .* from=GRID.MN.MN1-ED209T' evidence/two-mu-rehearsal.log && grep -q 'MI MN1-ED209U: unit active, registered 1, .* MI links 3/3' evidence/two-mu-rehearsal.log || { echo "FAIL two-MU rehearsal evidence (dev21)"; exit 1; }
echo "PASS two-MU rehearsal evidence (dev21)"
# dev26 (E1): Estate Jobs decider public keys issued at commissioning, derived as OpenSSL derives them
out=$(REXX="$B/runtime/oorexx/bin/rexx" LD_LIBRARY_PATH="$B/runtime/oorexx/lib" bash "$G/tests/test_estate_decider_keys.sh" 2>&1) || true
echo "$out" | tail -2
echo "$out" | grep -q '^RESULT pass=17 fail=0$' || echo "$out" | grep -q '^SKIP openssl not found' || { echo "FAIL Estate Jobs decider keys (dev26)"; exit 1; }
grep -q 'estate_decider_keys.rex' "$G/installer/build_host.sh" && grep -q 'GRID_GUEST_DECIDER_KEYS_FILE' "$G/scripts/build_grid_mn_initramfs.sh" && grep -q 'estate_decider_keys_public_mode_644_lists_this_mi' "$G/installer/verify_image.py" || { echo "FAIL decider keys not wired into the image build (dev26)"; exit 1; }
grep -q '^PASS both images carry the same Estate Jobs decider keys' evidence/g6-image-grid-dev26.log && grep -q '^PASS G6 grid from real MI images' evidence/g6-image-grid-dev26.log || { echo "FAIL dev26 image grid evidence"; exit 1; }
[ -f tests/qualify/receiver-growth/README.md ] && grep -q '0.25' tests/qualify/receiver-growth/README.md || { echo "FAIL receiver growth findings (dev26)"; exit 1; }
echo "PASS Estate Jobs decider keys issued at commissioning (dev26)"
# dev27 (S1): the MU receiver runs in Queue Fabric MI mode on its own root and is renewed by receipt count (stopgap for H7)
grep -q 'QF_XTP_RECEIVER_RECEIPTS' "$G/host/QueueXtpRequestHandler.cls" && grep -q 'QF XTP HANDLER RENEW' "$G/host/QueueXtpRequestHandler.cls" || { echo "FAIL S1 receiver (dev27)"; exit 1; }
grep -q 'QF_XTP_ROOT="$GRID_ROOT/qf-mu-receiver"' "$G/scripts/grid_mu_xtp_server.sh" && grep -q 'QF_XTP_RECEIVER_RECEIPTS:-8192' "$G/scripts/grid_mu_xtp_server.sh" && grep -q 'QF_XTP_RECEIPT_RENEW:-2048' "$G/scripts/grid_mu_xtp_server.sh" || { echo "FAIL S1 MU settings (dev27)"; exit 1; }
grep -q 'QF_XTP_RECEIVER_RECEIPTS","1024"' "$G/guest/init-grid.c" || { echo "FAIL S1 MI settings (dev27)"; exit 1; }
! grep -n 'rm -rf.*qf-mu\|removeTree.*qf-mu' "$G/scripts/"*.sh "$G/host/"*.rex "$G/host/"*.cls >/dev/null || { echo "FAIL something deletes a Queue Fabric root (dev27)"; exit 1; }
grep -q '^PASS MU receiver in MI mode on its own root, no traffic.log, renewed' evidence/g6-image-grid-dev27.log && grep -q '^PASS G6 grid from real MI images' evidence/g6-image-grid-dev27.log || { echo "FAIL dev27 image grid evidence"; exit 1; }
grep -q '^FRAME i=60000 rss_kb=98180 receipts=2000' evidence/g6-receiver-s1-60000.log || { echo "FAIL S1 60000-delivery evidence (dev27)"; exit 1; }
grep -q '^PASS qualification: 30000 native XTP sends' evidence/g6-qualify-30000-s1.log && grep -q 'receiver receipts=8192 renew=2048' evidence/g6-qualify-30000-s1.log || { echo "FAIL S1 30000-send qualification evidence (dev27)"; exit 1; }
grep -q '^STEP 2B check' "$B/orders/G6_A.order" || { echo "FAIL G6_A order lacks the S1 check (dev27)"; exit 1; }
echo "PASS MU receiver stopgap S1 (dev27)"
# dev28: D7 (STORE-GET on the MU receiver) and the deployer's --rollback / --reactivate
grep -q 'export REXX_PATH="${REXX_PATH:+$REXX_PATH:}$PKG/deps/storage"' "$G/scripts/grid_mu_xtp_server.sh" || { echo "FAIL D7: Storage Fabric classes not on the MU receiver's REXX_PATH (dev28)"; exit 1; }
# (dev28 checked ED209M's release ed209m-g6-2; dev29 names ed209m-g7-1, checked below)
out=$(REXX_PATH="$B/runtime/oorexx/bin" LD_LIBRARY_PATH="$B/runtime/oorexx/lib" "$B/runtime/oorexx/bin/rexx" "$B/tests/test_grid_plan.rex" "$B" 2>&1) || true
echo "$out" | grep -q '^PASS dev28: too little room under /var/lib stops the step' && echo "$out" | grep -q '^PASS dev28: --rollback switches to the previous release' && echo "$out" | grep -q '^PASS dev28: --reactivate switches back to grid_release' && echo "$out" | grep -q '^RESULT pass=[0-9]* fail=0$' || { echo "FAIL rollback/reactivate plan (dev28)"; echo "$out" | grep FAIL; exit 1; }
grep -q '^PASS the job read a Storage Fabric file through the MU receiver (STORE-GET, G5.4 path)' evidence/g6-image-grid-dev28.log && grep -q '^PASS G5.4 split job (examples/g54)' evidence/g6-image-grid-dev28.log && grep -q '^PASS G6 grid from real MI images' evidence/g6-image-grid-dev28.log || { echo "FAIL dev28 image grid evidence"; exit 1; }
echo "PASS D7 and rollback (dev28)"
# dev29 (G7): the versioned platform and its local slots; the sites; the G7 release names
# (dev29 checked the release names ed209m-g7-1 and ed209a-g7-1, platform_version 1.0; dev33: g7-3 and 1.1, checked below)
grep -q '^grid_site=us-newyork$' "$B/etc/nodes/ed209m.conf" && grep -q '^grid_site=uk-london$' "$B/etc/nodes/ed209a.conf" || { echo "FAIL G7 sites (dev29)"; exit 1; }
grep -q '^slots 1$' "$G/PLATFORM" && grep -q '^platform_version 1.4$' "$G/PLATFORM" && grep -q '^arch x86_64$' "$G/PLATFORM" && grep -q "::constant GUEST_ARCH 'x86_64'" "$B/src/NdSteps.cls" || { echo "FAIL the kit's PLATFORM and the deployer's GUEST_ARCH disagree (dev29)"; exit 1; }
grep -q '/boot/platform-check.rex' "$G/guest/init-grid.c" && grep -q 'NEWSHELL_PROFILE","MI"' "$G/guest/init-grid.c" && grep -q 'GRID PLATFORM REFUSED' "$G/host/QueueXtpRequestHandler.cls" || { echo "FAIL init or the MU lacks the G7 platform check (dev29)"; exit 1; }
mkdir -p "$W/nshk" "$W/pt"; tar -xzf "$B/newshell/newshell-kit.tar.gz" -C "$W/nshk"
grep -q '^newshell_llm v0.1-dev14 agent kit dev9' "$B/newshell/KIT.txt" && [ -f "$W/nshk/opt/newshell/src/ShellPlatform.cls" ] && [ -f "$W/nshk/opt/newshell/src/Process.cls" ] || { echo "FAIL the bundle's NewShell kit is not dev9 with the MI profile (dev29)"; exit 1; }
out=$(REXX_PATH="$G/host:$B/runtime/oorexx/bin" LD_LIBRARY_PATH="$B/runtime/oorexx/lib:$W/nshk/opt/newshell/lib" "$B/runtime/oorexx/bin/rexx" "$G/tests/test_platform.rex" "$W/pt" "$W/nshk/opt/newshell/src" 2>&1) || true
echo "$out" | tail -1
plat="$out"
echo "$out" | grep -q '^RESULT pass=28 fail=0$' || { echo "$out" | grep -v '^PASS' | tail -20; echo "FAIL the platform slot test (dev29: 24 checks; dev30: 28)"; exit 1; }
out=$(bash "$G/tests/test_resolve_qemu.sh" 2>&1) || true
echo "$out" | tail -1
echo "$out" | grep -q '^RESULT PASS$' || { echo "$out"; echo "FAIL the QEMU choice test (dev29)"; exit 1; }
out=$(REXX_PATH="$B/runtime/oorexx/bin" LD_LIBRARY_PATH="$B/runtime/oorexx/lib" "$B/runtime/oorexx/bin/rexx" "$B/tests/test_grid_plan.rex" "$B" 2>&1) || true
for c in 'dev29 (G7): the stage is built for the node file' 'dev29 (G7): no grid_site stops the step' 'dev29 (G7): a malformed grid_site stops the step' 'dev29 (G7): RHEL: qemu-kvm on x86_64; nothing on aarch64' 'dev29 (G7): Debian, SUSE, Alpine on aarch64: the x86_64 emulator'; do
  echo "$out" | grep -q "^PASS $c" || { echo "FAIL G7 plan check missing: $c"; echo "$out" | grep FAIL; exit 1; }; done
grep -q '^PASS G7 grid from real MI images' evidence/g7-image-grid-dev29.log && grep -q '^PASS an MI declaring slot contract 2 is refused by the MU' evidence/g7-image-grid-dev29.log \
  && grep -q '^PASS MN1 PLATFORM READY platform=rexxos-mi-qemu-linux version=1.0 slots=1' evidence/g7-image-grid-dev29.log && grep -q '^PASS the MIs run with init-grid.c' evidence/g7-image-grid-dev29.log \
  && grep -q '^PASS G5.4 split job (examples/g54)' evidence/g7-image-grid-dev29.log || { echo "FAIL G7 image grid evidence (dev29)"; exit 1; }
grep -q '^ORDER G7_A$' "$B/orders/G7_A.order" && grep -q 'PLATFORM READY platform=rexxos-mi-qemu-linux version=1.1 slots=1 arch=x86_64 zone=US site=us-newyork' "$B/orders/G7_A.order" && grep -q 'G54-TEST PASS' "$B/orders/G7_A.order" || { echo "FAIL order G7_A (dev29)"; exit 1; }
! grep -v '^#' "$B/orders/G7_A.order" | grep -Eiq 'firewall-cmd|iptables|sshd|reboot|setenforce|systemctl enable|rexxos-mu-forwarder|/etc/grid/commissioning|--grid-keys' || { echo "FAIL order G7_A names a guarded word (dev29)"; exit 1; }
echo "PASS the G7 platform: versioned, every local slot, the MIs' machine; order G7_A (dev29)"
# dev30 (G7.1): slot contract 1 is a core every platform meets and a profile per platform, so a second platform
# (ChatGPT's rexxos-mi-native) can meet it; the kit and the releases are versioned for it
# (dev30 named releases g7-2 and kit 0.1-dev15-g7.1; dev33 moves them to g7-3 and 0.1-dev16-g7.2, checked below)
grep -q '^grid_release=ed209m-g13-2$' "$B/etc/nodes/ed209m.conf" && grep -q '^grid_release=ed209a-g12-1$' "$B/etc/nodes/ed209a.conf" || { echo "FAIL G9 release names (dev35; dev39: ed209m-g9-3; dev40: g10-1)"; exit 1; }
grep -q '^kit 0.1-dev19-g13$' "$G/PLATFORM" && grep -q '^EXPECT kit 0.1-dev16-g7.2$' "$B/orders/G7_A.order" && grep -q '^EXPECT releases/ed209m-g7-3$' "$B/orders/G7_A.order" || { echo "FAIL the G7.2 kit version (dev33)"; exit 1; }
grep -q '^::class RexxOSLinuxProfile public' "$G/host/RexxOSPlatform.cls" && grep -q '::method addProfile class' "$G/host/RexxOSPlatform.cls" && grep -q 'PLATFORM NOTE' "$G/host/platform-check.rex" || { echo "FAIL the core and the Linux profile (dev30)"; exit 1; }
for c in 'rexxos-mi-native: core slots only, no Linux environment: passes, with a note' "rexxos-mi-native's own profile, registered with addProfile, is applied" 'rexxos-mi-native without built_at: the core refuses it' 'back to rexxos-mi-qemu-linux: every slot again'; do
  echo "$plat" | grep -qF "PASS $c" || { echo "FAIL G7.1 platform check missing: $c"; exit 1; }; done
grep -q '^PASS G7 grid from real MI images' evidence/g7-1-image-grid-dev30.log && grep -q '^PASS MN1 PLATFORM READY platform=rexxos-mi-qemu-linux version=1.0 slots=1' evidence/g7-1-image-grid-dev30.log \
  && grep -q '^PASS an MI declaring slot contract 2 is refused by the MU' evidence/g7-1-image-grid-dev30.log || { echo "FAIL G7.1 image grid evidence (dev30)"; exit 1; }
echo "PASS G7.1: a core and a profile; rexxos-mi-native can meet slot contract 1 (dev30)"
# dev31: the booted grid test (the RexxOS kernel, init-grid.c as PID 1, QEMU, a TAP on the MU bridge), its kernel and receipt
# (dev31 checked a bundled test kernel and its receipt; dev32 bundles none: see below)
bash -n "$B/tests/qualify/it_boot_grid.sh" && bash -n "$B/tests/qualify/boot_grid.sh" && grep -q 'rdinit=/init' "$B/tests/qualify/it_boot_grid.sh" && grep -q 'ip netns del' "$B/tests/qualify/it_boot_grid.sh" \
  && ! grep -Eq 'systemctl|firewall-cmd|iptables|/etc/grid/commissioning' "$B/tests/qualify/it_boot_grid.sh" "$B/tests/qualify/boot_grid.sh" || { echo "FAIL the booted grid test scripts (dev31)"; exit 1; }
E=evidence/g7-1-boot-grid-tcg-dev31.log
grep -q '^PASS G7.1 booted grid: one MU, 2 MI(s), the RexxOS kernel and init-grid.c' $E && grep -q '^PASS MN2-ED209A init-grid.c ran the platform check before its agents: PLATFORM READY' $E \
  && grep -q '^PASS MI to MI: GRID LINK UP' $E && ! grep -q '^FAIL' $E || { echo "FAIL booted grid evidence (dev31)"; exit 1; }
echo "PASS the booted grid: kernel, init, platform check, registration, heartbeat, MI-to-MI link (dev31)"
# dev32: no kernel in the bundle.  dev31's was said to be 6.12.111 from kernel.org and was Ubuntu's 6.8.12 built in
# Claude's workspace (Claude's error).  boot_grid.sh builds 6.12.111 on the test machine from the signature-checked
# source with fixed build stamps and writes its provenance, or boots a GRID_KERNEL the caller names as the caller's.
[ ! -e "$B/tests/qualify/kernel" ] || { echo "FAIL dev32 bundles no kernel"; exit 1; }
QB="$B/tests/qualify/boot_grid.sh"
grep -q 'installer/fetch_verified_kernel_source.sh" "$KV" "$KD" --apply' "$QB" && grep -q 'KBUILD_BUILD_TIMESTAMP=' "$QB" && grep -q 'KBUILD_BUILD_USER=rexxos KBUILD_BUILD_HOST=rexxos-build' "$QB" \
  && grep -q 'rexxos-kernel.provenance' "$QB" && grep -q 'bzimage_sha256=' "$QB" && grep -q "provenance: the caller's, not checked here" "$QB" && grep -q 'GRID_KERNEL_VERSION:-6.12.111' "$QB" \
  || { echo "FAIL the boot test's kernel: fetched, verified, built with fixed stamps, provenance written (dev32)"; exit 1; }
grep -q '^KERNEL VERSION 6.8.12 (root@vm)' evidence/g7-1-boot-grid-tcg-dev32.log && grep -q '^PASS G7.1 booted grid: one MU, 1 MI(s), kernel 6.8.12 (root@vm) and init-grid.c' evidence/g7-1-boot-grid-tcg-dev32.log \
  && ! grep -q '^FAIL' evidence/g7-1-boot-grid-tcg-dev32.log || { echo "FAIL dev32 boot evidence names its kernel"; exit 1; }
echo "PASS the boot test bundles no kernel, builds a verified one or names the caller's, and says which kernel booted (dev32)"
# dev33 (G7.2, REQ-00011423): QueueXtpSessionService~stop could never run while run served (run is guarded and loops,
# and stop, served and refused were guarded); found and proved by Claude (Opus 5.5), node-deploy chat.  Latent in the
# field (systemd ends the process); the emulator (rexxos_grid_emulator dev26) receives through this class and stops it.
bash "$G/tests/test_session_service_stop.sh" || { echo "FAIL the G7.2 session service stop (dev33)"; exit 1; }
grep -q '^platform_version 1.4$' "$G/PLATFORM" && grep -q '^slots 1$' "$G/PLATFORM" && grep -q 'PLATFORM READY platform=rexxos-mi-qemu-linux version=1.1 slots=1' "$B/orders/G7_A.order" \
  && grep -q 'version=1.4 slots=1 arch=x86_64 zone=UK site=uk-london contract=1' "$B/tests/qualify/it_boot_grid.sh" || { echo "FAIL G7.2 platform_version 1.1, slot contract still 1 (dev33)"; exit 1; }
grep -q '^SAME the emulator.s copy is the G7.2 kit file' evidence/g7-2-session-service-stop-dev33.log && grep -q '^QF XTP SESSION SERVICE STOPPED served=20 refused=0' evidence/g7-2-session-service-stop-dev33.log \
  && grep -q '^PASS unit_xtpqf: two tasks' evidence/g7-2-session-service-stop-dev33.log && grep -q '^RESULT pass=16 fail=0' evidence/g7-2-session-service-stop-dev33.log || { echo "FAIL G7.2 stop evidence (dev33)"; exit 1; }
E=evidence/g7-2-image-grid-dev33.log
grep -q '^PASS G7 grid from real MI images' $E && grep -q '^PASS MN1 PLATFORM READY platform=rexxos-mi-qemu-linux version=1.1 slots=1' $E \
  && grep -q '^PASS the MU registered MN2-ED209A with its platform (version 1.1, slot contract 1)' $E && ! grep -q '^FAIL' $E || { echo "FAIL G7.2 image grid evidence (dev33)"; exit 1; }
echo "PASS G7.2: the kit's session service stops while serving; platform_version 1.1 (dev33)"
# dev34 (grid kit G8, 22 Dec 2026): SERVICE MIs.  Tom: "Want to be able to get cornerman running in a mi on newyork1".
out=$(bash "$G/tests/test_service_mi.sh" 2>&1) || true
echo "$out" | tail -1
echo "$out" | grep -q '^RESULT PASS$' || { echo "$out" | grep -v '^PASS' | head -20; echo "FAIL the kit's service MI test (dev34)"; exit 1; }
[ "$(echo "$out" | grep -c '^PASS')" -ge 37 ] || { echo "FAIL the kit's service MI test ran fewer than 37 checks (dev34: 25; dev35: 37)"; exit 1; }
kitsvc="$out"
out=$(REXX_PATH="$B/src:$B/runtime/oorexx/bin" LD_LIBRARY_PATH="$B/runtime/oorexx/lib" "$B/runtime/oorexx/bin/rexx" "$B/tests/test_service_forward.rex" "$B" 2>&1) || true
echo "$out" | tail -1
echo "$out" | grep -q '^RESULT pass=[0-9]* fail=0$' || { echo "$out" | grep -v '^PASS' | head -20; [ -f /tmp/fwdtest-last.err ] && tail -20 /tmp/fwdtest-last.err; echo "FAIL the service forward plan test (dev34)"; exit 1; }
out=$(sh "$B/tests/test_service_layer.sh" "$B" 2>&1) || true
echo "$out" | grep -E '^(SKIP|NOTE|RESULT)' 
echo "$out" | grep -q '^RESULT PASS$' || { echo "$out" | grep -v '^PASS' | head -20; echo "FAIL the service layer test (dev34)"; exit 1; }
svclayer="$out"
grep -q '^ORDER G8_A$' "$B/orders/G8_A.order" && grep -q '^EXPECT releases/ed209m-g8-1$' "$B/orders/G8_A.order" && grep -q '^EXPECT kit 0.1-dev17-g8$' "$B/orders/G8_A.order" \
  && grep -q '^EXPECT ip_forward=0$' "$B/orders/G8_A.order" && ! grep -q -- '--service-forward' "$B/orders/G8_A.order" || { echo "FAIL order G8_A (dev34)"; exit 1; }
grep -q "' --service-forward'" "$B/order_run.rex" || { echo "FAIL order_run's guard does not refuse --service-forward (dev34)"; exit 1; }
grep -q '^grid_service=cornerman$' "$B/etc/nodes/ed209m.conf" && grep -q '^grid_service_mi=MN3-ED209M$' "$B/etc/nodes/ed209m.conf" && ! grep -q '^grid_service' "$B/etc/nodes/ed209a.conf" || { echo "FAIL the service MI in the node files (dev34)"; exit 1; }
(cd "$B/mibuild/src" && echo "$(sed -n 's/^sha256=//p' ../recipes/cornerman-native.recipe)  cornerman-native-src.tar.gz" | sha256sum -c --quiet) || { echo "FAIL the native source tar is not the one the recipe pins (dev34)"; exit 1; }
for E in evidence/g8/boot-service-9p.log evidence/g8/boot-service-virtiofs-appended-layers.log; do
  grep -q '^PASS G8 service MI: Cornerman dev26 in a booted MI' $E && grep -q 'listen ACCEPTING port 443' $E && grep -q '^PASS boot 2: the client registered in boot 1 is known after the power cut' $E \
    && grep -q '^PASS secrets share: nothing written by the MI' $E && ! grep -q '^FAIL' $E || { echo "FAIL booted service MI evidence $E (dev34)"; exit 1; }
done
grep -q 'transport=9p' evidence/g8/boot-service-9p.log && grep -q 'transport=virtiofs' evidence/g8/boot-service-virtiofs-appended-layers.log && grep -q 'layers appended as the deployer appends them: cornerman-native cornerman-dev26' evidence/g8/boot-service-virtiofs-appended-layers.log \
  || { echo "FAIL the two share transports in the evidence (dev34)"; exit 1; }
grep -q 'check: 7 ELF file(s), every NEEDED found' evidence/g8/mi-build-cornerman-native.log && grep -q 'LAYER .*cornerman-native.cpio' evidence/g8/mi-build-cornerman-native.log || { echo "FAIL the native layer build evidence (dev34)"; exit 1; }
echo "PASS G8: service MIs (init, shares over 9p or virtiofs, service NIC, layers, forward step planned only on request) (dev34)"
# dev35 (grid kit G9, 22 Dec 2026): a service's check runs first; exits named norestart are not started again.
# Cornerman dev27 (its selftest, its tools/mi/MANIFEST.txt) is the service of ED209M's MN3.
for c in 'G9 check exits 0: the program starts; it exits 0 (stopped on purpose): not started again' 'G9 check exits 1: the service is NOT STARTED and the program never ran' 'G9 exit status 1 is in norestart: one start only' 'G9 another status (7) keeps the G8 rule' 'no check and no norestart line: exactly G8'; do
  echo "$kitsvc" | grep -qF "PASS $c" || { echo "FAIL G9 kit check missing: $c"; exit 1; }; done
for c in 'dev35: check and norestart lines, after dir and before run' 'no check= and no norestart=: etc/grid/service is as dev34 wrote it'; do
  echo "$svclayer" | grep -qF "PASS $c" || { echo "FAIL dev35 service layer check missing: $c"; exit 1; }; done
if [ -f "${ALCHEMY_REPO_ROOT:-/nonexistent}/packages/oorexx_cornerman_v0.1-dev45/integration.json" ]; then
  for c in 'MANIFEST C5:' 'MANIFEST C2:' 'MANIFEST C4: workdir' 'MANIFEST C4: its two norestart' 'MANIFEST C1:' 'MANIFEST C6/C7:'; do
    echo "$svclayer" | grep -qF "PASS $c" || { echo "FAIL the layer against Cornerman's own MI manifest: $c"; echo "$svclayer" | grep -v '^PASS' | head; exit 1; }; done
  echo "$svclayer" | grep -qF "PASS dev36: the manifest's" || { echo "FAIL the manifest's mail lines must not be in the definition (dev36)"; exit 1; }
  echo "PASS the Cornerman dev45 layer agrees with the package's tools/mi/MANIFEST.txt; mail is a node's line (dev35, dev36)"
fi
grep -q '^layer=cornerman-dev45$' "$B/services/cornerman.service" && grep -q '^check=/usr/local/bin/rexx cornerman.rex selftest --config /etc/cornerman/cornerman.conf$' "$B/services/cornerman.service" && grep -q '^norestart=0 1$' "$B/services/cornerman.service" \
  && grep -q '^grid_service_layers=cornerman-native libffi cornerman-dev45$' "$B/etc/nodes/ed209m.conf" || { echo "FAIL the Cornerman service definition (dev35: dev27; dev36: dev28; dev39: dev29)"; exit 1; }
grep -q '^ORDER G9_A$' "$B/orders/G9_A.order" && grep -q '^EXPECT releases/ed209m-g9-1$' "$B/orders/G9_A.order" && grep -q '^EXPECT kit 0.1-dev18-g9$' "$B/orders/G9_A.order" && grep -q '^EXPECT SERVICE cornerman CHECK PASS' "$B/orders/G9_A.order" \
  && grep -q '^EXPECT "version":"0.1-dev27"$' "$B/orders/G9_A.order" && grep -q '^EXPECT forward unit=active$' "$B/orders/G9_A.order" || { echo "FAIL order G9_A (dev35)"; exit 1; }
! grep -v '^#' "$B/orders/G9_A.order" | grep -Eiq 'firewall-cmd|iptables| nft |sshd|reboot|setenforce|systemctl enable|systemctl (start|stop|restart)|rexxos-mu-forwarder|/etc/grid/commissioning|--grid-keys|--service-forward' || { echo "FAIL order G9_A names a guarded word or changes a unit (dev35)"; exit 1; }
[ -f "$K/ed209_rexxos_machine_install_candidate3_g5/CHANGES-G9.md" ] || { echo "FAIL the kit has no CHANGES-G9.md (dev35)"; exit 1; }
for E in evidence/g9/boot-service-9p.log evidence/g9/boot-service-virtiofs.log; do
  grep -q '^PASS G9 service MI: Cornerman dev27 in a booted MI' $E && grep -q '^PASS boot 1 (G9): the check ran first' $E && grep -q '^PASS boot 2 (G9): listener.stop: SERVICE cornerman STOPPED program=/usr/local/bin/rexx status=0; not started again' $E \
    && grep -q '^PASS boot 2 (G9): 40 s later the listener is still stopped' $E && grep -q '^PASS boot without access.key (G9): selftest FAIL' $E && grep -q '^PASS boot without access.key (G9): the MI still registered and heartbeats' $E \
    && grep -q '^PASS boot 2: the client registered in boot 1 is known after the power cut' $E && ! grep -q '^FAIL' $E || { echo "FAIL booted G9 service MI evidence $E (dev35)"; exit 1; }
done
grep -q 'transport=9p' evidence/g9/boot-service-9p.log && grep -q 'transport=virtiofs' evidence/g9/boot-service-virtiofs.log || { echo "FAIL the two share transports in the G9 evidence (dev35)"; exit 1; }
echo "PASS G9: the service's check first, norestart exits, Cornerman dev27 with its selftest; order G9_A (dev35)"
# dev36 (22 Dec 2026): Cornerman dev28 and a node's own configuration lines.  Tom: "lets set up a test mailer on
# newyork1 using our code first.  That will let us isolate our issues."
for c in "dev36: --conf lines end the configuration file and are recorded in the layer's manifest" 'dev36: a layer built without --conf records none' 'refused: --conf of a key the definition already sets (listen)' 'refused: --conf with a shell character in the value'; do
  echo "$svclayer" | grep -qF "PASS $c" || { echo "FAIL dev36 service layer check missing: $c"; exit 1; }; done
out=$(REXX_PATH="$B/runtime/oorexx/bin" LD_LIBRARY_PATH="$B/runtime/oorexx/lib" "$B/runtime/oorexx/bin/rexx" "$B/tests/test_grid_plan.rex" "$B" 2>&1) || true
for c in "dev36: a layer built without the node's configuration line stops the step, and the stop names the option" 'dev36: a layer built with another mail line than the node file names stops the step' 'dev36: layer and node file agree: the plan names the line (mail=OUTBOX, a test mailer)' 'dev36: a layer built with a test mailer cannot go on a node whose file does not name it'; do
  echo "$out" | grep -qF "PASS $c" || { echo "FAIL dev36 plan check missing: $c"; echo "$out" | grep FAIL | head; exit 1; }; done
grep -q '^grid_service_conf=mail=OUTBOX$' "$B/etc/nodes/ed209m.conf" && ! grep -q '^grid_service_conf' "$B/etc/nodes/ed209a.conf" && ! grep -q -E '^conf.line=(mail|submit)' "$B/services/cornerman.service" || { echo "FAIL the test mailer is ED209M's line only, and not the definition's (dev36)"; exit 1; }
grep -q '^ORDER G9_B$' "$B/orders/G9_B.order" && grep -q '^EXPECT releases/ed209m-g9-2$' "$B/orders/G9_B.order" && grep -q '^EXPECT service-conf mail=OUTBOX$' "$B/orders/G9_B.order" && grep -q '^EXPECT "version":"0.1-dev28"$' "$B/orders/G9_B.order" \
  && grep -q '^EXPECT selftest NOTE mail OUTBOX test mailer: mail is not sent$' "$B/orders/G9_B.order" && grep -q '^EXPECT 700 root /var/lib/rexxos-service/cornerman/state/testmail$' "$B/orders/G9_B.order" || { echo "FAIL order G9_B (dev36)"; exit 1; }
! grep -v '^#' "$B/orders/G9_B.order" | grep -Eiq 'firewall-cmd|iptables| nft |sshd|reboot|setenforce|systemctl enable|systemctl (start|stop|restart)|rexxos-mu-forwarder|/etc/grid/commissioning|--grid-keys|--service-forward' || { echo "FAIL order G9_B names a guarded word or changes a unit (dev36)"; exit 1; }
! grep -v '^#' "$B/orders/G9_B.order" | grep -Eq '(cat|head|tail|grep|less|more|sed|awk) [^|;]*testmail/' || { echo "FAIL order G9_B reads a test mail: a sign-in link is the person's own (dev36)"; exit 1; }
for E in evidence/g10/boot-service-testmail-9p.log evidence/g10/boot-service-testmail-virtiofs.log; do
  grep -q '^PASS G9 service MI: Cornerman dev28 in a booted MI with its test mailer' $E && grep -q '^PASS boot 2 (test mailer): POST /signin answered 200 and the mail is a file on the MU.s state share' $E \
    && grep -q '^PASS boot 2 (test mailer): confirming the link signs the person in' $E && grep -q '^PASS boot 2 (test mailer): the link works once' $E \
    && grep -q '^PASS boot 2 (G9): listener.stop' $E && grep -q '^PASS boot without access.key (G9): selftest FAIL' $E && ! grep -q '^FAIL' $E || { echo "FAIL booted test mailer evidence $E (dev36)"; exit 1; }
  ! grep -q -E 'signin/confirm\?t=[A-Za-z0-9]' $E || { echo "FAIL a sign-in token is in the evidence $E (dev36)"; exit 1; }
done
grep -q 'transport=9p' evidence/g10/boot-service-testmail-9p.log && grep -q 'transport=virtiofs' evidence/g10/boot-service-testmail-virtiofs.log || { echo "FAIL the two share transports in the dev36 evidence"; exit 1; }
echo "PASS dev36: Cornerman dev28; a node's own configuration lines, named in the node file and built into the layer; the test mailer signs a person in from a file on the MU; order G9_B"
# dev37 (23 Dec 2026): ED209F (london1), approved by Tom as a node on 22 Dec 2026: a lone MU with one plain MI,
# on a node that serves rasenfalcon.com with its own ooRexx.  Only the steps newshell and grid are for that node.
for c in 'dev37 ED209F: no grid keys are planned without --grid-keys' 'dev37 ED209F: with --grid-keys the plan makes the keys for MU-ED209F and installs release ed209f-m13-1' 'dev46 ED209F: a lone MU: no forwarder between MUs, no share exported for a peer, no port forwarded' "dev46 ED209F: no mail release without Tom's secrets folder, and the deployer does not make it" 'dev46 ED209F: MN1 is the mail server' 'dev46 (kit G12): the user of the one MI is made' 'dev46 (kit G12): a user that is there is not made again' 'dev37 ED209F: the plan has no STOP'; do
  echo "$out" | grep -qF "PASS $c" || { echo "FAIL dev37/dev46 plan check missing: $c"; echo "$out" | grep FAIL | head; exit 1; }; done
F="$B/etc/nodes/ed209f.conf"
grep -q '^grid_mu=MU-ED209F$' "$F" && grep -q '^grid_mis=1$' "$F" && grep -q '^grid_site=uk-london$' "$F" && grep -q '^grid_release=ed209f-m13-1$' "$F" && grep -q '^grid_commission=g54$' "$F" && grep -q '^grid_service=mail$' "$F" || { echo "FAIL the ED209F node file (dev37, dev46)"; exit 1; }
! grep -v '^#' "$F" | grep -q -E '^(grid_peers|grid_forwarder|service_forward_iface|grid_authority_import)' || { echo "FAIL ED209F is a lone MU and forwards no port yet: a peer, forwarder or forward key is set (dev37, dev46)"; exit 1; }
! grep -v '^#' "$F" | grep -q -E '[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+' || { echo "FAIL the ED209F node file holds an address in numbers (dev37: the name only)"; exit 1; }
grep -q "this node has its own ooRexx at /usr/local/bin/rexx; the deployer will not replace it" "$B/src/NdSteps.cls" || { echo "FAIL the guard on a node's own ooRexx (dev37)"; exit 1; }
echo "PASS dev37: ED209F (london1) planned as a lone MU with one MI; keys only with --grid-keys; the node's own ooRexx is not replaced"
# dev38 (23 Dec 2026): oorexx_private=yes.  dev37 named only the steps newshell and grid for london1; they need the
# grid's ooRexx at /opt/rexxos/oorexx, and the oorexx step refused on a node with its own ooRexx.
grep -q '^oorexx_private=yes$' "$F" && grep -q 'sh deploy.sh ed209f --only=oorexx,newshell,grid' "$F" || { echo "FAIL ED209F: oorexx_private=yes and its three steps (dev38)"; exit 1; }
! grep -q '^oorexx_private' "$B/etc/nodes/ed209m.conf" "$B/etc/nodes/ed209a.conf" || { echo "FAIL oorexx_private is for ED209F only (dev38)"; exit 1; }
out=$(REXX_PATH="$B/runtime/oorexx/bin" LD_LIBRARY_PATH="$B/runtime/oorexx/lib" "$B/runtime/oorexx/bin/rexx" "$B/tests/test_fake_rhel.rex" "$B" 2>&1) || true
for c in 'dev37: the STOP names oorexx_private=yes' 'dev37 private ooRexx: no STOP; the runtime is installed at /opt/rexxos/oorexx' 'dev37 private ooRexx: the plan says so' 'dev37 private ooRexx: bin/rexx and the headers are there' "dev37 private ooRexx: the node's /usr/local/bin/rexx is byte for byte as it was; no library path file; ldconfig not run" 'dev37 private ooRexx: a second run plans no change'; do
  echo "$out" | grep -qF "PASS $c" || { echo "FAIL private ooRexx check missing: $c"; echo "$out" | grep FAIL | head; exit 1; }; done
readelf -d "$B/runtime/oorexx/bin/rexx" 2>/dev/null | grep -q 'runpath.*\$ORIGIN/../lib' || { command -v readelf >/dev/null 2>&1 && { echo "FAIL the bundled ooRexx does not find its own libraries (RUNPATH), which a private install needs (dev38)"; exit 1; }; }
echo "PASS dev38: a private ooRexx for a node that has its own (oorexx_private=yes): /usr/local/bin/rexx and the library path are not touched"
# dev39 (23 Dec 2026): Cornerman dev29.  dev16 to dev28 offered client metadata URLs in the OAuth metadata and then
# refused every client that used one; the boot test and the node's order now read that line of the metadata.
if [ -f "${ALCHEMY_REPO_ROOT:-/nonexistent}/packages/oorexx_cornerman_v0.1-dev45/integration.json" ]; then
  echo "$svclayer" | grep -qF "PASS dev39: the optional keys are read from the manifest:" || { echo "FAIL the manifest's optional line (dev39)"; exit 1; }
fi
O="$B/orders/G9_C.order"
for l in 'ORDER G9_C' 'EXPECT releases/ed209m-g9-3' 'EXPECT service-layer cornerman-dev29' 'EXPECT service-conf mail=OUTBOX' 'EXPECT "version":"0.1-dev29"' 'EXPECT clientmeta=1' 'EXPECT forward unit=active'; do
  grep -qxF "$l" "$O" || { echo "FAIL order G9_C lacks: $l (dev39)"; exit 1; }; done
! grep -v '^#' "$O" | grep -Eiq 'firewall-cmd|iptables| nft |sshd|reboot|setenforce|systemctl enable|systemctl (start|stop|restart)|rexxos-mu-forwarder|/etc/grid/commissioning|--grid-keys|--service-forward' || { echo "FAIL order G9_C names a guarded word or changes a unit (dev39)"; exit 1; }
! grep -v '^#' "$O" | grep -Eq '(cat|head|tail|grep|less|more|sed|awk) [^|;]*testmail/' || { echo "FAIL order G9_C reads a test mail (dev39)"; exit 1; }
for t in 9p virtiofs; do E=evidence/g11/boot-service-dev29-$t.log
  grep -q '^PASS G9 service MI: Cornerman dev29 in a booted MI with its test mailer' $E && grep -q "transport=$t" $E && ! grep -q '^FAIL' $E \
    && [ "$(grep -c '^PASS boot [12] (dev39): the OAuth metadata says client_id_metadata_document_supported false' $E)" = 2 ] \
    && grep -q '^PASS boot 2 (test mailer): confirming the link signs the person in' $E && grep -q '^PASS boot without access.key (G9): selftest FAIL' $E || { echo "FAIL booted Cornerman dev29 evidence $E (dev39)"; exit 1; }
  ! grep -q -E 'signin/confirm\?t=[A-Za-z0-9]' $E || { echo "FAIL a sign-in token is in the evidence $E (dev39)"; exit 1; }
done
echo "PASS dev39: Cornerman dev29 in a booted MI; the OAuth metadata offers only what a node can do; order G9_C"
# dev40 (kit G10): a grid job ends when it ends.  Before, every job lasted its whole time limit.
out=$(REXX_PATH="$B/runtime/oorexx/bin" LD_LIBRARY_PATH="$B/runtime/oorexx/lib" REXX="$B/runtime/oorexx/bin/rexx" BUSYBOX="$B/grid/busybox-static-1.36.1-6ubuntu3.1" bash "$G/tests/test_job_timeout.sh" 2>&1) || true
echo "$out" | grep -q '^RESULT PASS$' && [ "$(echo "$out" | grep -c '^PASS')" -ge 14 ] || { echo "$out" | grep -v '^PASS' | head; echo "FAIL the kit's job time limit test (dev40)"; exit 1; }
O="$B/orders/G10_A.order"
for l in 'ORDER G10_A' 'EXPECT releases/ed209m-g10-1' 'EXPECT kit 0.1-dev19-g10' 'EXPECT platform_version 1.4' 'EXPECT service-layer cornerman-dev29' 'EXPECT clientmeta=1' 'EXPECT G54-TEST PASS' 'EXPECT jobs end when they end'; do
  grep -qxF "$l" "$O" || { echo "FAIL order G10_A lacks: $l (dev40)"; exit 1; }; done
! grep -v '^#' "$O" | grep -Eiq 'firewall-cmd|iptables| nft |sshd|reboot|setenforce|systemctl enable|systemctl (start|stop|restart)|rexxos-mu-forwarder|/etc/grid/commissioning|--grid-keys|--service-forward' || { echo "FAIL order G10_A names a guarded word or changes a unit (dev40)"; exit 1; }
! grep -v '^#' "$O" | grep -Eq '(cat|head|tail|grep|less|more|sed|awk) [^|;]*testmail/' || { echo "FAIL order G10_A reads a test mail (dev40)"; exit 1; }
[ -f "$K/ed209_rexxos_machine_install_candidate3_g5/CHANGES-G10.md" ] || { echo "FAIL the kit has no CHANGES-G10.md (dev40)"; exit 1; }
E=evidence/kit-g10/boot-grid-jobs.log
grep -q '^PASS G10 booted grid' $E && [ "$(grep -c '^PASS a short job .* ends when it ends: limit 300 s' $E)" = 2 ] && grep -q '^PASS a job that never ends is killed at its limit' $E && ! grep -q '^FAIL' $E || { echo "FAIL booted G10 job evidence (dev40)"; exit 1; }
echo "PASS dev40: kit G10: a grid job ends when it ends and is killed at its limit; order G10_A"
# dev43 (23 Dec 2026): the mail server, two programs in one service MI.  No node uses it yet.  (dev41 and dev42 had the
# gateway alone, services/smtp-inbound.service; their evidence stays.)
if [ -f "${ALCHEMY_REPO_ROOT:-/nonexistent}/packages/oorexx_imap_v0.1-dev23/integration.json" ]; then
  [ "$(echo "$svclayer" | grep -c '^PASS dev44: ')" = 3 ] || { echo "$svclayer" | grep -i 'dev44\|FAIL'; echo "FAIL the mail layer (dev44)"; exit 1; }
fi
[ ! -e "$B/services/smtp-inbound.service" ] && [ "$(grep -l '^grid_service=mail' "$B"/etc/nodes/*.conf)" = "$B/etc/nodes/ed209f.conf" ] || { echo "FAIL one mail definition, and london1 alone names it (dev43, dev46)"; exit 1; }
for t in 9p virtiofs; do E=evidence/mail-mi/boot-mail-$t.log
  grep -q "^RC=0$" $E && [ "$(grep -c '^PASS' $E)" = 52 ] && ! grep -q '^FAIL' $E && grep -q "transport=$t" $E \
    && [ "$(grep -c '^PASS boot [12]: the reader finds in INBOX the signed mails and no other C01 C09 C12 C15 C16$' $E)" = 2 ] && grep -q '^PASS boot 1: no command of a client puts a mail into INBOX' $E || { echo "FAIL booted mail server evidence $E (dev43)"; exit 1; }; done
echo "PASS dev43: the mail server in a booted MI: mail in over SMTP, read over IMAP, on 9p and on virtiofs, over a power cut"
# dev44 (24 Dec 2026): sending too: submission on 587, and the workers that take mail out.
grep -qx 'setenv=RF_SMTP_SUBMIT_PORT 587' "$B/services/mail.service" && grep -qx 'outbound=25' "$B/services/mail.service" && grep -qx 'ports=25,587,993' "$B/services/mail.service" || { echo "FAIL the mail service definition (dev44)"; exit 1; }
for t in 9p virtiofs; do E=evidence/mail-mi-dev44/boot-mail-$t.log
  grep -q "^RC=0$" $E && [ "$(grep -c '^PASS' $E)" = 118 ] && ! grep -q '^FAIL' $E && grep -q "transport=$t" $E && grep -q '^PASS boot 2: S21 reached another server 1 times' $E \
    && grep -q '^PASS boot 2: S24 reached another server 0 times' $E && grep -q '^PASS boot 2: every mail left over TLS' $E && grep -q '^PASS boot 3: after the power cut no mail is sent twice' $E || { echo "FAIL booted sending evidence $E (dev44)"; exit 1; }; done
echo "PASS dev44: the mail server in a booted MI sends: signed mail of our own people only, over TLS, once, on 9p and on virtiofs"
for t in 9p virtiofs; do E=evidence/smtp-mi/boot-smtp-$t.log
  grep -q "^RC=0$" $E && [ "$(grep -c '^PASS' $E)" = 14 ] && ! grep -q '^FAIL' $E && grep -q "transport=$t" $E && grep -q '^PASS boot 2: the 7 mails of boot 1 are on the state share after the power cut' $E || { echo "FAIL booted mail evidence $E (dev41)"; exit 1; }; done
echo "PASS dev41: the inbound mail receiver in a booted MI, on 9p and on virtiofs; no node uses it yet"
# dev42 (23 Dec 2026): mail stack dev8.2, the duality decided at the gateway, and libffi, without which an MI cannot check a signature.
grep -q '^source=apt:libffi$' "$B/mibuild/recipes/libffi.recipe" && grep -q -- '--with-gcc-arch=x86-64' "$B/mibuild/recipes/libffi.recipe" || { echo "FAIL the libffi recipe (dev42)"; exit 1; }
grep -q "^setenv=RF_SMTP_MAILBOXES .*postmaster@rasenfalcon.com=" "$B/services/mail.service" || { echo "FAIL the mail service definition (dev42)"; exit 1; }
for t in 9p virtiofs; do E=evidence/smtp-mi/boot-smtp-dev8.2-$t.log
  grep -q "^RC=0$" $E && [ "$(grep -c '^PASS' $E)" = 30 ] && ! grep -q '^FAIL' $E && grep -q "transport=$t" $E \
    && [ "$(grep -c '^PASS boot [12]: INBOX has the signed mails and no other: C01 C09 C12 C15 C16 $' $E)" = 2 ] || { echo "FAIL booted mail duality evidence $E (dev42)"; exit 1; }; done
echo "PASS dev42: in a booted MI signed mail is in INBOX, all other accepted mail in INBOX-UNSIGNED, on 9p and on virtiofs; libffi recipe"
# dev45 (24 Dec 2026): kit G11 (QEMU never uses vhost-net, CVE-2026-137688); Cornerman dev36 with second opinions LIVE; london1's grid.
echo "$kitsvc" | grep -qF 'PASS G11 both NICs say vhost=off' && [ -f "$K/ed209_rexxos_machine_install_candidate3_g5/CHANGES-G11.md" ] || { echo "FAIL kit G11: vhost=off (dev45)"; exit 1; }
! grep -q '^grid_service_conf=.*outside=LIVE' "$B/etc/nodes/ed209m.conf" && ! grep -q '^conf.line=outside' "$B/services/cornerman.service" || { echo "FAIL the outside lines are the node's (dev45)"; exit 1; }
grep -qx 'grid_wait=900' "$F" || { echo "FAIL ED209F has no KVM and needs grid_wait (dev45)"; exit 1; }
for t in 9p virtiofs; do E=evidence/g11-dev45/boot-service-dev36-$t.log
  grep -q '^RC=0$' $E && ! grep -q '^FAIL' $E && grep -q "transport=$t" $E && [ "$(grep -c '^PASS boot [12] (dev45): from inside the MI three providers are reached over checked TLS and the one with a wrong certificate is refused' $E)" = 2 ] || { echo "FAIL booted Cornerman dev36 evidence $E (dev45)"; exit 1; }; done
echo "PASS dev45: kit G11 without vhost-net; Cornerman dev36 reaches other providers from inside a booted MI, on 9p and on virtiofs"
# dev46 (24 Dec 2026): kit G12: no QEMU stays root; newyork1's release ed209m-g12-1; london1's mail release ed209f-m13-1.
[ "$(echo "$kitsvc" | grep -c '^PASS G12 ')" = 10 ] && [ -f "$K/ed209_rexxos_machine_install_candidate3_g5/CHANGES-G12.md" ] || { echo "$kitsvc" | grep G12; echo "FAIL kit G12: QEMU does not stay root (dev46)"; exit 1; }
for l in 'ORDER G12_A' 'EXPECT releases/ed209m-g12-1' 'EXPECT kit 0.1-dev19-g12' 'EXPECT service-layer libffi' 'EXPECT service-layer cornerman-dev36' 'EXPECT service-conf outside=LIVE' 'EXPECT "version":"0.1-dev36"' 'EXPECT vhost-net open: 0' 'EXPECT starts=2' 'EXPECT zone book 60ddbf7d7d9e0730' 'EXPECT G54-TEST PASS' 'REJECT qemu user=root' \
  'EXPECT qemu user=rexxos-mi1 caps=0000000000000000 seccomp=2 root=/run/rexxos-mi-empty' 'EXPECT qemu user=rexxos-mi3 caps=0000000000000000 seccomp=2 root=/run/rexxos-mi-empty'; do
  grep -qxF "$l" "$B/orders/G12_A.order" || { echo "FAIL order G12_A lacks: $l (dev46)"; exit 1; }; done
for l in 'ORDER P12_A' 'EXPECT releases/ed209f-m13-1' 'EXPECT units=active active active' 'EXPECT /usr/local/bin/rexx: OK' 'EXPECT door 25: Verify return code: 0 (ok)' 'EXPECT door 993: Verify return code: 0 (ok)' 'EXPECT forward table: 0' 'EXPECT enabled: 0' 'REJECT qemu user=root'; do
  grep -qxF "$l" "$B/orders/P12_A.order" || { echo "FAIL order P12_A lacks: $l (dev46)"; exit 1; }; done
for O in "$B/orders/G12_A.order" "$B/orders/P11_A.order" "$B/orders/P12_A.order"; do
  ! grep -v '^#' "$O" | grep -Eiq 'firewall-cmd|iptables| nft |sshd|reboot|setenforce|systemctl enable|systemctl (start|stop|restart)|rexxos-mu-forwarder|/etc/grid/commissioning|--grid-keys|--service-forward' || { echo "FAIL $O names a guarded word or changes a unit (dev46)"; exit 1; }
  ! grep -v '^#' "$O" | grep -Eq '(cat|head|tail|grep|less|more|sed|awk) [^|;]*testmail/' || { echo "FAIL $O reads a test mail (dev46)"; exit 1; }; done
E=evidence/g12-dev46/boot-service-dev36-virtiofs.log
grep -q '^RC=0$' $E && ! grep -q '^FAIL' $E && [ "$(grep -c '^PASS boot [12] (G12): QEMU is not root: uid=.*capabilities=none seccomp=2 no_new_privs=1 root=/run/rexxos-mi-empty' $E)" = 2 ] && grep -q '^PASS boot 2 (test mailer): confirming the link signs the person in' $E && ! grep -q -E 'signin/confirm\?t=[A-Za-z0-9]' $E || { echo "FAIL booted Cornerman evidence with kit G12 (dev46)"; exit 1; }
E=evidence/g12-dev46/boot-mail-virtiofs.log
grep -q '^RC=0$' $E && ! grep -q '^FAIL' $E && [ "$(grep -c '^PASS boot [123] (G12): QEMU is not root: uid=.*capabilities=none seccomp=2 no_new_privs=1 root=/run/rexxos-mi-empty' $E)" = 3 ] && grep -q '^PASS boot 3: after the power cut no mail is sent twice' $E || { echo "FAIL booted mail evidence with kit G12 (dev46)"; exit 1; }
echo "PASS dev46: kit G12: Cornerman and the mail server run in MIs whose QEMU is not root and has no file, no capability and a call filter; orders G12_A and P12_A"
# dev47 (24 Dec 2026): several services on one node; a service MI with no service NIC; a service reaches public addresses only.
out=$(REXX_PATH="$B/runtime/oorexx/bin" LD_LIBRARY_PATH="$B/runtime/oorexx/lib" "$B/runtime/oorexx/bin/rexx" "$B/tests/test_grid_plan.rex" "$B" 2>&1) || true
[ "$(echo "$out" | grep -c '^PASS dev47: ')" -ge 8 ] && ! echo "$out" | grep -q '^FAIL' || { echo "$out" | grep -E 'FAIL|dev47'; echo "FAIL several services on one node (dev47)"; exit 1; }
E=evidence/dev47/forward-packets.log
grep -q '^RESULT PASS$' $E && [ "$(grep -c '^PASS' $E)" = 22 ] && ! grep -q '^FAIL' $E && grep -q "^PASS a service MI to the host's SSH$" $E || { echo "FAIL the forward table with real packets (dev47)"; exit 1; }
E=evidence/dev47/boot-nonic-virtiofs.log
grep -q '^RC=0$' $E && ! grep -q '^FAIL' $E && grep -q '^PASS one network card' $E && grep -q '^PASS the MI is on the grid' $E || { echo "FAIL the booted MI with no service NIC (dev47)"; exit 1; }
bash -n "$B/tests/qualify/it_forward_packets.sh" && bash -n "$B/tests/qualify/it_boot_nonic.sh" || exit 1
echo "PASS dev47: several services on one node; a service MI with no service NIC boots, is on the grid and reaches nothing else; a service reaches public addresses only, and no port of its own host"
# dev48 (25 Dec 2026): the µMI starter on the MU, and the one port its MI may open
(cd "$B/umistarter" && sha256sum -c --quiet umi-starter-kit.sha256) || { echo "FAIL the µMI starter kit (dev48)"; exit 1; }
if [ -n "${ALCHEMY_REPO_ROOT:-}" ] && [ -f "$ALCHEMY_REPO_ROOT/packages/rexxos_umi_starter_v0.1-dev7/kit/make_kit.sh" ]; then
  sh "$ALCHEMY_REPO_ROOT/packages/rexxos_umi_starter_v0.1-dev7/kit/make_kit.sh" "$ALCHEMY_REPO_ROOT/packages" "$W/umikit.tar.gz" > /dev/null && gzip -dc "$W/umikit.tar.gz" > "$W/umikit.tar" && gzip -dc "$B/umistarter/umi-starter-kit.tar.gz" | cmp - "$W/umikit.tar" || { echo "FAIL the bundled kit is not the one made from the published packages (dev48)"; exit 1; }
  echo "PASS dev48: the bundled starter kit is, byte for byte, the one made from the published packages"
else echo "FAIL rexxos_umi_starter v0.1-dev7 is not in the estate (dev48)"; exit 1; fi
out=$(REXX_PATH="$B/src:$B/runtime/oorexx/bin" LD_LIBRARY_PATH="$B/runtime/oorexx/lib" "$B/runtime/oorexx/bin/rexx" "$B/tests/test_umi_starter.rex" "$B" 2>&1) || true
echo "$out" | grep -q '^RESULT pass=54 fail=0$' || { echo "$out" | grep -v '^PASS'; echo "FAIL the µMI starter step (dev48)"; exit 1; }
echo "PASS dev48 to dev52: the µMI starter: installed, limited, no port; a service whose key is missing is not registered"
cmp "$B/xtpd/xtpd-field-kit.tar.gz" "$ALCHEMY_REPO_ROOT/packages/xtpd_field_kit_v0.1-dev10/xtpd-field-kit-0.1-dev10.tar.gz" && (cd "$B/xtpd" && sha256sum -c --quiet xtpd-field-kit.sha256) || { echo "FAIL the xtpd field kit is not dev10 as published (dev51)"; exit 1; }
# dev49 to dev51 (25, 26 Dec 2026): two nodes: a run goes to another node's starter; dev50: over XTP; dev51: from the MI too
E=evidence/dev52/relay.log
[ "$(grep -c '^PASS' $E)" = 12 ] && ! grep -q '^FAIL' $E && grep -q '^PASS zone UKEU ran on ed209a, zone TEST on ed209m$' $E && grep -q '^PASS over XTP, raw IP protocol 36, encrypted' $E && grep -q '^PASS the MI came over XTP level 2 on its own wire, encrypted$' $E && bash -n "$B/tests/qualify/umi-starter/relay.sh" || { echo "FAIL two nodes' starters with real packets (dev51)"; exit 1; }
E=evidence/dev51/boot_umi.log
grep -q '^RC=0$' $E && ! grep -q '^FAIL' $E && grep -q '^PASS three runs from the booted MI' $E && grep -q "^PASS the grid's own XTP on the bridge goes on beside it" $E && bash -n "$B/tests/qualify/it_boot_umi.sh" || { echo "FAIL the booted MI that asks the starter (dev51)"; exit 1; }
echo "PASS dev51: XTP on every hop, from a booted MI to another node's µMI; no port is opened"
# dev52 (27 Dec 2026): a node's first join of xtpd by the umi step; ed209b's node file; the files the deployer writes, run on two nodes
E=evidence/dev54/join.log
grep -q '^RESULT PASS$' $E && ! grep -q '^FAIL' $E && [ "$(grep -c '^PASS zone' $E)" = 4 ] && grep -q '^PASS all four ran on ed209a$' $E && bash -n "$B/tests/qualify/umi-starter/join.sh" && [ -f "$B/INSTALL_UMI.md" ] && [ -f "$B/etc/nodes/ed209b.conf" ] || { echo "FAIL the deployer's own files, run (dev52)"; exit 1; }
echo "PASS dev52, dev53: a first join by the umi step, run as the deployer writes it"
# dev54 (29 Dec 2026): named links between two service MIs, with real packets
E=evidence/dev54/forward-packets.log
grep -q '^RESULT PASS$' $E && [ "$(grep -c '^PASS' $E)" = 30 ] && ! grep -q '^FAIL' $E && grep -q '^PASS the link is one way$' $E && grep -q '^PASS dev54: a plan of both steps on an empty node, with no stop$' evidence/dev54/join.log && [ -f "$B/INSTALL_BENCH.md" ] || { echo "FAIL links between service MIs (dev54)"; exit 1; }
echo "PASS dev54: a named link between two service MIs is open, one way, and nothing else is"
# dev55 (30 Dec 2026): kit G13, a grid of one MI (london1); no old commissioning is moved into another
bash "$B/tests/test_lone_mi.sh" "$B" > lone.out 2>&1; grep -q '^RESULT PASS$' lone.out && [ "$(grep -c '^PASS' lone.out)" = 8 ] || { cat lone.out; rm -f lone.out; echo "FAIL a grid of one MI (dev55)"; exit 1; }
rm -f lone.out; E=evidence/dev55/boot-lone-mi.log
grep -q '^PASS MU registered MN1-ED209A with its platform$' $E && grep -q '^PASS MN1-ED209A heartbeat acknowledged' $E && ! grep -q '^FAIL' $E && grep -q '^PASS G10 booted grid: one MU, 1 MI(s)' $E || { echo "FAIL a lone MI, booted (dev55)"; exit 1; }
grep -q '^grid_release=ed209f-g13-1$' "$B/examples/ed209f-grid-only.conf" && grep -q '^EXPECT releases/ed209f-g13-1$' "$B/orders/P11_C.order" && grep -q '^EXPECT kit 0.1-dev19-g13$' "$B/orders/P11_C.order" && ! grep -q '^grid_service' "$B/examples/ed209f-grid-only.conf" || { echo "FAIL order P11_C (dev55)"; exit 1; }
echo "PASS dev55: a grid of one MU with one MI is commissioned, booted and registered"
# dev56 (30 Dec 2026): a service's port is public only when it is one of four; the Bench's definition, as its own chat wrote it
cmp -s "$B/services/bench.service" "$ALCHEMY_REPO_ROOT/packages/oorexx_cornerman_bench_mi_v0.1-dev5/services/bench.service" || { echo "FAIL services/bench.service is the Bench chat's, unchanged (dev56)"; exit 1; }
for n in "$B"/etc/nodes/*.conf; do ! grep -q '=bench$' "$n" || { echo "FAIL no node has the Bench yet (dev56)"; exit 1; }; done
echo "PASS dev56: a port of a link is never forwarded from outside"
# dev59 (31 Dec 2026): Cornerman dev45 on newyork1, release ed209m-g13-2, without second opinions; rehearsed on a state that dev29 made, and back
for l in 'ORDER G13_A' 'EXPECT releases/ed209m-g13-2' 'EXPECT kit 0.1-dev19-g13' 'EXPECT service-layer cornerman-dev45' 'EXPECT service-conf mail=OUTBOX' 'REJECT service-conf outside=LIVE' 'EXPECT "version":"0.1-dev45"' 'EXPECT starts=2' 'EXPECT zone book 60ddbf7d7d9e0730' 'EXPECT G54-TEST PASS' 'REJECT qemu user=root'; do
  grep -qxF "$l" "$B/orders/G13_A.order" || { echo "FAIL order G13_A lacks: $l (dev59)"; exit 1; }; done
! grep -v '^#' "$B/orders/G13_A.order" | grep -Eiq 'firewall-cmd|iptables| nft |sshd|reboot|setenforce|systemctl enable|systemctl (start|stop|restart)|rexxos-mu-forwarder|/etc/grid/commissioning|--grid-keys|--service-forward' || { echo "FAIL order G13_A names a guarded word or changes a unit (dev59)"; exit 1; }
! grep -v '^#' "$B/orders/G13_A.order" | grep -Eq '(cat|head|tail|grep|less|more|sed|awk) [^|;]*testmail/' || { echo "FAIL order G13_A reads a test mail (dev59)"; exit 1; }
for E in evidence/dev59/dev29-state-started-by-dev45.log evidence/dev59/then-by-dev29-again.log; do
  grep -q '^RC=0$' $E && ! grep -q '^FAIL' $E && ! grep -q -E 'signin/confirm\?t=[A-Za-z0-9]' $E || { echo "FAIL evidence $E (dev59)"; exit 1; }; done
grep -q '"version":"0.1-dev45"' evidence/dev59/dev29-state-started-by-dev45.log && grep -q '"version":"0.1-dev29"' evidence/dev59/then-by-dev29-again.log || { echo "FAIL the versions in the evidence (dev59)"; exit 1; }
echo "PASS dev59: Cornerman dev45 starts on a state that dev29 made, and dev29 starts on it again after a rollback; order G13_A"
# dev60 (31 Dec 2026): the mail release of london1 on kit G13; the boot of the mail MI on that kit is in evidence/dev60
grep -qxF 'EXPECT kit 0.1-dev19-g13' "$B/orders/P12_A.order" || { echo "FAIL order P12_A does not ask for kit G13 (dev60)"; exit 1; }
E=evidence/dev60/mail-mi-on-kit-g13.log; grep -q '^RC=0$' $E && ! grep -q '^FAIL' $E && [ "$(grep -c '^PASS' $E)" -ge 121 ] || { echo "FAIL evidence $E (dev60)"; exit 1; }
echo "PASS dev60: london1's mail release ed209f-m13-1 on kit G13; Bench MI dev5"
# dev61 (1 Jan 2027): a check that looks for QEMUs must not find the shell that runs it (order G13.a stopped for that on newyork1)
for O in "$B/orders/G13_A.order" "$B/orders/P12_A.order"; do
  ! grep -q 'pgrep -f' "$O" && grep -q 'for p in $(pgrep "^qemu-"); do case "$(readlink /proc/$p/exe)" in \*/qemu-kvm\*|\*/qemu-system-\*)' "$O" || { echo "FAIL $O looks for a QEMU by words in a command line (dev61)"; exit 1; }
  L=$(grep -m1 'for p in $(pgrep "^qemu-")' "$O" | sed 's/^RUN .*; for p in/for p in/; s/^RUN for p in/for p in/; s/| sort.*$/| sort/')
  n=$(sh -c "$L" | grep -c '^qemu user=' || true); m=$(ls -l /proc/[0-9]*/exe 2>/dev/null | grep -c -E '/qemu-(kvm|system-)' || true); [ "$n" -le "$m" ] || { echo "FAIL $O finds $n QEMUs where at most $m run (dev61)"; exit 1; }; done
echo "PASS dev61: the orders know a QEMU by its program; release ed209m-g13-2"
echo "PASS rexxos_node_deploy v0.1-dev61"
