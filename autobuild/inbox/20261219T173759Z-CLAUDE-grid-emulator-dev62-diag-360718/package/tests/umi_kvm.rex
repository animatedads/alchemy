#!/usr/bin/env rexx
/* umi_kvm.rex WORK [kvm|tcg]  --  dev46: this package's µMI tests on real QEMU guests, everything taken from the
   repository this package sits in, everything written under WORK.  For a KVM run on a workstation (the KVM kit's
   run-kvm.rex v5 calls it), and usable by hand.
     - the guests: the newest packages/rexxos_umi_guest_bundles this package accepts, made into WORK/bundles by its own
       bin/umi-bundles.rex (every template checked against the pin this package's parent holds);
     - QEMU: the frozen baseline qemu-umi in that bundles package; µMI BIOS 3: packages/umi_abi2_witness_v0.1-dev4;
     - the tests: unit_umi_mixed (six languages at once), unit_umi_ga and unit_umi_crexx, with accel kvm (default) or tcg.
   Why here and not in the kit: the kit carried its own guests and package versions, so every new guest or pin needed a
   new kit and a new grant (kit4 would have failed every GA and cREXX check against dev46's pins).  The versions now
   travel with the package that pins them.
   Architecture: Tom Dyer.  Guests: ChatGPT (ooRexx, Python, the cREXX adapter), Muse (Java, qemu-umi, BIOS 3), Grok
   (Rust witness), the GA chat (GA µMI); cREXX by Adrian Sutherland and contributors.  This runner: Claude (Opus 5.5),
   grid chat, 17 Dec 2026.  Exit 0 only when every test passes; one line per check, then a summary. */
parse arg work accel .
if work=="" then do; say "usage: rexx umi_kvm.rex WORK [kvm|tcg]"; exit 2; end
if accel=="" then accel="kvm"
if accel\=="kvm" & accel\=="tcg" then do; say "FAIL accel" accel "is not kvm or tcg"; exit 2; end
pkg=filespec("location", .context~package~name)~strip("T", "/")
pkg=filespec("location", pkg)~strip("T", "/")                     /* tests/.. */
p=filespec("location", pkg)~strip("T", "/")                       /* packages */
repo=filespec("location", p)~strip("T", "/")
ub=p"/rexxos_umi_guest_bundles_v0.1-dev3"
call need ub"/bin/umi-bundles.rex", "packages/rexxos_umi_guest_bundles_v0.1-dev3 (the guests this package pins)"
call need ub"/qemu-umi/qemu-umi", "the frozen qemu-umi in the bundles package"
call need p"/umi_abi2_witness_v0.1-dev4/bios/umi-bios.bin", "µMI BIOS 3 (packages/umi_abi2_witness_v0.1-dev4)"
call need p"/oorexx_foreign_runtime_v0.22.6/build/libforeign_runtime.so", "the foreign runtime library"
if accel=="kvm" then do
  if \SysFileExists("/dev/kvm") then do; say "FAIL /dev/kvm is missing: KVM is not available on this machine"; exit 1; end
  address system "test -r /dev/kvm -a -w /dev/kvm"
  if rc\=0 then do; say "FAIL /dev/kvm is present but this user cannot open it read-write (usually: not in group kvm)"; exit 1; end
end
call SysMkDir work
if \SysIsFileDirectory(work) then do; say "FAIL cannot make" work; exit 1; end
call SysMkDir work"/tmp"
say "umi_kvm: accel" accel", package" filespec("name", pkg)", guests" filespec("name", ub)", work" work
address system 'rexx "'ub'/bin/umi-bundles.rex" "'work'/bundles"'
if rc\=0 then do; say "FAIL the guest bundles were not made, or a template is not its pin"; exit 1; end
call env "GRID_UMI_GUEST", "bank"
call env "GRID_UMI_ACCEL", accel
call env "GRID_UMI_BOOT", "rom"
call env "GRID_UMI_QEMU", ub"/qemu-umi/qemu-umi"
call env "GRID_UMI_BIOS", p"/umi_abi2_witness_v0.1-dev4/bios/umi-bios.bin"
do n over .array~of("bank", "java", "python", "rust", "ga", "crexx")
  call env "GRID_UMI_"n~upper"_BUNDLE", work"/bundles/"n
end
rp=pkg"/bin:"pkg"/carrier/kit:"pkg"/src:"p"/rexxos_umi_ga_v0.1-dev2.1/rexx:"p"/oorexx_xtp_v0.1-dev38/rexx:"||,
   p"/oorexx_socket_provider/src:"p"/alchemy_rto_core_v0.1-dev6/src:"p"/oorexx_crypto_v0.8.6/src:"||,
   p"/runtime_reference_v0.4/src:"p"/oorexx_foreign_runtime_v0.22.6/rexx:"p"/oorexx_logging_v0.7/src:"||,
   p"/oorexx_queue_fabric_v0.9-dev13/src:"p"/alchemy_objects_v0.8/src:"p"/newshell_llm_v0.1-dev14/src:"||,
   p"/oorexx_storage_fabric_v0.1-dev23/src:"p"/single_time_service_v0.10.1/src"
call env "REXX_PATH", rp
call env "TMPDIR", work"/tmp"
call env "GRID_UMI_SLOT_DIR", work"/slots"
call env "REPO_ROOT", repo
call env "GRID_XTP_NATIVE_DIR", work"/xtp-native"
address system '"'pkg'/bin/grid-xtp-native" > "'work'/xlib.txt"'
if rc<>0 then do; say "FAIL bin/grid-xtp-native rc" rc; exit 1; end
xlib=linein(work"/xlib.txt"); call stream work"/xlib.txt", "c", "close"
old=value("LD_LIBRARY_PATH",,"ENVIRONMENT")
lib=xlib":"p"/oorexx_foreign_runtime_v0.22.6/build:"p"/oorexx_crypto_v0.8.6/native"
if old\=="" then lib=lib":"old
call env "LD_LIBRARY_PATH", lib
call env "GRID_REXX", SysSearchPath("PATH", "rexx")
fails=0; ran=0
do t over .array~of("unit_umi_mixed", "unit_umi_ga", "unit_umi_crexx")
  log=work"/"t".log"; t0=time("E")
  address system 'rexx "'pkg'/tests/'t'.rex" "'work'/'t'" > "'log'" 2>&1'
  trc=rc; ran+=1; res=""
  do while lines(log)>0
    l=linein(log)
    if l~left(5)=="PASS " | l~left(5)=="FAIL " | l~left(18)=="KNOWN GUEST FAULT " then say "  "l~left(200)
    if l~left(7)=="RESULT " then res=l
  end
  call stream log, "c", "close"
  if trc\=0 then fails+=1
  say "umi_kvm:" t (trc=0)~?("PASS", "FAIL rc" trc) res "in" format(time("E")-t0,,1)"s, log" log
end
say "umi_kvm: SUMMARY accel="accel ran "test(s)," fails "failed; package" filespec("name", pkg)"; logs in" work
exit (fails>0)

need: procedure
  use arg f, what
  if \SysFileExists(f) then do; say "FAIL missing" what":" f; exit 1; end
  return
env: procedure
  use arg n, v
  call value n, v, "ENVIRONMENT"
  return
