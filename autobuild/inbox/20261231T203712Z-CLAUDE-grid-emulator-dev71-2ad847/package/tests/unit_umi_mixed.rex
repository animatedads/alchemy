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
call check j~personality=="java" & j~backend~pos("java ee1843f74a9bd462")>0, "Java backend (Muse's Java µMI dev78):" j~backend
ignore=j~start
st=.directory~new; st["k"]=j~load(jar)
r=jrun(j, st, jar, "compute", 1, "0", 60000)
call check r~ok & r~output=="100", "Main.compute 0, Main.class and Helper.class sent as slots: tableswitch + Helper.twice + 100 =" got(r, 100)
r=jrun(j, st, jar, "cube", 2, "5", 60000)
call check r~ok & r~output=="125", "Cube.cube 5 from the same bundle =" got(r, 125)
r=jrun(j, st, jar, "nosuch", 3, "1", 60000)
call check r~status=="CRASHED", "a method the bundle has not got: the guest stops (QEMU exit 35), CRASHED, never an answer ("r~msg")"
call check refusedBy("j~load('not a jar')", "UMIJAR1"), "LOAD refuses a Java job that is not a class bundle"
call check refusedBy("j~load(umiJarOf(.array~of(.array~of('Evil.class', 'not a class'))))", "not a class file"), "LOAD refuses a 'class' that is not a class file"
r=j~run(st["k"], "compute", "J1.P1", 4, 1, "x", 60000)
call check r~status=="REFUSED", "a Java argument that is not a whole number is refused before anything boots"
/* dev37: Rexx again, on the other side: a compiled NetRexx program with NetRexx's own runtime, all 43 classes brought
   by the job, in the Java µMI under the ooRexx parent (the bundle's netrexx-classes and testdate.class, Muse's) */
b=value("GRID_UMI_JAVA_BUNDLE",,"ENVIRONMENT")
if SysFileExists(b"/testdate.class") then do
  nr=.array~new
  f=b"/testdate.class"; nr~append(.array~of("testdate.class", charin(f, 1, stream(f, "c", "query size")))); call stream f, "c", "close"
  call SysFileTree b"/netrexx-classes/*.class", "c.", "FO"
  do q=1 to c.0; nr~append(.array~of(filespec("N", c.q), charin(c.q, 1, stream(c.q, "c", "query size")))); call stream c.q, "c", "close"; end
  nj=umiJarOf(nr); sn=.directory~new; sn["k"]=j~load(nj)
  r=jrun(j, sn, nj, "main", 5, "", 120000)
  /* dev64: since Java µMI dev43 a void main's result is its last stdout line (Muse's README), so the job's answer is
     NetRexx's own: the Julian date of 10 Mar 1962, computed in the guest, and its check against 1962069.  (Up to
     dev42 the result was main's 0, which proved only that it ran.) */
  wantnr="date('J','10 Mar 1962') ==> 1962069 : 1962069"
  call check r~ok & r~output~space==wantnr & nr~items==43, "NetRexx in the Java µMI: testdate.class with NetRexx's 42 runtime classes ('$' names included) sent as 43 slots; the job's answer is NetRexx's own line:" got(r, r~output)
end
else say "SKIP NetRexx: the Java bundle carries no testdate.class and netrexx-classes"
/* dev69: a Java job asks its MI while it runs, over the message slot of the banks (UmiService: Muse, Java µMI dev61) */
f=here"UmiMessageTest.class"; mj=.array~of(.array~of("UmiMessageTest.class", charin(f, 1, stream(f, "c", "query size")))); call stream f, "c", "close"
mk=j~load(umiJarOf(mj)); mi=.JavaDesk~new
do t over .array~of("sum 20|sum 2870", "big 50000|same 50000", "big 1048500|same 1048500", "fails 9|error true, then 81")
  parse var t e a "|" want
  mi~n=0; r=j~run(mk, e, "J1.P1", 6, 1, a, 120000, "", mi)
  call check r~ok & r~output==want, "Java asks its MI ("mi~n "requests):" e a "=" got(r, want)
end
/* dev71: the wide slot, 1 MiB for one message (Muse, dev78).  m: how many messages it takes; with 4096 bytes for each 2,000,000 took 489.
   dev78 itself holds an answer of 2,000,000 bytes and not one of 2,500,000, by either slot: its arena is 17 MiB */
