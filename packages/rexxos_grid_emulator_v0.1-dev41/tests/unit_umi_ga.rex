/* unit_umi_ga.rex WORK -- dev41: the GA µMI (rexxos_umi_ga v0.1-dev1.1) as a personality of the ooRexx parent: a real
   QEMU guest per invocation under µMI BIOS 3 over the mailbox ABI 2 banks with ABI 1 envelopes, its job a GADR slot
   directory built by the GA package's own GaJob, its output checked byte for byte against the package's host engine
   (ga_host, the oracle, from the bundle).  Then the parent's judge against three hostile fake guests, and a pool of
   four GA µMIs under UmiJobs.
   Architecture: Tom Dyer.  GA specification: ChatGPT.  GA engine, guest, GaJob and ga_host: Claude (Opus 5.5), GA
   chat.  µMI BIOS 3 and qemu-umi: Muse.  This test and the parent: Claude (Opus 5.5), grid chat, 16 Dec 2026.
   Settings from the caller: GRID_UMI_GUEST=bank, GRID_UMI_GA_BUNDLE, GRID_UMI_QEMU, GRID_UMI_ACCEL, GRID_UMI_BIOS;
   REXX_PATH holds packages/rexxos_umi_ga_v0.1-dev1.1/rexx (GaJob, GaOutput). */
parse arg work .
pass=0; fail=0
call gridInstallCrypto
if work=="" then work=value("TMPDIR",,"ENVIRONMENT")"/grid-emu.umiga."SysQueryProcess("PID")
call SysMkDir work
bundle=value("GRID_UMI_GA_BUNDLE",,"ENVIRONMENT")
if bundle=="" then do; say "SKIP GA: GRID_UMI_GA_BUNDLE names no bundle"; say "RESULT pass=0 fail=0"; exit 0; end
oracle=bundle"/ga_host"

call check .UmiNativeHost~GA_FITNESS==.CryptoHash~hashString("rexxos_umi_ga builtin fitness GA.ONEMAX v1", "SHA256")~lower, ,
  "the built-in fitness identity is SHA-256 of its text"
g=.UmiNativeHost~new("G1.u1", work"/g1", 16, .nil, "ga")
call check g~backend~pos("ga efffcf8f34caf166")>0 & g~backend~pos("ABI 2")>0, "GA backend:" g~backend
ignore=g~start
pk=g~load("GA.ONEMAX builtin")
j1=.GaJob~new("G1.P1")
r=g~run(pk, "GA.ONEMAX", "G1.P1", 1, 1, j1~blob, 60000)
want=hostRun(j1~blob, "G1.P1")
call check r~ok & r~output==want & want\=="", "OneMax P=100 L=256, 50 generations: output byte-identical to the host engine ("r~output~length "bytes;" r~msg")"
if r~ok then do
  o=.GaOutput~new(r~output)
  call check o~generations=50 & r~steps=50 & o~evaluations=5000, "GA.STATUS: 50 generations, 5000 evaluations; steps" r~steps
end
r2=g~run(pk, "GA.ONEMAX", "G1.P1", 2, 1, j1~blob, 60000)
call check r2~ok & r2~output==r~output, "exact replay: the same job on a fresh guest gives the same bytes"
j7=.GaJob~new("G1.P7"); j7~populationSize=200; j7~genomeLength=512; j7~generationLimit=1000; j7~elites=2
j7~policy=5; j7~target=512; j7~statisticsInterval=0; j7~mutationRate=2**31%512
r=g~run(pk, "GA.ONEMAX", "G1.P7", 3, 1, j7~blob, 120000)
want=hostRun(j7~blob, "G1.P7")
if r~ok then o=.GaOutput~new(r~output)
call check r~ok & r~output==want & o~bestFitness=512, "OneMax P=200 L=512 to the optimum: best fitness" o~bestFitness "after" r~steps "generations, byte-identical to the host engine"
jb=.GaJob~new("G1.P2"); jb~populationSize=1
r=g~run(pk, "GA.ONEMAX", "G1.P2", 4, 1, jb~blob, 60000)
call check r~status=="REXX_ERROR" & r~code=="" & r~msg=="GA REFUSED reason=3 INVALID_CONFIGURATION detail=80", "P=1 is the job's own error, not a crash:" r~msg
r=g~run(pk, "GA.ONEMAX", "G1.OTHER", 5, 1, j1~blob, 60000)
call check r~status=="REXX_ERROR" & r~msg=="GA REFUSED reason=3 INVALID_CONFIGURATION detail=16", "a job built for another identity is refused by the guest (JobIdentity, 0x10):" r~msg
r=g~run(pk, "GA.NOSUCH", "G1.P1", 6, 1, j1~blob, 60000)
call check r~status=="REXX_ERROR" & r~msg~pos("INVALID_EXECUTABLE_MODULE")>0, "an unknown entry:" r~msg
r=g~run(pk, "GA.ONEMAX", "G1.P1", 7, 1, "", 60000)
call check r~status=="REFUSED", "an empty job is refused before anything boots"
call check g~logs~at("JobOutput")["text"]~pos("GA RUN inv=1 status=REFUSED")>0, "the guest's console comes back as the job output"
g~stop

