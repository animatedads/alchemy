/* unit_fabric.rex WORK -- the starter as a program of its own, its callers in another process, Queue Fabric between them.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 24 Dec 2026. */
parse arg work .
.local~pass=0; .local~fail=0; nl="0a"x
call SysMkDir work
parse source . . me; bin=filespec("location", me)"../bin/umi-starter.rex"
.UmiHost~nativeCrypto
bp=20000+random(0, 9000)
key1=newKey(work"/k1"); key2=newKey(work"/k2")
call put work"/starter.conf", "STARTER name=T-UMI zones=UKEU,TEST most=2"nl"CALLER name=MI-BENCH zones=UKEU,TEST most=2 seconds=30"nl"CALLER name=MI-WEB zones=TEST most=1 seconds=30"nl|| ,
  "LINK caller=MI-BENCH listen=127.0.0.1:"bp "to=127.0.0.1:"bp+1 "key="work"/k1"nl"LINK caller=MI-WEB listen=127.0.0.1:"bp+2 "to=127.0.0.1:"bp+3 "key="work"/k2"nl
/* what does not start */
call put work"/bad.conf", "STARTER name=T zones=TEST"nl"LINK caller=X listen=127.0.0.1:1 to=127.0.0.1:2 key="work"/k1"nl
call check told(bin work"/bad.conf" work"/none")~pos("which is no CALLER")>0, "a link for nobody: it does not start"
address system "chmod 644" work"/k2"; call check told(bin work"/starter.conf" work"/none")~pos("may be read by others")>0, "a key others may read: it does not start"; address system "chmod 600" work"/k2"
pid=up(bin, work, "one"); call check pid>0, "the starter runs as a program of its own"
pl=umiPlacesFrom("PLACE name=T-UMI zones=UKEU,TEST me=MI-BENCH listen=127.0.0.1:"bp+1 "to=127.0.0.1:"bp "key="work"/k1")
h=.UmiRemoteHost~new("b1", pl, "UKEU"); ignore=h~start
job=nl"::routine work public"nl"  use arg a, j, s"nl"  return a~reverse j s"nl"::routine endless public"nl"  do forever; end"nl"::routine big public"nl"  use arg n"nl"  return copies(xrange(), n)"nl"-- "copies("x", 300000)nl
sj=h~load(job)
t=time("E"); r=h~run(sj, "work", "J1", 4, 1, "abc", 30000); call check r~ok & r~output=="cba J1 4", "a run over the link, with its program of 300 KB:" format(time("E")-t,,2)"s" r~status r~msg
t=time("E"); do i=1 to 5; r=h~run(sj, "work", "J1", i, 1, "abc", 30000); if r~output\=="cba J1" i then call check .false, r~status r~msg; end
call check .true, "five more, the program is there already:" format((time("E")-t)/5,,2)"s each"
t=time("E"); r=h~run(sj, "big", "J1", 8, 1, 4096, 30000); call check r~ok & r~output==copies(xrange(), 4096), "an answer of 1 MiB:" format(time("E")-t,,2)"s"
h~provide(.UmiProvision~new~heap(64)); t=time("E"); r=h~run(sj, "big", "J1", 8, 1, 14000, 30000); call check r~ok & r~output==copies(xrange(), 14000), "an answer of 3.5 MB, in four parts:" format(time("E")-t,,2)"s" r~status r~msg
h~provide(.UmiProvision~new); desk=.Desk~new; ht=.UmiRemoteHost~new("t1", pl, "UKEU"); ignore=ht~start
tj=ht~load(nl"::routine t public"nl"  use arg n; s=0; do i=1 to n; s+=.umiservice~call('ADD', i); end; return s .umiservice~call('BIG', copies('z', 200000))~length"nl"::routine slow public"nl"  return .umiservice~call('SLOW', 1)"nl)
t=time("E"); r=ht~run(tj, "t", "J", 1, 1, 20, 30000, "", desk); call check r~output=="230 200000", "a running µMI talks to its MI over the link, 21 messages:" format(time("E")-t,,2)"s" r~status r~output r~msg
r=ht~run(tj, "slow", "J", 1, 1, "", 1000, "", desk); call check r~output=="late", "an MI that thinks for 7 s about a message of a run that has 1 s:" r~status r~output r~msg
c=pl~can; call check c~items=1, "the place says what it can:" c[1]["most"] c[1]["zones"]
ms=.array~new; do i=1 to 6; x=.UmiRemoteHost~new("c"i, pl, "UKEU"); ignore=x~start; m=.Message~new(x, "run", "I", x~load(job), "work", "J4", i, 1, "n"i, 30000); m~start; ms~append(m); end
ok=0; do i=1 to 6; r=ms[i]~result; if r~output==("n"i)~reverse "J4" i then ok+=1; end; call check ok=6, "six runs at once over one link, on two µMIs:" ok
/* stop overtakes */
m=.Message~new(h, "run", "I", sj, "endless", "J3", 1, 1, "", 25000); m~start; call SysSleep 1; t=time("E"); h~stop; r=m~result
call check r~status=="STOPPED" & time("E")-t<3, "the MI stops its run over the link:" format(time("E")-t,,2)"s" r~status r~msg
/* the second caller is who its link says */
p2=umiPlacesFrom("PLACE name=T-UMI zones=UKEU,TEST me=MI-WEB listen=127.0.0.1:"bp+3 "to=127.0.0.1:"bp+2 "key="work"/k2")
x=.UmiRemoteHost~new("w1", p2, "UKEU"); ignore=x~start; r=x~run(x~load(job), "work", "J", 1, 1, "a", 1000); call check r~status=="NOT_ALLOWED", "another MI has the zones of its own line:" r~msg
/* wrong key: nothing gets in */
call SysFileDelete work"/k3"; ignore=newKey(work"/k3")
/* the starter dies in the middle of a run, and is started again */
h=.UmiRemoteHost~new("b2", pl, "UKEU"); ignore=h~start; sj=h~load(job)
m=.Message~new(h, "run", "I", sj, "endless", "J5", 1, 1, "", 25000); m~start; call SysSleep 1; t=time("E")
address system "kill -9" pid; call SysSleep 1; pid=up(bin, work, "one"); r=m~result
call check pid>0 & r~status=="LOST" & time("E")-t<15, "the starter is killed and started again: the MI knows after" format(time("E")-t,,1)"s:" r~msg
r=h~run(sj~copy, "work", "J5", 2, 1, "abc", 30000); if r~status=="REFUSED" then r=h~run(h~load(job), "work", "J5", 2, 1, "abc", 30000)
call check r~ok, "and the next run is answered:" r~status r~msg
lg=charin(work"/one/starter.log", 1, 100000); call stream work"/one/starter.log", "c", "close"
call check lg~pos("a uMI of an earlier starter ended")>0, "what the killed starter left in its folder was ended by the new one"
/* it is gone */
m=.Message~new(h, "run", "I", sj, "endless", "J6", 1, 1, "", 25000); m~start; call SysSleep 1; t=time("E"); address system "kill -9" pid; was=time("E"); r=m~result
call check r~status=="LOST" & time("E")-t<32, "it is gone for good: known after" format(time("E")-t,,1)"s"
t=time("E"); r=h~run(h~load(job), "work", "J7", 1, 1, "abc", 30000); call check r~status=="LOST" & time("E")-t<12, "and a run to a place that is not there:" format(time("E")-t,,1)"s"
/* a wrong key */
pid=up(bin, work, "three")
pl~close; p2~close
p3=umiPlacesFrom("PLACE name=T-UMI zones=UKEU,TEST me=MI-BENCH listen=127.0.0.1:"bp+1 "to=127.0.0.1:"bp "key="work"/k3")
x=.UmiRemoteHost~new("x1", p3, "UKEU"); ignore=x~start; x~wait=1; n0=lines3(work); r=x~run(x~load(job), "work", "J8", 1, 1, "abc", 1000)
call check r~status=="LOST" & lines3(work)=n0, "a link with another key: nothing reaches the starter:" r~msg
/* nobody opens that folder again: its guest ends by itself, 25 s of its own time and 30 more after its start */
do 50 until n=0; address system "pgrep -fc -- '"work"/[o]ne/p'" with output stem q. error stem e.; n=q.1; call SysSleep 1; end
call check n=0, "the µMI of a starter that never comes back ends by itself, after" format(time("E")-was,,0)"s"
/* closing */
call put work"/three/stop", "x"; do 60 while alive(pid); call SysSleep .1; end
call check \alive(pid), "FOLDER/stop ends it"
lg=charin(work"/three/starter.log", 1, 100000); call check lg~pos("closed after 0 runs")>0 & lg~pos("abc")=0, "its log:" lg~makeArray("0a"x)~lastItem
pid=up(bin, work, "four", 1); address system "kill" pid; do 60 while alive(pid); call SysSleep .1; end; call check \alive(pid), "a terminate signal ends it in order"; if alive(pid) then address system "kill -9" pid
p3~close
say "RESULT" .pass "PASS" .fail "FAIL"
exit .fail>0
check: procedure
  use arg ok, text
  if ok then do; .local~pass=.pass+1; say "PASS" text; end; else do; .local~fail=.fail+1; say "FAIL" text; end
  return