do t over .array~of("big 4096|same 4096|1", "big 4097|same 4097|1", "big 1000000|same 1000000|1", "grow 2000000|whole 2000000|2")
  parse var t e a "|" want "|" m
  t0=time("E"); r=j~run(mk, e, "J1.P1", 6, 2, a, 120000, "", mi); t1=(time("E")-t0)~format(, 2)
  call check r~ok & r~output==want & j~messages=m, "Java, the wide slot:" e a "=" got(r, want)", messages" j~messages "of" m", " t1 "s"
end
r=j~run(mk, "grow", "J1.P1", 6, 3, 8388609, 120000, "", mi)
call check \r~ok & r~msg~pos("uncaught exception org.netrexx.umi.UmiServiceException")>0, "an exception that leaves a Java job is the job's error, not the answer 0 (an answer over 8 MiB):" r~status r~msg~left(90)~strip
r=j~run(mk, "grow", "J1.P1", 6, 5, -1, 60000, "", mi)
call check \r~ok & r~msg~pos("uncaught exception")>0, "the same for an error of the MI:" r~status r~msg~left(90)~strip
r=j~run(mk, "sum", "J1.P1", 6, 4, 3, 60000, "", mi)
call check r~ok & r~output=="sum 14", "and the next run is served:" got(r, "sum 14")
r=j~run(mk, "alone", "J1.P1", 7, 1, "3", 60000)
call check r~ok & r~output=="refused", "a run without a handler is refused at once by its guest, it does not wait:" got(r, "refused")
mj~append(.array~of("org/netrexx/umi/UmiService.class", cl("UmiService"))); mj~append(.array~of("org/netrexx/umi/UmiServiceException.class", cl("UmiServiceException"))); mo=j~load(umiJarOf(mj))
r=j~run(mo, "alone", "J1.P1", 7, 2, "3", 60000)
call check r~ok & r~output=="refused", "the same when the job brings the class itself:" got(r, "refused")
r=j~run(mo, "sum", "J1.P1", 7, 3, "3", 60000, "", mi)
call check r~ok & r~output=="sum 14", "and with a handler its own class is used:" got(r, "sum 14")
r=j~run(mk, "forbidden", "J1.P1", 8, 1, "3", 60000, "", mi)
call check \r~ok & r~msg~pos("FORMAT_DISK is not offered")>0, "an operation that the MI does not offer ends the run ("r~status r~msg~left(80)")"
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

/* dev38: three languages under one parent at once: four ooRexx, four Java and four Python µMIs (ChatGPT's genuine
   CPython 3.13.5, Python µMI v0.1-dev10), each a real QEMU guest per job, the same banks, BIOS and judge */
if value("GRID_UMI_PYTHON_BUNDLE",,"ENVIRONMENT")\=="" then do
  py=.UmiNativeHost~new("P1.u1", work"/p1", 16, .nil, "python")
  call check py~backend~pos("python 486b0a6b64426622")>0, "Python backend (ChatGPT's Python µMI dev10, genuine CPython 3.13.5):" py~backend
  ignore=py~start
  r=py~run(py~load("import json"||"0a"x||"def cube(a, s):"||"0a"x||"    print('from CPython')"||"0a"x||"    return json.dumps([int(a)**3, 'ok'])"), "cube", "P1.P1", 1, 1, "4", 120000)
  call check r~ok & r~output=='[64, "ok"]' & py~logs~at("JobOutput")["text"]=="from CPython"||"0a"x, "a Python job's own function, json and print through the banks:" got(r, '[64, "ok"]')
  r=py~run(py~load("def main(a, s):"||"0a"x||"    raise ValueError('rollback')"), "main", "P1.P1", 2, 1, "", 120000)
  call check r~status=="REXX_ERROR" & r~msg=="ValueError: rollback" & r~code=="", "a Python exception is the job's own error, its text the message ("r~msg")"
  pp=.UmiProvision~new; pp~input("in", "a"||"00"x||"b"); pp~output("out", 8); py~provide(pp)
  r=py~run(py~load("def main(a, s):"||"0a"x||"    s.write('out', s.read('in') + a)"||"0a"x||"    return b'42'"), "main", "P1.P1", 3, 1, "c", 120000)
  call check r~ok & r~output=="42" & py~collect("out")=="a"||"00"x||"bc", "binary slots through CPython (an embedded NUL kept), the output collected by the parent"
  py~stop
  rx=.UmiPool~new("MIR", 4, work"/rexx3", .nil, "rexx")
  jv=.UmiPool~new("MIJ", 4, work"/java3", .nil, "java")
  pv=.UmiPool~new("MIP", 4, work"/python3", .nil, "python")
  rj=.UmiJobs~new(.nil, "R3"); rj~uMI(rx)
  jj=.UmiJobs~new(.nil, "J3"); jj~uMI(jv)
  pj=.UmiJobs~new(.nil, "P3"); pj~uMI(pv)
  pyitem="def cube(a, s):"||"0a"x||"    return str(int(a) ** 3)"||"0a"x
  do n=1 to 4; ignore=rj~addEntry(item, "sq", n); ignore=jj~addEntry(jar, "cube", n); ignore=pj~addEntry(pyitem, "cube", n); end
  t0=time("E")
  rj~start; jj~start; pj~start
  do until rj~completed = .true; rj~wait; end
  do until jj~completed = .true; jj~wait; end
  do until pj~completed = .true; pj~wait; end
  el=format(time("E")-t0,,1)
  a1=rj~results; a2=jj~results; a3=pj~results; ok=(a1~items==4 & a2~items==4 & a3~items==4)
  do n=1 to 4; if a1[n]\=n**3 | a2[n]\=n**3 | a3[n]\=n**3 then ok=.false; end
  call check ok, "three languages at once under one parent: 4 ooRexx, 4 Java and 4 Python jobs on four µMIs each, every cube right in all three, in" el"s"
  rx~stop; jv~stop; pv~stop
