/* unit_relay.rex WORK -- a run that another node's starter runs: an MI, its own starter (zone TEST), and a peer (zone UKEU),
   three programs with Queue Fabric between them; dev4: to the peer over the XTP way, xtpd being a stand-in.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 25 Dec 2026. */
parse arg work .
.local~pass=0; .local~fail=0; nl="0a"x; call SysMkDir work
parse source . . me; bin=filespec("location", me)"../bin/umi-starter.rex"
.UmiHost~nativeCrypto; p0=29000+random(0, 900)
do k over .array~of("k1", "k2", "k3"); call newKey work"/"k; end
call put work"/m.conf", "STARTER name=M zones=TEST most=1"nl"CALLER name=MI-BENCH zones=TEST,UKEU most=2 seconds=30 relay=1"nl"CALLER name=MI-WEB zones=TEST most=1 seconds=30"nl|| ,
  "LINK caller=MI-BENCH listen=127.0.0.1:"||p0 "to=127.0.0.1:"||p0+1 "key="work"/k1"nl"XTP door="work"/dm xtpd="work"/xm"nl"PEER name=A zones=UKEU,TEST me=MU-M xtp=a/umi.run.m"nl
call put work"/a.conf", "STARTER name=A zones=UKEU,TEST most=1"nl"CALLER name=MU-M zones=UKEU,TEST most=1 seconds=30"nl"XTP door="work"/da"nl"LINK caller=MU-M xtp=m"nl
do t over .array~of("CALLER name=X zones=UKEU", "CALLER name=X zones=UKEU relay=2", "PEER name=A", "PEER name=A zones=UKEU me=MU-M listen=127.0.0.1:1 to=127.0.0.1:2 key=x", "PEER name=A zones=UKEU me=MU-M xtp=a", "CALLER name=X zones=TEST"nl"LINK caller=X xtp=a")
  call put work"/bad.conf", "STARTER name=M zones=TEST"nl||t||nl; o=told(bin work"/bad.conf" work"/none"); call check o~pos("umi-starter:")>0, "does not start:" t "|" o~strip~left(110)
end
sd=standIn(bin, work); a=up(bin, work, "a"); m=up(bin, work, "m"); call check a>0 & m>0, "two starters run"
pl=umiPlacesFrom("PLACE name=M zones=UKEU,TEST me=MI-BENCH listen=127.0.0.1:"||p0+1 "to=127.0.0.1:"||p0 "key="work"/k1")
job=nl"::routine t public"nl"  use arg a; return a~reverse"nl"::routine talk public"nl"  use arg n; s=0; do i=1 to n; s+=.umiservice~call('ADD', i); end; return s"nl"::routine endless public"nl"  do forever; end"nl"::routine put public"nl"  x=.umiservice~call('ADD', 1); do forever; end"nl|| ,
 "::routine files public"nl"  f=.umifiles; f~write('out', f~read('in')~reverse); return copies('y', 1500000)~length"nl"-- "copies("x", 200000)nl
