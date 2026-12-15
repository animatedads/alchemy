/* unit_umi_mixed.rex WORK -- two languages under one parent at once (dev36): an MI's pool of four ooRexx µMIs and an
   MI's pool of four Java µMIs, each µMI a real QEMU guest per invocation under µMI BIOS 3, the same DOWN/UP banks, the
   same parent code (UmiNativeHost), the same hostile-input judge.
   Architecture: Tom Dyer.  ooRexx guest: ChatGPT (the pinned Standard 16/40 bundle).  Java guest and classes: Muse
   (Java µMI v0.1-dev8).  µMI BIOS 3 and qemu-umi: Muse.  Coding: Claude (Opus 5.5), 15 Dec 2026.
   Settings from the caller: GRID_UMI_GUEST=bank, GRID_UMI_BANK_BUNDLE, GRID_UMI_JAVA_BUNDLE, GRID_UMI_QEMU,
   GRID_UMI_ACCEL, GRID_UMI_BOOT=rom, GRID_UMI_BIOS.  The Java classes are examples/java (Muse's, unchanged). */
parse arg work .
pass=0; fail=0
call gridInstallCrypto
if work=="" then work=value("TMPDIR",,"ENVIRONMENT")"/grid-emu.umix."SysQueryProcess("PID")
call SysMkDir work
here=filespec("location", .context~package~name)"../examples/java/"
cls=.array~new
do n over .array~of("Helper.class", "Main.class", "Cube.class")
  f=here||n; cls~append(.array~of(n, charin(f, 1, stream(f, "c", "query size")))); call stream f, "c", "close"
end
jar=umiJarOf(cls)

/* the Java personality alone first: the job's classes travel with it; nothing of the job is in the guest */
j=.UmiNativeHost~new("J1.u1", work"/j1", 16, .nil, "java")
call check j~personality=="java" & j~backend~pos("java 3cb378e3af9526e7")>0, "Java backend:" j~backend
ignore=j~start
k=j~load(jar)
r=j~run(k, "compute", "J1.P1", 1, 1, "0", 60000)
call check r~ok & r~output=="100", "Main.compute 0, Main.class and Helper.class sent as slots: tableswitch + Helper.twice + 100 =" r~output
r=j~run(k, "cube", "J1.P1", 2, 1, "5", 60000)
call check r~ok & r~output=="125", "Cube.cube 5 from the same bundle =" r~output
r=j~run(k, "nosuch", "J1.P1", 3, 1, "1", 60000)
call check r~status=="CRASHED", "a method the bundle has not got: the guest stops (QEMU exit 35), CRASHED, never an answer ("r~msg")"
call check refusedBy("j~load('not a jar')", "UMIJAR1"), "LOAD refuses a Java job that is not a class bundle"
call check refusedBy("j~load(umiJarOf(.array~of(.array~of('Evil.class', 'not a class'))))", "not a class file"), "LOAD refuses a 'class' that is not a class file"
r=j~run(k, "compute", "J1.P1", 4, 1, "x", 60000)
call check r~status=="REFUSED", "a Java argument that is not a whole number is refused before anything boots"
j~stop

/* both at once: four ooRexx µMIs and four Java µMIs under the same parent, the same banks, the same BIOS */
rx=.UmiPool~new("MIR", 4, work"/rexx", .nil, "rexx")
jv=.UmiPool~new("MIJ", 4, work"/java", .nil, "java")
rjobs=.UmiJobs~new(.nil, "R1"); rjobs~uMI(rx)
jjobs=.UmiJobs~new(.nil, "J1"); jjobs~uMI(jv)
item="0a"x"::routine sq public"||"0a"x||"  use arg a"||"0a"x||"  return a*a*a"||"0a"x
do n=1 to 8; ignore=rjobs~addEntry(item, "sq", n); end
do n=1 to 8; ignore=jjobs~addEntry(jar, "cube", n); end
t0=time("E")
rjobs~start; jjobs~start
do until rjobs~completed = .true; rjobs~wait; end
do until jjobs~completed = .true; jjobs~wait; end
el=format(time("E")-t0,,1)
rr=rjobs~results; jr=jjobs~results; ok=(rr~items==8 & jr~items==8)
do n=1 to 8; if rr[n]\=n**3 | jr[n]\=n**3 then ok=.false; end
call check ok, "8 ooRexx and 8 Java jobs at once on four µMIs of each language, every cube right in both, in" el"s"
call check rx~host(1)~personality=="rexx" & jv~host(1)~personality=="java", "one parent, two personalities: pool MIR is" rx~host(1)~personality", pool MIJ is" jv~host(1)~personality
rx~stop; jv~stop
address system "chmod -R u+w '"work"'; rm -rf -- '"work"'"
say "RESULT pass="pass "fail="fail
exit (fail>0)

check:
  use arg ok, what
  if ok then do; pass+=1; say "PASS" what; end; else do; fail+=1; say "FAIL" what; end
  return
refusedBy:
  signal on syntax name refusedOk
  interpret "ignore=" arg(1)
  return .false
refusedOk:
  m=condition("O")~additional; if m~isA(.array) then m=m[1]
  return m~string~pos(arg(2))>0
::requires "UmiNativeHost.cls"
::requires "UmiJobs.cls"
::requires "GridEmulator.cls"