end
else say "SKIP Python: GRID_UMI_PYTHON_BUNDLE names no bundle"

/* dev39: a fourth guest, the Rust µMI witness: its fixed work is FNV-1a 64 of the frame it received, so the parent
   checks it against the frame it sent; then four languages at once */
if value("GRID_UMI_RUST_BUNDLE",,"ENVIRONMENT")\=="" then do
  rs=.UmiNativeHost~new("S1.u1", work"/s1", 16, .nil, "rust")
  call check rs~backend~pos("rust 38431d84eef01ef2")>0, "Rust backend:" rs~backend
  ignore=rs~start
  r=rs~run(rs~load("hello"), "fnvjob", "S1.P1", 1, 1, "some argument bytes", 60000)
  call check r~ok & r~output==fnv1a(rs~lastFrame), "the Rust guest's FNV-1a of the frame equals the parent's own of the frame it sent:" got(r, fnv1a(rs~lastFrame))
  call check rs~logs~at("JobOutput")["text"]~pos("source=fnvjob")>0, "its job log comes back"
  rs~stop
  if value("GRID_UMI_PYTHON_BUNDLE",,"ENVIRONMENT")\=="" then do
    rx=.UmiPool~new("MIR4", 3, work"/rexx4", .nil, "rexx"); jv=.UmiPool~new("MIJ4", 3, work"/java4", .nil, "java")
    pv=.UmiPool~new("MIP4", 3, work"/python4", .nil, "python"); sv=.UmiPool~new("MIS4", 3, work"/rust4", .nil, "rust")
    rj=.UmiJobs~new(.nil, "R4"); rj~uMI(rx); jj=.UmiJobs~new(.nil, "J4"); jj~uMI(jv)
    pj=.UmiJobs~new(.nil, "P4"); pj~uMI(pv); sj=.UmiJobs~new(.nil, "S4"); sj~uMI(sv)
    do n=1 to 3; ignore=rj~addEntry(item, "sq", n); ignore=jj~addEntry(jar, "cube", n); ignore=pj~addEntry(pyitem, "cube", n); ignore=sj~addEntry("job", "fnv", n); end
    t0=time("E"); rj~start; jj~start; pj~start; sj~start
    do q over .array~of(rj, jj, pj, sj); do until q~completed = .true; q~wait; end; end
    el=format(time("E")-t0,,1)
    a1=rj~results; a2=jj~results; a3=pj~results; a4=sj~results; ok=(a4~items==3)
    do n=1 to 3; if a1[n]\=n**3 | a2[n]\=n**3 | a3[n]\=n**3 | a4[n]~verify("0123456789")>0 | a4[n]~length>20 then ok=.false; end   /* FNV-1a 64: up to 20 digits */
    call check ok, "four languages at once under one parent: 3 jobs each on three ooRexx, Java, Python and Rust µMIs (twelve QEMU guests), every answer right, in" el"s"
    rx~stop; jv~stop; pv~stop; sv~stop
    /* dev41: a fifth, the GA µMI (assembler, no language runtime): five at once, the GA outputs against the GA
       package's host engine */
    gb=value("GRID_UMI_GA_BUNDLE",,"ENVIRONMENT")
    if gb\=="" then do
      rx=.UmiPool~new("MIR5", 2, work"/rexx5", .nil, "rexx"); jv=.UmiPool~new("MIJ5", 2, work"/java5", .nil, "java")
      pv=.UmiPool~new("MIP5", 2, work"/python5", .nil, "python"); sv=.UmiPool~new("MIS5", 2, work"/rust5", .nil, "rust")
      gv=.UmiPool~new("MIG5", 2, work"/ga5", .nil, "ga")
      rj=.UmiJobs~new(.nil, "R5"); rj~uMI(rx); jj=.UmiJobs~new(.nil, "J5"); jj~uMI(jv)
      pj=.UmiJobs~new(.nil, "P5"); pj~uMI(pv); sj=.UmiJobs~new(.nil, "S5"); sj~uMI(sv); gj=.UmiJobs~new(.nil, "G5"); gj~uMI(gv)
      blobs=.array~new
      do n=1 to 3
        ignore=rj~addEntry(item, "sq", n); ignore=jj~addEntry(jar, "cube", n); ignore=pj~addEntry(pyitem, "cube", n); ignore=sj~addEntry("job", "fnv", n)
        b=.GaJob~new("G5.i"n); b~seed=100+n; blobs[n]=b~blob; ignore=gj~addEntry("GA.ONEMAX builtin", "GA.ONEMAX", blobs[n])
      end
      t0=time("E"); rj~start; jj~start; pj~start; sj~start; gj~start
      do q over .array~of(rj, jj, pj, sj, gj); do until q~completed = .true; q~wait; end; end
      el=format(time("E")-t0,,1)
      a1=rj~results; a2=jj~results; a3=pj~results; a4=sj~results; a5=gj~results; ok=(a4~items==3 & a5~items==3)
      do n=1 to 3
        if a1[n]\=n**3 | a2[n]\=n**3 | a3[n]\=n**3 | a4[n]~verify("0123456789")>0 | a4[n]~length>20 then ok=.false
        if a5[n]==.nil then ok=.false; else if a5[n]\==gaHost(gb, blobs[n], "G5.i"n) then ok=.false
      end
      call check ok, "five at once under one parent: 3 jobs each on two ooRexx, Java, Python, Rust and GA µMIs (ten QEMU guests), every answer right, the GA outputs byte-identical to the host engine, in" el"s"
      rx~stop; jv~stop; pv~stop; sv~stop; gv~stop
      /* dev43: a sixth, cREXX (Adrian Sutherland's VM, ChatGPT's guest): six at once, its RXBIN fixtures' products */
      cb=value("GRID_UMI_CREXX_BUNDLE",,"ENVIRONMENT")
      if cb\=="" then do
        rx=.UmiPool~new("MIR6", 2, work"/rexx6", .nil, "rexx"); jv=.UmiPool~new("MIJ6", 2, work"/java6", .nil, "java")
        pv=.UmiPool~new("MIP6", 2, work"/python6", .nil, "python"); sv=.UmiPool~new("MIS6", 2, work"/rust6", .nil, "rust")
        gv=.UmiPool~new("MIG6", 2, work"/ga6", .nil, "ga"); cv=.UmiPool~new("MIC6", 2, work"/crexx6", .nil, "crexx")
        rj=.UmiJobs~new(.nil, "R6"); rj~uMI(rx); jj=.UmiJobs~new(.nil, "J6"); jj~uMI(jv); pj=.UmiJobs~new(.nil, "P6"); pj~uMI(pv)
        sj=.UmiJobs~new(.nil, "S6"); sj~uMI(sv); gj=.UmiJobs~new(.nil, "G6"); gj~uMI(gv); cj=.UmiJobs~new(.nil, "C6"); cj~uMI(cv)
        prs=.array~of("7 9", "13 17", "125 8"); blobs=.array~new
        do n=1 to 3
          ignore=rj~addEntry(item, "sq", n); ignore=jj~addEntry(jar, "cube", n); ignore=pj~addEntry(pyitem, "cube", n); ignore=sj~addEntry("job", "fnv", n)
          b=.GaJob~new("G6.i"n); b~seed=200+n; blobs[n]=b~blob; ignore=gj~addEntry("GA.ONEMAX builtin", "GA.ONEMAX", blobs[n])
          parse value prs[n] with x y; f=cb || "/fixtures/" || x || "-" || y || ".rxbin"
          m=charin(f, 1, stream(f, "c", "query size")); call stream f, "c", "close"; ignore=cj~addEntry(m, "main", "")
        end
        t0=time("E"); rj~start; jj~start; pj~start; sj~start; gj~start; cj~start
        do q over .array~of(rj, jj, pj, sj, gj, cj); do until q~completed = .true; q~wait; end; end
        el=format(time("E")-t0,,1)
        a1=rj~results; a2=jj~results; a3=pj~results; a4=sj~results; a5=gj~results; a6=cj~results; ok=(a4~items==3 & a5~items==3 & a6~items==3)
        do n=1 to 3
          if a1[n]\=n**3 | a2[n]\=n**3 | a3[n]\=n**3 | a4[n]~verify("0123456789")>0 | a4[n]~length>20 then ok=.false
          if a5[n]==.nil then ok=.false; else if a5[n]\==gaHost(gb, blobs[n], "G6.i"n) then ok=.false
          parse value prs[n] with x y; if a6[n]\==x*y then ok=.false
        end
        call check ok, "six at once under one parent: 3 jobs each on two ooRexx, Java, Python, Rust, GA and cREXX µMIs (twelve QEMU guests), every answer right, in" el"s"
        rx~stop; jv~stop; pv~stop; sv~stop; gv~stop; cv~stop
      end
      else say "SKIP six at once: GRID_UMI_CREXX_BUNDLE names no bundle"
    end
    else say "SKIP five at once: GRID_UMI_GA_BUNDLE names no bundle"
  end
