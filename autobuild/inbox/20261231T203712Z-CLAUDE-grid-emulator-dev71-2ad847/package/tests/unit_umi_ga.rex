/* unit_umi_ga.rex WORK -- dev41: the GA µMI (rexxos_umi_ga v0.1-dev1.1) as a personality of the ooRexx parent: a real
   QEMU guest per invocation under µMI BIOS 3 over the mailbox ABI 2 banks with ABI 1 envelopes, its job a GADR slot
   directory built by the GA package's own GaJob, its output checked byte for byte against the package's host engine
   (ga_host, the oracle, from the bundle).  Then the parent's judge against three hostile fake guests, and a pool of
   four GA µMIs under UmiJobs.
   Architecture: Tom Dyer.  GA specification: ChatGPT.  GA engine, guest, GaJob and ga_host: Claude (Opus 5.5), GA
   chat.  µMI BIOS 3 and qemu-umi: Muse.  This test and the parent: Claude (Opus 5.5), grid chat, 16 Dec 2026.
   Settings from the caller: GRID_UMI_GUEST=bank, GRID_UMI_GA_BUNDLE, GRID_UMI_QEMU, GRID_UMI_ACCEL, GRID_UMI_BIOS;
   REXX_PATH holds packages/rexxos_umi_ga_v0.1-dev2.1/rexx (GaJob, GaOutput).
   dev46: the GA µMI is dev2.1: a halting wait (wait=hlt), and the dev2 genomes and built-ins run as typed jobs,
   each against the same host engine. */
parse arg work .
pass=0; fail=0
call gridInstallCrypto
if work=="" then work=value("TMPDIR",,"ENVIRONMENT")"/grid-emu.umiga."SysQueryProcess("PID")
call SysMkDir work
bundle=value("GRID_UMI_GA_BUNDLE",,"ENVIRONMENT")
if bundle=="" then do; say "SKIP GA: GRID_UMI_GA_BUNDLE names no bundle"; say "RESULT pass=0 fail=0"; exit 0; end
oracle=bundle"/ga_host"

call check .UmiNativeHost~gaFitness("GA.ONEMAX")==.CryptoHash~hashString("rexxos_umi_ga builtin fitness GA.ONEMAX v1", "SHA256")~lower ,
  & .UmiNativeHost~gaFitness("GA.TSP")==.CryptoHash~hashString("rexxos_umi_ga builtin fitness GA.TSP v1", "SHA256")~lower ,
  & .UmiNativeHost~gaFitness("GA.NOSUCH")=="", "dev46: each built-in fitness identity is SHA-256 of its text; nothing else has one"
g=.UmiNativeHost~new("G1.u1", work"/g1", 16, .nil, "ga")
call check g~backend~pos("ga 0867b24b2d408779")>0 & g~backend~pos("ABI 2")>0, "GA backend:" g~backend
ignore=g~start
pk=g~load("GA.ONEMAX builtin")
j1=.GaJob~new("G1.P1")
r=g~run(pk, "GA.ONEMAX", "G1.P1", 1, 1, j1~blob, 60000)
want=hostRun(j1~blob, "G1.P1"); want1=want
call check r~ok & r~output==want & want\=="", "OneMax P=100 L=256, 50 generations: output byte-identical to the host engine ("r~output~length "bytes;" r~msg")"
if r~ok then do
  o=.GaOutput~new(r~output)
  call check o~generations=50 & r~steps=50 & o~evaluations=5000, "GA.STATUS: 50 generations, 5000 evaluations; steps" r~steps
