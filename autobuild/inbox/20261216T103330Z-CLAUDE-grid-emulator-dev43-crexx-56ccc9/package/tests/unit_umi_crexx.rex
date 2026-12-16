/* unit_umi_crexx.rex WORK -- dev43: the cREXX µMI (rexxos_crexx_umi v0.1-dev1) as a personality of the ooRexx parent:
   Adrian Sutherland's cREXX VM (rxlean, RXBIN 008, upstream develop cdeee3f8, unchanged) in a real QEMU guest under
   µMI BIOS 3, over the commissioning banks, each invocation a fresh guest.  The eight RXBIN fixtures ChatGPT made with
   the upstream RXBIN writer (each computes a*b), one guest each and then on a pool of four under UmiJobs; the parent's
   refusals before anything boots; a module the VM cannot run.
   Architecture: Tom Dyer.  cREXX: Adrian Sutherland and contributors (MIT).  The guest adapter and fixtures: ChatGPT.
   µMI BIOS 3 and qemu-umi: Muse.  This test and the parent: Claude (Opus 5.5), grid chat, 16 Dec 2026.
   Settings: GRID_UMI_GUEST=bank, GRID_UMI_CREXX_BUNDLE (guest.bin, the template, fixtures/), GRID_UMI_QEMU,
   GRID_UMI_ACCEL, GRID_UMI_BIOS. */
parse arg work .
pass=0; fail=0
call gridInstallCrypto
if work=="" then work=value("TMPDIR",,"ENVIRONMENT")"/grid-emu.umicrexx."SysQueryProcess("PID")
call SysMkDir work
bundle=value("GRID_UMI_CREXX_BUNDLE",,"ENVIRONMENT")
if bundle=="" then do; say "SKIP cREXX: GRID_UMI_CREXX_BUNDLE names no bundle"; say "RESULT pass=0 fail=0"; exit 0; end
pairs=.array~of("7 9", "11 11", "0 4", "-8 6", "13 17", "125 8", "-5 -7", "99 99")
mods=.array~new
do n=1 to pairs~items
  parse value pairs[n] with a b
  f=bundle"/fixtures/"a || "-" || b".rxbin"
  mods[n]=charin(f, 1, stream(f, "c", "query size")); call stream f, "c", "close"
end

c=.UmiNativeHost~new("C1.u1", work"/c1", 16, .nil, "crexx")
call check c~backend~pos("crexx f2e73f56c5c5f0ee")>0, "cREXX backend:" c~backend
ignore=c~start
ok=1; got=""
do n=1 to pairs~items
  parse value pairs[n] with a b
  r=c~run(c~load(mods[n]), "main", "C1.P"n, n, 1, "", 60000)
  if \r~ok | r~output\==a*b then ok=0
  got=got r~output
end
call check ok, "eight RXBIN 008 modules, each in a fresh guest: every product right ("got~strip")"
call check \refusedBy(c, "RXBIN", "not a module"), "a package that is not RXBIN 008 is refused at load"
r=c~run(c~load(mods[1]), "square", "C1.P9", 9, 1, "", 60000)
call check r~status=="REFUSED" & r~msg~pos("main only")>0, "a named procedure is refused before anything boots (the next gate):" r~msg
r=c~run(c~load(mods[1]), "main", "C1.P9", 9, 1, "3", 60000)
call check r~status=="REFUSED" & r~msg~pos("no argument")>0, "an argument is refused before anything boots:" r~msg
bad="cReXx008" || copies("00"x, 64)
r=c~run(c~load(bad), "main", "C1.P10", 10, 1, "", 60000)
call check r~status=="REXX_ERROR" & r~code=="" & r~output=="", "a module the VM cannot load is the job's error, no result:" r~status r~msg
r=c~run(c~load(mods[2]), "main", "C1.P11", 11, 1, "", 60000)
call check r~ok & r~output==121, "the µMI carries on after it: 11*11 =" r~output
c~stop

pl=.UmiPool~new("MIC4", 4, work"/c4", .nil, "crexx")
jobs=.UmiJobs~new(.nil, "C4"); jobs~uMI(pl)
do n=1 to pairs~items; ignore=jobs~addEntry(mods[n], "main", ""); end
t0=time("E"); jobs~start
do until jobs~completed = .true; jobs~wait; end
el=format(time("E")-t0,,1)
res=jobs~results; ok=1
do n=1 to pairs~items; parse value pairs[n] with a b; if res[n]\==a*b then ok=0; end
call check ok, "eight cREXX jobs on a pool of four cREXX µMIs under UmiJobs: every product right, in" el"s"
pl~stop
address system "chmod -R u+w '"work"'; rm -rf -- '"work"'"
say "RESULT pass="pass "fail="fail
exit (fail>0)

check:
  use arg ok, what
  if ok then do; pass+=1; say "PASS" what; end; else do; fail+=1; say "FAIL" what; end
  return
refusedBy: procedure
  use arg h, src, what
  signal on syntax name refused
  ignore=h~load(src)
  return 1
refused:
  return 0
::requires "UmiNativeHost.cls"
::requires "UmiJobs.cls"
::requires "GridEmulator.cls"