/* the judge: fake guests that say they are ready and then answer wrongly */
real=value("GRID_UMI_QEMU",,"ENVIRONMENT")
txt='v=1\ngen=1\ninv=1\nstatus=OK\ncode=\nmsg=x\nout_off=0\nout_len=0\nout_sha256=\nsteps=0\n'
call fakeGa work, "dupkey", 'v=1\ngen=1\ninv=1\nstatus=REFUSED\ncode=\nmsg=GA REFUSED x\nmsg=y\nout_off=0\nout_len=0\nout_sha256=\nsteps=0\n', 1
r=fakeRun(work, "dupkey")
call check r~status=="REFUSED" & r~msg~pos("appears twice")>0, "a response envelope with a key twice is refused ("r~msg")"
call fakeGa work, "okempty", txt, 1
r=fakeRun(work, "okempty")
call check r~status=="REFUSED" & r~msg~pos("shorter than its slot directory")>0, "status=OK with no output is refused ("r~msg")"
call fakeGa work, "wronginv", txt, 2
r=fakeRun(work, "wronginv")
call check r~status=="REFUSED" & r~msg~pos("not generation 1 invocation 1")>0, "a completion header for another invocation is refused ("r~msg")"
call value "GRID_UMI_QEMU", real, "ENVIRONMENT"; .UmiNativeHost~forget

/* a pool of four GA µMIs under UmiJobs: eight jobs, eight seeds, each output the host engine's */
pl=.UmiPool~new("MIG4", 4, work"/ga4", .nil, "ga")
jobs=.UmiJobs~new(.nil, "G4"); jobs~uMI(pl)
blobs=.array~new
do n=1 to 8; b=.GaJob~new("G4.i"n); b~seed=n; blobs[n]=b~blob; ignore=jobs~addEntry("GA.ONEMAX builtin", "GA.ONEMAX", blobs[n]); end
t0=time("E"); jobs~start
do until jobs~completed = .true; jobs~wait; end
el=format(time("E")-t0,,1)
res=jobs~results; ok=.true
do n=1 to 8; if res[n]==.nil then ok=.false; else if res[n]\==hostRun(blobs[n], "G4.i"n) then ok=.false; end
call check ok, "eight GA jobs (seeds 1-8) on a pool of four GA µMIs: each output byte-identical to the host engine, in" el"s"
pl~stop
address system "chmod -R u+w '"work"'; rm -rf -- '"work"'"
say "RESULT pass="pass "fail="fail
exit (fail>0)

check:
  use arg ok, what
  if ok then do; pass+=1; say "PASS" what; end; else do; fail+=1; say "FAIL" what; end
  return
hostRun: procedure expose work oracle      /* the GA package's host engine on the same job: the oracle */
  use arg blob, job
  i=work"/oracle.in"; o=work"/oracle.out"
  call SysFileDelete i; call SysFileDelete o
  call charout i, blob; call stream i, "c", "close"
  address system "'"oracle"' '"i"' '"o"' '"job"' >/dev/null 2>&1"
  if \SysFileExists(o) then return ""
  d=charin(o, 1, stream(o, "c", "query size")); call stream o, "c", "close"
  if d==.nil then return ""
  return d
fakeGa: procedure            /* a fake GA guest: says it is ready, waits for the run, answers with text, header inv */
  use arg work, n, text, hinv
  f=work"/fakega-"n".sh"
  t="#!/bin/bash"||"0a"x|| ,
    'for a in "$@"; do case "$a" in *id=up,mem-path=*) UP=${a#*mem-path=}; UP=${UP%%,*};; *id=down,mem-path=*) DOWN=${a#*mem-path=}; DOWN=${DOWN%%,*};; esac; done'||"0a"x|| ,
    'printf "UMI ABI2 READY gen=1\npersonality=rexxos_umi_ga v=fake\n" | dd of="$UP" conv=notrunc status=none'||"0a"x|| ,
    'while [ "$(od -A n -t u8 -j 4096 -N 8 "$DOWN" | tr -d " ")" != 1 ]; do sleep 0.01; done'||"0a"x|| ,
    'printf "'text'" > "$UP.t"; dd if="$UP.t" of="$UP" bs=1 seek=8192 conv=notrunc status=none'||"0a"x|| ,
    'L=$(stat -c %s "$UP.t"); python3 -c "import struct,sys;f=open(sys.argv[1],\"r+b\");f.seek(4104);f.write(struct.pack(\"<QQII\",1,'hinv',$L,0));f.flush();f.seek(4096);f.write(struct.pack(\"<Q\",1))" "$UP"'||"0a"x|| ,
    'sleep 30'||"0a"x
  call SysFileDelete f; call charout f, t; call charout f
  address system "chmod 755 '"f"'"
  return
fakeRun: procedure
  use arg work, n
  call value "GRID_UMI_QEMU", work"/fakega-"n".sh", "ENVIRONMENT"; .UmiNativeHost~forget
  x=.UmiNativeHost~new("F."n, work"/f-"n, 16, .nil, "ga"); ignore=x~start
  return x~run(x~load("GA.ONEMAX builtin"), "GA.ONEMAX", "J9.P1", 1, 1, .GaJob~new("J9.P1")~blob, 20000)
::requires "UmiNativeHost.cls"
::requires "UmiJobs.cls"
::requires "GridEmulator.cls"
::requires "ga_job.cls"
