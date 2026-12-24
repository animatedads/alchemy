/* unit_umijobs.rex RUNDIR -- Tom Dyer's µMI jobs, as he wrote them (13 Dec 2026), on a pool of six µMIs
   (rexxos_grid_emulator v0.1-dev27).  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), grid chat.
     myfile = a file's contents, a chunk at a time;  jobs~uMI(umi~mu("aa")~mi("123"));
     do while myfile~chunks > 0; jobs~add(processdatafromfile, myfile); end;  jobs~start;
     do until jobs~completed = .true; jobs~wait; end;  say jobs~results
   Checks: every chunk's result, in the order added, equals the same routine run here; all six µMIs used; a µMI
   killed from outside mid-run: its item is run again on a new generation and the run still completes; a chunk that
   loops for ever: DEADLINE three times, then that item alone fails; a chunk that raises: failed at once, not
   retried; another MI's pool is refused; no µMI process is left after stop. */
parse arg run .
pass=0; fail=0
call value "GRID_REXX", value("GRID_REXX",,"ENVIRONMENT"), "ENVIRONMENT"
data=.mutablebuffer~new
do i=1 to 1200; data~append("customer" i "spent" i*7//1000 "pence on line" i "0a"x); end
pool=.UmiPool~new("MI123", 6, run"/umi")
umi=.UmiGrid~new("aa", "123", pool)

/* ---- 1. Tom's loop, as written ---- */
myfile=.UmiChunks~new(data~string, 2000)
call check myfile~chunks>10, "the file is" myfile~chunks "chunks"
want=myfile~chunks
jobs=.UmiJobs~new(.context~package, "T1")
jobs~uMI(umi~mu("aa")~mi("123"))
do while myfile~chunks > 0
  ignore=jobs~add(processdatafromfile, myfile)
end
ignore=jobs~add(processdatafromfile, "PAUSE")  /* a slow item, so the kill below lands mid-run */
want+=1
killer=.Killer~new(pool); killer~go       /* the µMI running chunk 3 (it pauses 2 s) is killed from outside, once */
t0=time("E")
jobs~start
do until jobs~completed = .true
  ignore=jobs~wait
end
secs=format(time("E")-t0,,2)
say jobs~results~string~left(200)"..."
ref=.UmiChunks~new(data~string, 2000); ok=1
do i=1 to want-1; if jobs~results[i]\==processdatafromfile(ref~nextChunk, "T1.i"i, i) then ok=0; end
if jobs~results[want]\=="PAUSED" then ok=0
call check ok & jobs~failures=0, want "chunks: every result, in the order added, equals the routine run here ("secs"s)"
used=0; do i=1 to 6; if SysFileExists(run"/umi/u"i"/guest.1.log") then used+=1; end
call check used=6, "all six µMIs of the pool took work"
call check pool~restarts=1 & killer~killed>0, "the µMI running the slow item was killed from outside mid-run (µMI" killer~killed"); the item ran again and the run completed"

/* ---- 2. one chunk loops for ever, one raises ---- */
jobs=.UmiJobs~new(.context~package, "T2", .nil, 1500)
jobs~uMI(pool)
do i=1 to 12
  c="line" i; if i=5 then c="LOOP"; if i=9 then c="RAISE"
  ignore=jobs~add(.routines~processdatafromfile, c)
end
jobs~start
do until jobs~completed; ignore=jobs~wait; end
call check jobs~status(5)=="FAILED" & jobs~message(5)~word(1)=="DEADLINE", "a chunk that never ends: DEADLINE three times, then it alone fails ("umiShortT(jobs~message(5))")"
call check jobs~status(9)=="FAILED" & jobs~message(9)~pos("88.900")>0 & jobs~statusCode(9)=="REXX_ERROR", "a chunk that raises: failed at once, its own error kept ("umiShortT(jobs~message(9))")"
okn=0; do i=1 to 12; if jobs~status(i)=="OK" then okn+=1; end
call check okn=10 & jobs~failures=2, "the other ten chunks completed"
call check jobs~results~string~pos("(failed)")>0, "say jobs~results shows the failed places"

/* ---- 3. only this MI's pool ---- */
signal on syntax name refused
p=umi~mu("bb")~mi("456")
call check 0, "another MI's pool was given"
signal after
refused:
call check condition("O")["MESSAGE"]~pos("belongs to its own MI")>0, "another MI's µMI pool is refused: a µMI belongs to its own MI"
after:
signal off syntax
pool~stop
call SysSleep 1.5
left=0; address system 'ps -eo args | grep -c "[u]mi-guest.rex' run'"' with output stem o.
if o.0>0 then left=o.1~strip
call check left=0, "no µMI process left after the pool stopped"
say "RESULT pass="pass "fail="fail
exit fail>0

check: procedure expose pass fail
  use arg ok, what
  if ok then do; pass+=1; say "PASS" what; end
  else do; fail+=1; say "FAIL" what; end
  return

::routine umiShortT
  return arg(1)~strip~substr(1, min(40, arg(1)~strip~length))
::routine processdatafromfile public    /* runs in a µMI: n of lines, characters, and the sum of the "spent" numbers */
  use arg chunk, job, step
  if chunk=="LOOP" then do forever; end
  if chunk=="PAUSE" then do; call SysSleep 2; return "PAUSED"; end
  if chunk=="RAISE" then raise syntax 88.900 array("JOB_TEST_RAISE in" job)
  n=0; c=0; s=0
  do l over chunk~makeArray("0a"x)
    if l=="" then iterate
    n+=1; c+=l~length; parse var l . . . v .; if datatype(v, "W") then s+=v
  end
  return n c s

::class Killer                          /* kills, once, the µMI that has been running one invocation for over a second */
::attribute killed get
::method init
  expose pool killed
  use strict arg pool; killed=0
::method go
  expose pool killed
  reply
  seen=.directory~new
  do 600 while killed=0
    do k=1 to pool~size
      h=pool~host(k); f=h~folder"/in."h~gen"."h~inv
      if \SysFileExists(f) | SysFileExists(h~folder"/out."h~gen"."h~inv) then iterate
      if \seen~hasIndex(f) then seen[f]=time("E")
      else if time("E")-seen[f]>1 then do; ignore=SysKill(-h~pid, 9); killed=k; leave; end
    end
    call SysSleep 0.05
  end
::requires "UmiJobs.cls"
::requires "rxunixsys" library