end
r2=g~run(pk, "GA.ONEMAX", "G1.P1", 2, 1, j1~blob, 60000)
call check r2~ok & r2~output==r~output, "exact replay: the same job again, on the same resident guest, gives the same bytes"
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
call check r~status=="REFUSED" & r~msg~pos("not a built-in GA fitness")>0, "dev46: an unknown entry is refused before anything boots:" r~msg
r=g~run(pk, "GA.ONEMAX", "G1.P1", 7, 1, "", 60000)
call check r~status=="REFUSED", "an empty job is refused before anything boots"
jo=g~logs~at("JobOutput")["text"]
call check jo~left(28)=="GA RUN inv=5 status=REFUSED ", "the guest's console line for the invocation comes back as the job output (got" jo~left(min(60, jo~length))~changeStr("0a"x, " ")")"
call check g~gaBoots=5, "dev42: one resident guest served all five invocations that reached it, refusals included ("g~gaBoots")"
call SysFileTree work"/g1/up.bin", "u.", "FSO"
rd=""; if u.0>0 then rd=charin(u.1, 1, 160); call stream u.1, "c", "close"
call check rd~pos("personality=rexxos_umi_ga v=0.1-dev2.1")>0 & rd~pos("wait=hlt")>0, "dev46: the guest says it halts between jobs: wait=hlt in its readiness"
/* dev46: the dev2 genomes and built-ins, each against the host engine (jobs as the GA package's own qualify_ga.rex) */
numeric digits 30
d=.array~new
do a=0 to 11; row=.array~new; do b=0 to 11; row~append(10*(abs(a//4-b//4)+abs(a%4-b%4))); end; d~append(row); end
jt=.GaJob~new("G1.T"); jt~genomeType=5; jt~maximise=.false; jt~crossover=5; jt~mutation=6
jt~genomeLength=12; jt~mutationRate=2**30; jt~populationSize=120; jt~generationLimit=300; jt~seed=17; jt~reference=.GaJob~tspReference(d)
jr=.GaJob~new("G1.R"); jr~genomeType=4; jr~fitnessType=2; jr~maximise=.false; jr~crossover=4; jr~mutation=4
jr~genomeLength=5; jr~lowerBound=-5.12; jr~upperBound=5.12; jr~mutationStep=0.3; jr~mutationRate=2**31%5; jr~generationLimit=100; jr~seed=12
ji=.GaJob~new("G1.I"); ji~genomeType=3; ji~maximise=.false; ji~crossover=3; ji~mutation=3
ji~genomeLength=8; ji~lowerBound=-1000; ji~upperBound=1000; ji~mutationStep=20; ji~mutationRate=2**31%8; ji~generationLimit=80; ji~seed=15
jk=.GaJob~new("G1.K"); jk~genomeLength=10; jk~generationLimit=100; jk~seed=19
jk~reference=.GaJob~knapsackReference(.array~of(5,4,6,3,8,2,7,4,5,6), .array~of(10,40,30,50,35,25,15,45,20,30), 25)
step=8
do x over .array~of(.array~of(jt, "GA.TSP", "TSP, 12 cities, permutation genome, OX1 + inversion, GA.REFERENCE"), ,
                    .array~of(jr, "GA.RASTRIGIN", "Rastrigin on f64, L=5"), .array~of(ji, "GA.SPHERE", "Sphere on i64, L=8"), ,
                    .array~of(jk, "GA.KNAPSACK", "knapsack, 10 items, GA.REFERENCE"))
  j=x[1]; r=g~run(pk, x[2], j~job, step, 1, j~blob, 120000); step+=1
  want=hostRun(j~blob, j~job, x[2])
  bf=""; if r~ok then bf=.GaOutput~new(r~output)~bestFitness
  call check r~ok & want\=="" & r~output==want, "dev46:" x[3]": byte-identical to the host engine (best fitness" bf~left(24)";" r~msg")"
end
call check g~gaBoots=9, "dev46: the same resident guest served the four dev2 jobs too ("g~gaBoots")"
/* dev48: the guest's clock (GA dev2.1): kvmclock under KVM, the TSC otherwise; the line from the last invocation */
dg=g~gaDiagnostics; ac=value("GRID_UMI_ACCEL",,"ENVIRONMENT")
if ac=="kvm" then call check dg~pos("clock=kvmclock")>0 & dg~pos("ns_published=")>0, "dev48: under KVM the guest stamps kvmclock (got" cut(dg~substr(max(1, dg~pos("clock="))), 120)")"
else call check dg~pos("clock=tsc")>0 & dg~pos("published=")>0, "dev48: under" ac "the guest's clock is its TSC (got" cut(dg~substr(max(1, dg~pos("clock="))), 60)")"
g~stop
/* dev42: resident against a fresh guest per invocation (GRID_UMI_RESIDENT=0): the same bytes; the time each takes */
g=.UmiNativeHost~new("G2.u1", work"/g2", 16, .nil, "ga"); ignore=g~start; pk=g~load("GA.ONEMAX builtin")
t0=time("E"); do n=1 to 5; ra=g~run(pk, "GA.ONEMAX", "G1.P1", n, 1, j1~blob, 60000); end; tr=(time("E")-t0)/5
call SysFileTree work"/g2/qemu.self.pid", "q.", "FSO"
qp=0; if q.0=1 then qp=linein(q.1)
c1=cpuTicks(qp); call SysSleep 1; c2=cpuTicks(qp)
call check qp>0 & c1\==-1 & c1==c2 & procState(qp)=="T", "between invocations the resident guest is frozen (state" procState(qp)") and uses no CPU (ticks" c1 "then" c2 "a second later)"
call value "GRID_UMI_RESIDENT", "0", "ENVIRONMENT"
t0=time("E"); do n=6 to 10; rb=g~run(pk, "GA.ONEMAX", "G1.P1", n, 1, j1~blob, 60000); end; tf=(time("E")-t0)/5
call value "GRID_UMI_RESIDENT", "", "ENVIRONMENT"
call check ra~ok & rb~ok & ra~output==rb~output & ra~output==want1, "resident and fresh give the host engine's bytes: resident" format(tr*1000,,0) "ms, fresh guest" format(tf*1000,,0) "ms per invocation"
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
/* dev42: a resident fake that refuses invocation 1 properly (it stays resident) and answers invocation 2 with a stale
   header (invocation 1 again): refused, and the next invocation boots a fresh guest */
f=work"/fakega-stale.sh"
t="#!/bin/bash"||"0a"x|| ,
  'prev=; for a in "$@"; do case "$a" in *id=up,mem-path=*) UP=${a#*mem-path=}; UP=${UP%%,*};; *id=down,mem-path=*) DOWN=${a#*mem-path=}; DOWN=${DOWN%%,*};; esac; [ "$prev" = -pidfile ] && echo $$ > "$a"; prev=$a; done'||"0a"x|| ,
  'printf "UMI ABI2 READY gen=1\npersonality=rexxos_umi_ga v=fake\n" | dd of="$UP" conv=notrunc status=none'||"0a"x|| ,
  'for k in 1 2; do'||"0a"x|| ,
  '  while [ "$(od -A n -t u8 -j 4096 -N 8 "$DOWN" | tr -d " ")" != $k ]; do sleep 0.01; done'||"0a"x|| ,
  '  printf "v=1\ngen=1\ninv=$k\nstatus=REFUSED\ncode=\nmsg=GA REFUSED reason=3 fake\nout_off=0\nout_len=0\nout_sha256=\nsteps=0\n" > "$UP.t"; dd if="$UP.t" of="$UP" bs=1 seek=8192 conv=notrunc status=none'||"0a"x|| ,
  '  L=$(stat -c %s "$UP.t"); python3 -c "import struct,sys;f=open(sys.argv[1],\"r+b\");f.seek(4104);f.write(struct.pack(\"<QQII\",1,1,$L,0));f.flush();f.seek(4096);f.write(struct.pack(\"<Q\",$k))" "$UP"'||"0a"x|| ,
  'done; sleep 30'||"0a"x
call SysFileDelete f; call charout f, t; call charout f; address system "chmod 755 '"f"'"
call value "GRID_UMI_QEMU", f, "ENVIRONMENT"; .UmiNativeHost~forget
x=.UmiNativeHost~new("F.stale", work"/f-stale", 16, .nil, "ga"); ignore=x~start; pk=x~load("GA.ONEMAX builtin")
r1=x~run(pk, "GA.ONEMAX", "J9.P1", 1, 1, .GaJob~new("J9.P1")~blob, 20000); b1=x~gaBoots
r2=x~run(pk, "GA.ONEMAX", "J9.P1", 2, 1, .GaJob~new("J9.P1")~blob, 20000); b2=x~gaBoots
pk=x~load("GA.ONEMAX builtin")      /* a restart is a new generation: its packages are loaded again */
r3=x~run(pk, "GA.ONEMAX", "J9.P1", 3, 1, .GaJob~new("J9.P1")~blob, 20000); b3=x~gaBoots
call check r1~status=="REXX_ERROR" & b1=1 & r2~status=="REFUSED" & r2~msg~pos("invocation 2")>0 & b2=0 & r3~status=="REXX_ERROR" & b3=1, ,
  "a resident guest's stale answer (invocation 1 again for 2) is refused; it stays for its own refusal, and a fresh one boots after ("r1~status b1 r2~status b2 r3~status b3 r3~msg")"
x~stop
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
cpuTicks: procedure          /* utime+stime of a process, -1 if gone */
  use arg q
  f=.stream~new("/proc/"q"/stat"); if f~open("read")\=="READY:" then return -1
  d=f~linein; ignore=f~close
  parse var d . ") " st . . . . . . . . . . ut stm .
  return ut+stm
procState: procedure
  use arg q
  f=.stream~new("/proc/"q"/stat"); if f~open("read")\=="READY:" then return "gone"
  d=f~linein; ignore=f~close
  parse var d . ") " st .
  return st
cut: procedure                             /* dev48: at most n characters, never padded */
  use arg t, n
  return t~left(min(n, t~length))
hostRun: procedure expose work oracle      /* the GA package's host engine on the same job: the oracle */
  use arg blob, job, entry=""                /* dev46: a dev2 built-in is named to the engine ("engine ENTRY") */
  i=work"/oracle.in"; o=work"/oracle.out"
  call SysFileDelete i; call SysFileDelete o
  call charout i, blob; call stream i, "c", "close"
  how=""; if entry\=="" then how="engine" entry
  address system "'"oracle"' '"i"' '"o"' '"job"'" how ">/dev/null 2>&1"
  if \SysFileExists(o) then return ""
  d=charin(o, 1, stream(o, "c", "query size")); call stream o, "c", "close"
  if d==.nil then return ""
  return d
fakeGa: procedure            /* a fake GA guest: says it is ready, waits for the run, answers with text, header inv */
  use arg work, n, text, hinv
  f=work"/fakega-"n".sh"
  t="#!/bin/bash"||"0a"x|| ,
    'prev=; for a in "$@"; do case "$a" in *id=up,mem-path=*) UP=${a#*mem-path=}; UP=${UP%%,*};; *id=down,mem-path=*) DOWN=${a#*mem-path=}; DOWN=${DOWN%%,*};; esac; [ "$prev" = -pidfile ] && echo $$ > "$a"; prev=$a; done'||"0a"x|| ,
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
