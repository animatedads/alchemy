/* unit_umi_crexx.rex WORK -- dev43: the cREXX µMI (rexxos_crexx_umi v0.1-dev1) as a personality of the ooRexx parent:
   Adrian Sutherland's cREXX VM (rxlean, RXBIN 008, upstream develop cdeee3f8, unchanged) in a real QEMU guest under
   µMI BIOS 3, over the commissioning banks, each invocation a fresh guest.  The eight RXBIN fixtures ChatGPT made with
   the upstream RXBIN writer (each computes a*b), one guest each and then on a pool of four under UmiJobs; the parent's
   refusals before anything boots; a module the VM cannot run.
   Architecture: Tom Dyer.  cREXX: Adrian Sutherland and contributors (MIT).  The guest adapter and fixtures: ChatGPT.
   µMI BIOS 3 and qemu-umi: Muse.  This test and the parent: Claude (Opus 5.5), grid chat, 16 Dec 2026.
   Settings: GRID_UMI_GUEST=bank, GRID_UMI_CREXX_BUNDLE (guest.bin, the template, fixtures/), GRID_UMI_QEMU,
   GRID_UMI_ACCEL, GRID_UMI_BIOS.
   dev46: the cREXX µMI is dev6, and typed calls run: a named procedure with by-value .int and .string arguments, the
   frame built by .CrexxCall and checked by the parent before anything boots; ChatGPT's fixtures umitask.rxbin and
   strings.rxbin (cREXX TASK and procedure declarations), the values its own qualification uses, then a pool. */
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
call check c~backend~pos("crexx 748e4c33fe7b6b33")>0, "cREXX backend:" c~backend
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
call check r~status=="REFUSED" & r~msg~pos("CRXARG02")>0, "dev46: a named procedure without a typed frame is refused before anything boots:" r~msg
r=c~run(c~load(mods[1]), "main", "C1.P9", 9, 1, "3", 60000)
call check r~status=="REFUSED" & r~msg~pos("CRXARG02")>0, "dev46: an argument that is not a typed frame is refused before anything boots:" r~msg
bad="cReXx008" || copies("00"x, 64)
r=c~run(c~load(bad), "main", "C1.P10", 10, 1, "", 60000)
call check r~status=="REXX_ERROR" & r~code=="" & r~output=="", "a module the VM cannot load is the job's error, no result:" r~status r~msg
r=c~run(c~load(mods[2]), "main", "C1.P11", 11, 1, "", 60000)
call check r~ok & r~output==121, "the µMI carries on after it: 11*11 =" r~output
/* dev46: typed calls */
numeric digits 24
um=readFix(bundle"/fixtures/umitask.rxbin"); st=readFix(bundle"/fixtures/strings.rxbin")
mul="rxsig1|umitask.multiply|.int|a=.int,b=.int"; twice="rxsig1|umitask.twice|.int|input=.int"
add="rxsig1|umitask.add|.int|a=.int,b=.int"; idn="rxsig1|umitask.identity|.int|input=.int"
sumr="rxsig1|umitask.sumrows|.int|first=.int,count=.int"
pk=c~load(um); ok=1; got=""; step=20
do t over .array~of(.array~of(mul, "7 9", 63), .array~of(mul, "-8 6", -48), .array~of(twice, 4294967317, 8589934634), ,
                    .array~of(add, 2**40 5, 2**40+5), .array~of(idn, -(2**63), -(2**63)), .array~of(idn, 2**63-1, 2**63-1), ,
                    .array~of(twice, -(2**40), -(2**41)), .array~of(idn, 0, 0), .array~of(sumr, "1 1000", 335335000))
  k=.CrexxCall~new(t[1]); do v over t[2]~makeArray(" "); ignore=k~int(v); end
  r=c~run(pk, k~procedure, "C1.T"step, step, 1, k~blob, 60000); step+=1
  if \r~ok | r~output\==t[3] then ok=0
  got=got r~output
end
call check ok, "dev46: nine typed .int calls into umitask (TASK declarations), each a fresh guest, every answer exact, int64 limits included:" got~strip
sid="rxsig1|crxstrings.identity|.string|input=.string"; sj="rxsig1|crxstrings.join|.string|a=.string,b=.string"
pk=c~load(st); ok=1; got=""
do t over .array~of("", "abc", "nul"||"00"x||"in caf"||"c3a9"x||" "||"e282ac"x, copies("xy", 32768))
  r=c~run(pk, "crxstrings.identity", "C1.S", step, 1, .CrexxCall~new(sid)~string(t)~blob, 60000); step+=1
  if \r~ok | r~output\==t then do; ok=0; got=got "["t~length":" r~status r~output~length r~msg"]"; end
  else got=got t~length