end
else say "SKIP Rust: GRID_UMI_RUST_BUNDLE names no bundle"
address system "chmod -R u+w '"work"'; rm -rf -- '"work"'"
say "RESULT pass="pass "fail="fail
exit (fail>0)

check:
  use arg ok, what
  if ok then do; pass+=1; say "PASS" what; end; else do; fail+=1; say "FAIL" what; end
  return
fnv1a: procedure          /* FNV-1a 64 */
  numeric digits 60
  use arg s
  h=x2d("cbf29ce484222325"); p=x2d("100000001b3"); m=2**64
  do i=1 to s~length; h=c2d(bitxor(d2c(h, 8), d2c(c2d(s~substr(i, 1)), 8))); h=(h*p)//m; end
  return h
gaHost: procedure expose work     /* dev41: the GA package's host engine (ga_host, in the GA bundle) on the same job */
  use arg gb, blob, job
  i=work"/oracle.in"; o=work"/oracle.out"
  call SysFileDelete i; call SysFileDelete o
  call charout i, blob; call stream i, "c", "close"
  address system "'"gb"/ga_host' '"i"' '"o"' '"job"' >/dev/null 2>&1"
  if \SysFileExists(o) then return ""
  d=charin(o, 1, stream(o, "c", "query size")); call stream o, "c", "close"
  return d