h=.UmiRemoteHost~new("b", pl, "UKEU"); ignore=h~start; s=h~load(job); desk=.Desk~new
do i=1 to 3; t=time("E"); r=h~run(s, "t", "J", i, 1, "abc"i, 20000); call check r~output==("abc"i)~reverse, "run" i "of zone UKEU ran at the peer:" format(time("E")-t,,2)"s" r~status r~msg; end
lm=text(work"/m/starter.log"); la=text(work"/a/starter.log")
call check lm~countStr(" OK at A zone UKEU")=3 & la~countStr("MU-M b.")=3, "both logs say so"
t=time("E"); r=h~run(s, "talk", "J", 4, 1, 20, 20000, "", desk); call check r~output==230, "twenty messages between the µMI there and the MI here:" format(time("E")-t,,2)"s" r~status r~msg
h~provide(.UmiProvision~new~heap(64)~input("in", "hello")~output("out", 100)); r=h~run(s, "files", "J", 5, 1, "", 20000); call check r~output==1500000 & h~collect("out")=="olleh", "files and heap go along:" r~status r~msg; h~provide(.UmiProvision~new)
/* no room at home: the second run of zone TEST goes to the peer */
x=.UmiRemoteHost~new("c1", pl, "TEST"); ignore=x~start; y=.UmiRemoteHost~new("c2", pl, "TEST"); ignore=y~start
mx=.Message~new(x, "run", "I", x~load(job), "endless", "J", 1, 1, "", 25000); mx~start; call SysSleep 1.5
t=time("E"); r=y~run(y~load(job), "t", "J", 2, 1, "xyz", 20000); call check r~output=="zyx" & text(work"/m/starter.log")~pos("OK at A zone TEST")>0, "no room at home: it ran at the peer, after" format(time("E")-t,,1)"s"
x~stop; r=mx~result; call check r~status=="STOPPED", "the one at home was stopped"
/* stop reaches the peer */
h=.UmiRemoteHost~new("d", pl, "UKEU"); ignore=h~start; s=h~load(job); mh=.Message~new(h, "run", "I", s, "endless", "J", 6, 1, "", 25000); mh~start; call SysSleep 2; t=time("E"); h~stop; r=mh~result
do 60 until text(work"/a/starter.log")~pos(" STOPPED zone UKEU")>0; call SysSleep .1; end
call check r~status=="STOPPED" & text(work"/a/starter.log")~pos(" STOPPED zone UKEU")>0, "stopped by its MI, and the peer has ended it:" format(time("E")-t,,1)"s"
/* a peer passes nothing on, and gives a caller no more than its own file says */
h=.UmiRemoteHost~new("e", pl, "US"); ignore=h~start; r=h~run(h~load(job), "t", "J", 7, 1, "a", 1000); call check r~status=="BUSY", "a zone nobody serves:" r~msg
/* the peer dies after it had an answer from the MI: not again elsewhere, LOST; then it is gone: known at once */
h=.UmiRemoteHost~new("f", pl, "UKEU"); ignore=h~start; s=h~load(job); mh=.Message~new(h, "run", "I", s, "put", "J", 8, 1, "", 25000, "", desk); mh~start; call SysSleep 2; t=time("E"); address system "kill -9" a; r=mh~result
call check r~status=="LOST", "the peer dies: the MI knows after" format(time("E")-t,,1)"s:" r~msg
t=time("E"); r=h~run(h~load(job), "t", "J", 9, 1, "a", 1000); call check r~status=="LOST" & time("E")-t<15, "a peer that is not there:" format(time("E")-t,,1)"s" r~msg
h=.UmiRemoteHost~new("g", pl, "TEST"); ignore=h~start; r=h~run(h~load(job), "t", "J", 10, 1, "abc", 20000); call check r~output=="cba", "and the starter at home goes on"
a=up(bin, work, "a"); h=.UmiRemoteHost~new("i", pl, "UKEU"); ignore=h~start; r=h~run(h~load(job), "t", "J", 11, 1, "abc", 20000); call check r~output=="cba", "the peer is back:" r~status r~msg
call put work"/m/stop", "x"; call put work"/a/stop", "x"; do 80 while alive(m) | alive(a); call SysSleep .1; end
call check \alive(m) & \alive(a), "both end in order"; pl~close
address system "kill" sd
if alive(m) then address system "kill -9" m; if alive(a) then address system "kill -9" a
say "RESULT" .pass "PASS" .fail "FAIL"
exit .fail>0
check: procedure
  use arg ok, text
  if ok then do; .local~pass=.pass+1; say "PASS" text; end; else do; .local~fail=.fail+1; say "FAIL" text; end
  return
::routine up
  use arg bin, work, name
  out=work"/"name".out"; pf=work"/"name".pid"; call SysFileDelete out; call SysFileDelete pf
  address system "rexx '"bin"' '"work"/"name".conf' '"work"/"name"' > '"out"' 2>&1 & echo $! > '"pf"'"
  do 200; call SysSleep .1; if SysFileExists(out) then do; t=text(out); if t~pos("READY")>0 & SysFileExists(pf) then return text(pf)~translate(" ", "0a"x)~strip; if t~pos("umi-starter:")>0 then leave; end; end
  say t; return 0
::routine standIn
  use arg bin, work
  address system "rexx '"filespec("location", bin)"../tests/xtpd_stand_in.rex' '"work"/xm' m '"work"/da' > /dev/null 2>&1 & echo $! > '"work"/sd.pid'"
  do 100 until SysFileExists(work"/xm"); call SysSleep .1; end
  return text(work"/sd.pid")~translate(" ", "0a"x)~strip
::routine alive
  use arg pid
  return SysFileExists("/proc/"pid)
::routine told
  use arg cmd
  address system "timeout -s KILL 10 rexx" cmd with output stem o. error stem e.
  t=""; do i=1 to o.0; t=t o.i; end; return t
::routine text
  use arg f
  if \SysFileExists(f) then return ""
  t=charin(f, 1, max(1, chars(f))); call stream f, "c", "close"; return t
::routine newKey
  use arg f
  k=""; do 32; k=k||random(0, 255)~d2x(2); end; call SysFileDelete f; call put f, k~lower"0a"x; address system "chmod 600 '"f"'"
::routine put
  use arg f, t
  s=.stream~new(f); s~open("write replace"); s~charout(t); s~close
::class Desk
::method umiOps; return "ADD"
::method umiService; use arg o, d; return d+1
::requires "UmiFabric.cls"