end
call check ok, "dev46: crxstrings.identity gives back 0, 3, 16 and 65536 bytes exactly, a NUL and two- and three-byte UTF-8 included:" got~strip
/* a cREXX string is UTF-8 text (the pinned RXVML validates it).  dev47, agreed with ChatGPT (REQ-00012313): the parent
   refuses it first, in .CrexxCall and again in its check of a frame built some other way. */
call check \built(sid, "string", "a"||"ff"x||"b"), "dev47: .CrexxCall refuses a .string argument that is not UTF-8 (an FF byte)"
f=.CrexxCall~new(sid)~string("aXb")~blob; f=f~changeStr("aXb", "a"||"ff"x||"b")
r=c~run(pk, "crxstrings.identity", "C1.S", step, 1, f, 60000); step+=1
call check r~status=="REFUSED" & r~msg~pos("not UTF-8")>0 & r~inv=0, "dev47: a frame built by hand with a non-UTF-8 .string is refused before anything boots:" r~msg
r=c~run(pk, "crxstrings.join", "C1.S", step, 1, .CrexxCall~new(sj)~string("hello ")~string("world")~blob, 60000); step+=1
call check r~ok & r~output=="hello world", "dev46: crxstrings.join of two .string arguments:" r~output
k=.CrexxCall~new(mul)~int(6)~int(7)
r=c~run(c~load(um), "umitask.add", "C1.X", step, 1, k~blob, 60000)
call check r~status=="REFUSED" & r~msg~pos("names umitask.multiply")>0, "dev46: a frame for another procedure than the entry is refused before anything boots:" r~msg
f=k~blob; r=c~run(c~load(um), "umitask.multiply", "C1.X", step, 1, f~left(f~length-3), 60000)
call check r~status=="REFUSED" & r~msg~pos("ends inside")>0, "dev46: a truncated frame is refused before anything boots:" r~msg
call check \built("rxsig1|umitask.multiply|.int|a=.int", "string", "x") & \built("rxsig1|umitask.multiply|.int|a=.int", "int", 2**63) ,
  & \built("rxsig1|multiply|.int|a=.int", "int", 1) & \built("rxsig2|umitask.multiply|.int|", "", "") & \built("rxsig1|umitask.f|.float|", "", ""), ,
  "dev46: .CrexxCall refuses a wrong-typed argument, an int beyond 64 bits, a name without a module, another tag, another type"
r=c~run(c~load(um), "umitask.nosuch", "C1.X", step, 1, .CrexxCall~new("rxsig1|umitask.nosuch|.int|a=.int")~int(1)~blob, 60000)
call check r~status=="REXX_ERROR" & r~output=="", "dev46: a procedure the module has not got is the job's error, no result:" r~status r~msg
r=c~run(c~load(um), "umitask.multiply", "C1.X", step+1, 1, .CrexxCall~new(mul)~int(12)~int(12)~blob, 60000)
call check r~ok & r~output==144, "dev46: the µMI carries on after it: 12*12 =" r~output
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
/* dev46: typed calls on a pool of four */
pl=.UmiPool~new("MIC5", 4, work"/c5", .nil, "crexx")
jobs=.UmiJobs~new(.nil, "C5"); jobs~uMI(pl)
do n=1 to 12; ignore=jobs~addEntry(um, "umitask.sumrows", .CrexxCall~new(sumr)~int(n*1000-999)~int(1000)~blob); end
t0=time("E"); jobs~start
do until jobs~completed = .true; jobs~wait; end
el=format(time("E")-t0,,1)
res=jobs~results; ok=1; tot=0
do n=1 to 12; w=0; do i=n*1000-999 to n*1000; w=w+i*i+3*i; end; if res[n]\==w then ok=0; tot=tot+res[n]; end
call check ok, "dev46: twelve typed umitask.sumrows calls (1000 rows each) on a pool of four cREXX µMIs under UmiJobs: every sum right (total" tot"), in" el"s"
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
readFix: procedure
  use arg f
  d=charin(f, 1, stream(f, "c", "query size")); call stream f, "c", "close"
  return d
built: procedure            /* 1 when .CrexxCall builds the frame, 0 when it refuses */
  use arg d, how, v
  signal on syntax name notBuilt
  k=.CrexxCall~new(d)
  if how=="int" then ignore=k~int(v)
  if how=="string" then ignore=k~string(v)
  return 1
notBuilt:
  return 0
::requires "UmiNativeHost.cls"
::requires "UmiJobs.cls"
::requires "GridEmulator.cls"