::routine up
  use arg bin, work, name, nolinks=0
  conf=work"/starter.conf"
  if nolinks then do; conf=work"/nolinks.conf"; call put conf, "STARTER name=T-UMI zones=TEST"||"0a"x; end
  out=work"/"name".out"; call SysFileDelete out; call SysFileDelete work"/"name".pid"
  address system "rexx '"bin"' '"conf"' '"work"/"name"' > '"out"' 2>&1 & echo $! > '"work"/"name".pid'"
  do 200; call SysSleep .1; if SysFileExists(out) then do; t=charin(out, 1, chars(out)); call stream out, "c", "close"; if t~pos("READY")>0 & SysFileExists(work"/"name".pid") then do; p=linein(work"/"name".pid"); call stream work"/"name".pid", "c", "close"; return p; end; if t~pos("umi-starter:")>0 then leave; end; end
  say t; return 0
::routine alive
  use arg pid
  return SysFileExists("/proc/"pid)
::routine told
  use arg cmd
  address system "rexx" cmd with output stem o. error stem e.
  t=""; do i=1 to o.0; t=t o.i; end; return t
::routine lines3
  use arg work
  n=0; f=work"/three/starter.log"; do while lines(f)>0; call linein f; n+=1; end; call stream f, "c", "close"; return n
::routine newKey
  use arg f
  k=""; do 32; k=k||random(0, 255)~d2x(2); end; k=k~lower; call SysFileDelete f; call put f, k"0a"x; address system "chmod 600 '"f"'"; return k
::routine put public
  use arg f, t
  s=.stream~new(f); s~open("write replace"); s~charout(t); s~close
::class Desk
::method umiOps; return "ADD BIG SLOW"
::method umiService
  use arg op, data
  if op=="ADD" then return data+1
  if op=="SLOW" then do; call SysSleep 7; return "late"; end
  return data
::requires "UmiFabric.cls"