refusedBy:
  signal on syntax name refusedOk
  interpret "ignore=" arg(1)
  return .false
refusedOk:
  m=condition("O")~additional; if m~isA(.array) then m=m[1]
  return m~string~pos(arg(2))>0
::routine cl
  use arg n
  f=value("GRID_UMI_JAVA_BUNDLE",,"ENVIRONMENT")"/umi-classes/org/netrexx/umi/"n".class"; b=charin(f, 1, stream(f, "c", "query size")); call stream f, "c", "close"
  return b
::class JavaDesk
::attribute n
::method init; expose n; n=0
::method umiOps; return "SQUARE ECHO BAD GROW"
::method umiService
  expose n
  use strict arg op, data
  n+=1
  if op=="SQUARE" then return data*data
  if op=="GROW" then return copies("abcdefghijklmnopqrstuvwxyz", data%26+1)~left(data)
  if op=="BAD" then raise syntax 93.900 array("not today")
  return data
::requires "UmiNativeHost.cls"
::requires "ga_job.cls"     /* dev41: GaJob, the GA package's own job builder */
::requires "UmiJobs.cls"
::requires "GridEmulator.cls"

/* dev45: what a check got, and on failure what it wanted, so a report alone can be diagnosed */
::routine got
  use arg r, want
  if r~ok then do
    if r~output==want then return r~output
    return r~output "(want" want")"
  end
  return "nothing: status" r~status", message" r~msg "(want" want")"

/* dev63: Java dev42 carries Muse's run-header fix; dev45-dev62 ran an item again once when Java dev14 tore the UP run
   header (REQ-00012079).  That allowance is gone: any refusal is a FAIL. */
::routine jrun
  use arg j, st, blob, entry, step, arg, dl
  r=j~run(st["k"], entry, "J1.P1", step, 1, arg, dl)
  return r
