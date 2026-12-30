/* unit_starter.rex WORK LIBRARY.so -- the starter and the MI's side, in one process, with the real QEMU guest.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 24 Dec 2026.  Guest: ChatGPT; BIOS and QEMU: Muse.
   "room", the part about turns, uses a stand-in for the µMI, so that who runs when does not depend on the computer. */
parse arg work so .
.local~pass=0; .local~fail=0
.UmiHost~nativeCrypto; call SysMkDir work; nl="0a"x
sosha=umiSha(bytesOf(so))
/* 1. records */
d=.directory~new; do n over .UmiWire~fields("UMIRUN01")~makeArray(" "); d[n]=n"!"; end; d["source"]=xrange(); d["args"]=""
b=.UmiWire~pack("UMIRUN01", d); u=.UmiWire~unpack(b)
same=.true; do n over d; if u[n]\==d[n] then same=.false; end
call check same & u["kind"]=="UMIRUN01", "a RUN comes back as it was written, every byte value"
bad=0; do i=0 to b~length-1; if \.UmiWire~unpack(b~left(i))~isA(.string) then bad+=1; end
call check bad=0, "cut short at each of" b~length "places: refused"
call check .UmiWire~unpack(b||"x")~isA(.string) & .UmiWire~unpack("UMIXXX01"||b~substr(9))~isA(.string) & .UmiWire~unpack(.nil)~isA(.string), "a byte too many, an unknown kind, no string: refused"
bad=0; do i=1 to 400; x=b~overlay(random(0,255)~d2c, random(1, b~length)); y=.UmiWire~unpack(x); if \y~isA(.string) & \y~isA(.directory) then bad+=1; end
call check bad=0, "400 damaged records: read or refused, never an error"
call check .UmiWire~unpackSlots(.UmiWire~packSlots(.array~of(slot("INPUT","a",3,"xyzz"))))~isA(.string) & .UmiWire~unpackSlots(.UmiWire~packSlots(.array~of(slot("DOOR","a",3,"x"))))~isA(.string), "a slot over its capacity or of no known kind: refused"
/* 2. the starter's file */
good="STARTER name=T-UMI zones=UKEU,TEST most=2 heap=128"nl"CALLER name=BENCH zones=UKEU,TEST most=2 heap=64 seconds=30 queue=8"nl"CALLER name=OTHER zones=TEST most=1 seconds=5"nl"LIBRARY name=umicrypto file="so "sha="sosha||nl
call check .UmiStarterConfig~new(good)~problem=="", "the file is sound:" .UmiStarterConfig~new(good)~problem
do o over .array~of("", "STARTER name=a", "STARTER name=a zones=b x=1", "STARTER name=a zones=b most=065", good"CALLER name=BENCH zones=TEST", good"CALLER name=C zones=US", good"FILE a=b", good"LIBRARY name=l file=/etc/hostname sha="sosha, good"LIBRARY name=l file=/none sha="sosha, good"CALLER name=C zones=TEST seconds=0")
  p=.UmiStarterConfig~new(o)~problem
  call check p\=="", "refused:" p
end
/* 3. one µMI after the other, on the real guest */
notes=.Notes~new
st=.UmiStarter~new(.UmiStarterConfig~new(good), work"/s", notes)
ukeu=.UmiPlaces~new~~add("here", "UKEU TEST", .UmiCarrierHere~new(st, "BENCH"))
h=.UmiRemoteHost~new("b1", ukeu, "UKEU"); ignore=h~start
job=nl"::routine work public"nl"  use arg a, j, s"nl"  say 'said' a; return a~reverse j s"nl"::routine broken public"nl"  return 1/0"nl"::routine endless public"nl"  do forever; end"nl|| ,
 "::routine big public"nl"  use arg n"nl"  return copies(xrange(), n)"nl
sj=h~load(job)
t=time("E"); r=h~run(sj, "work", "J1", 4, 1, "abc", 30000)
call check r~ok & r~output=="cba J1 4", "a program runs elsewhere and answers:" r~status r~output r~msg "("format(time("E")-t,,2)"s)"
call check h~logs["JobOutput"]["text"]~pos("said abc")>0, "what it said comes back"
r=h~run(sj, "broken", "J1", 5, 1, "", 30000); call check r~status=="REXX_ERROR" & r~code~pos("42")=1, "an error of the program is its answer:" r~status r~code r~msg
g=h~gen; r=h~run(sj, "endless", "J1", 6, 1, "", 2000); call check r~status=="DEADLINE" & h~gen>g, "an endless program is ended:" r~status r~msg
r=h~run(sj, "work", "J1", 7, 1, "x", 30000); call check r~status=="REFUSED", "and, as at home, the new generation has nothing loaded:" r~msg
sj=h~load(job)
t=time("E"); r=h~run(sj, "big", "J1", 8, 1, 4096, 30000); call check r~ok & r~output~length=1048576, "an answer of 1 MiB:" r~status r~msg format(time("E")-t,,2)"s"
/* the program travels once */
wc=.CountCarrier~new(.UmiCarrierHere~new(st, "BENCH")); hw=.UmiRemoteHost~new("w", .UmiPlaces~new~~add("here", "UKEU", wc), "UKEU"); ignore=hw~start
long=job"-- "copies("x", 100000)nl; sw=hw~load(long)
r1=hw~run(sw, "work", "J", 1, 1, "a", 30000); n1=wc~bytes; r2=hw~run(sw, "work", "J", 2, 1, "b", 30000); n2=wc~bytes-n1
call check r1~ok & r2~ok & n1>100000 & n2<1000, "a program of 100 KB travels once:" n1 "bytes, then" n2
do i=1 to 17; ignore=st~ask(run1("k"i, "UKEU", 0, "::routine a"i), "BENCH"); end
n0=wc~asked; r3=hw~run(sw, "work", "J", 3, 1, "c", 30000); call check r3~ok & wc~asked=n0+2, "and again when the place no longer has it"
r=.UmiWire~unpack(st~ask(run1("p1", "TEST", 0, "", umiSha(long)), "OTHER")); call check r["status"]=="SEND_PROGRAM", "another caller does not get at it"
r=.UmiWire~unpack(st~ask(run1("p2", "TEST", 0, "::routine b", umiSha(long)), "OTHER")); call check r["status"]=="BAD_REQUEST", "a program under another one's SHA-256:" r["msg"]
/* a running µMI talks to its MI through the starter */
desk=.Desk~new; ht=.UmiRemoteHost~new("t1", ukeu, "UKEU"); ignore=ht~start
tj=ht~load(nl"::routine t public"nl"  use arg n; s=0; do i=1 to n; s+=.umiservice~call('ADD', i); end; return s .umiservice~call('BIG', copies('z', 200000))~length"nl"::routine bad public"nl"  return .umiservice~call('FAIL', 1)"nl"::routine no public"nl"  return .umiservice~call('RM', 1)"nl)
r=ht~run(tj, "t", "J", 1, 1, 20, 30000, "", desk); call check r~output=="230 200000", "twenty messages and a large one:" r~status r~output r~msg
r=ht~run(tj, "bad", "J", 1, 1, "", 30000, "", desk); call check r~status=="REXX_ERROR" & r~msg~pos("42.3")>0, "an error at the MI is an error in the job:" r~msg
r=ht~run(tj, "no", "J", 1, 1, "", 30000, "", desk); call check r~status=="REFUSED" & r~msg~pos("not offered")>0, "an operation the MI does not offer:" r~msg
r=ht~run(ht~load(nl"::routine n public"nl"  return .umiservice"nl), "n", "J", 1, 1, "", 30000); call check r~output==".UMISERVICE", "a run that offers nothing has no message slot"
/* dev7: what a place carries */
s16=.UmiStarter~new(.UmiStarterConfig~new(good~changeStr("heap=128", "heap=128 carry=16")), work"/s16", notes); h16=.UmiRemoteHost~new("t16", .UmiPlaces~new~~add("here", "UKEU", .UmiCarrierHere~new(s16, "BENCH")), "UKEU"); ignore=h16~start; h16~provide(.UmiProvision~new~heap(64))
r=h16~run(h16~load(nl"::routine t public"nl"  signal on syntax; return .umiservice~call('BIG', copies('z', 17000000))~length; syntax: return condition('O')~message~string"nl), "t", "J", 1, 1, 1, 30000, "", desk); call check r~output~pos("carries 16 MiB")>0, "a message longer than the place carries:" r~output r~msg
p=.UmiStarterConfig~new(good~changeStr("heap=128", "heap=128 carry=8"))~problem; call check p\=="", "refused:" p
/* provision */
pj=nl"::routine UmiSha256 external 'LIBRARY umicrypto UmiSha256'"nl"::routine p public"nl"  use arg a"nl"  f=.umifiles; f~write('out', f~read('in')~reverse); k=.array~new; do 5120; k~append(copies('x', 8192)); end; return UmiSha256(a) k~items"nl
h~provide(.UmiProvision~new~heap(64)~library("umicrypto", so, sosha)~input("in", "hello")~output("out", 100))
r=h~run(h~load(pj), "p", "J2", 1, 1, "abc", 30000)
call check r~output=="ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad 5120", "64 MiB of heap and the starter's own library:" r~status r~output r~msg
call check h~collect("out")=="olleh", "a file in, a file back:" h~collect("out")
/* the rules */
call refused h, job, .UmiProvision~new~heap(128), 1000, "NOT_ALLOWED", "more heap than this caller may have"
call refused h, job, .UmiProvision~new, 31000, "NOT_ALLOWED", "a longer time than this caller may have"
call refused h, job, .UmiProvision~new~library("other", so, sosha), 1000, "BAD_REQUEST", "a library this place does not have"
call refused .UmiRemoteHost~new("b2", ukeu, "TEST2")~~start, job, .nil, 1000, "BUSY", "no place serves the zone, so nothing is sent"
liar=.UmiPlaces~new~~add("here", "US", .UmiCarrierHere~new(st, "BENCH")); call refused .UmiRemoteHost~new("b3", liar, "US")~~start, job, .nil, 1000, "BUSY", "a place that does not serve the zone says so itself"
o1=.UmiPlaces~new~~add("here", "UKEU", .UmiCarrierHere~new(st, "OTHER")); call refused .UmiRemoteHost~new("b4", o1, "UKEU")~~start, job, .nil, 1000, "NOT_ALLOWED", "a caller without that zone"
o2=.UmiPlaces~new~~add("here", "UKEU", .UmiCarrierHere~new(st, "NOBODY")); call refused .UmiRemoteHost~new("b5", o2, "UKEU")~~start, job, .nil, 1000, "NOT_ALLOWED", "a caller the file does not name"
c=ukeu~can; call check c~items=1 & c[1]["zones"]=="UKEU TEST" & c[1]["most"]=2 & c[1]["running"]=0 & c[1]["libraries"]=="umicrypto" sosha, "the place says what it can:" c[1]["most"] "at once, heap" c[1]["heap"]", free" c[1]["freemb"] "MiB, guest" c[1]["guest"]
/* stop from outside */
h=.UmiRemoteHost~new("b6", ukeu, "UKEU"); ignore=h~start; sj=h~load(job)
m=.Message~new(h, "run", "I", sj, "endless", "J3", 1, 1, "", 25000); m~start
t=time("E"); do 200 until c[1]["running"]=1; call SysSleep .05; c=ukeu~can; end; call SysSleep .5
h~stop; r=m~result; call check r~status=="STOPPED" & time("E")-t<12, "the MI stops its run:" r~status format(time("E")-t,,1)"s"
call check gone(st), "and the place is free again"
late=0; slow=0; do i=1 to 12       /* at any moment: also before its µMI is there */
  x=.UmiRemoteHost~new("s"i, ukeu, "UKEU"); ignore=x~start; m=.Message~new(x, "run", "I", x~load(job), "endless", "J3", 1, 1, "", 25000); m~start
  call SysSleep random(0, 300)/1000; t=time("E"); x~stop; r=m~result; if r~status\=="STOPPED" then late+=1; if time("E")-t>3 then slow+=1
end
call check late=0 & slow=0 & gone(st), "stopped at twelve odd moments: each one ended at once" late slow
/* four at once on two */
hs=.array~new; ms=.array~new; t=time("E")
do i=1 to 4; x=.UmiRemoteHost~new("c"i, ukeu, "UKEU"); ignore=x~start; s=x~load(job); hs~append(x); m=.Message~new(x, "run", "I", s, "work", "J4", i, 1, "n"i, 30000); m~start; ms~append(m); end
ok=0; do i=1 to 4; r=ms[i]~result; if r~output==("n"i)~reverse "J4" i then ok+=1; end
call check ok=4, "four runs at once on a place of two: each has its own answer," format(time("E")-t,,1)"s"
st~close; r=.UmiWire~unpack(st~ask(run1("z1", "UKEU"), "BENCH")); call check r["status"]=="BUSY", "a closed place takes no run:" r["msg"]
/* 4. room and turns, with a stand-in */
mk=.SlowMaker~new; cf="STARTER name=T2 zones=A most=3"nl"CALLER name=MANY zones=A most=3 queue=20"nl"CALLER name=ONE zones=A most=1"nl"CALLER name=FEW zones=A most=1 queue=1"
st=.UmiStarter~new(.UmiStarterConfig~new(cf), work"/r", .nil, mk)
ms=.array~new; do i=1 to 12; ms~append(st~start("ask", run1("m"i, "A"), "MANY")); end
call SysSleep .15; one=st~start("ask", run1("o1", "A"), "ONE"); r=.UmiWire~unpack(one~result)
call check r["status"]=="OK" & r["waited"]<450, "one run of a second caller is not behind the twelve of the first: it waited" r["waited"] "ms"
do m over ms; r=.UmiWire~unpack(m~result); if r["status"]\=="OK" then call check .false, r["msg"]; end
call check mk~top=3 & st~served=13 & mk~made=3, "never more than three at once; three parents made, used again:" mk~top st~served mk~made
f=.array~new; do i=1 to 3; f~append(st~start("ask", run1("f"i, "A"), "FEW")); call SysSleep .03; end
r=.UmiWire~unpack(f[3]~result); call check r["status"]=="BUSY" & r["msg"]~pos("wait already")>0, "a caller's own queue is full:" r["msg"]; ignore=f[1]~result; ignore=f[2]~result
a=st~start("ask", run1("w1", "A"), "ONE"); call SysSleep .05; r=.UmiWire~unpack(st~ask(run1("w2", "A", 0), "ONE")); call check r["status"]=="BUSY", "a run that will not wait:" r["msg"]
r=.UmiWire~unpack(st~ask(run1("w1", "A"), "ONE")); call check r["status"]=="BAD_REQUEST", "the same id twice at once:" r["msg"]; ignore=a~result
a=st~start("ask", run1("x1", "A"), "ONE"); call SysSleep .05; b=st~start("ask", run1("x2", "A"), "ONE"); call SysSleep .05
d=.directory~new; d["id"]="x2"; r=.UmiWire~unpack(st~ask(.UmiWire~pack("UMISTO01", d), "MANY")); call check r["status"]=="NOT_HERE", "a caller cannot stop another's run"
r=.UmiWire~unpack(st~ask(.UmiWire~pack("UMISTO01", d), "ONE")); r2=.UmiWire~unpack(b~result); call check r["status"]=="OK" & r2["status"]=="STOPPED", "a run stopped while it waits never starts:" r2["msg"]; ignore=a~result
mk~broken=.true; a=st~ask(run1("k1", "A"), "ONE"); r=.UmiWire~unpack(a); mk~broken=.false
call check r["status"]=="BUSY" & r["msg"]~pos("could not")>0, "when the parent itself fails, the run may go elsewhere:" r["msg"]
r=.UmiWire~unpack(st~ask(run1("k2", "A"), "ONE")); call check r["status"]=="OK", "and the place goes on"
/* 5. places: another one takes over */
do kind over .array~of("SILENT", "NOISE", "OTHERS", "CHANGED", "BUSY")
  pl=.UmiPlaces~new~~add("odd", "A", .OddCarrier~new(kind))~~add("good", "A", .UmiCarrierHere~new(st, "MANY")); x=.UmiRemoteHost~new("d", pl, "A"); ignore=x~start
  r=x~run(x~load("::routine a"), "a", "J", 1, 1, kind, 1000); call check r~ok & r~output==kind, "first place" kind": the second one answers" r~status r~msg
end
pl=.UmiPlaces~new~~add("odd", "A", .OddCarrier~new("MIDWAY"))~~add("good", "A", .UmiCarrierHere~new(st, "MANY")); x=.UmiRemoteHost~new("d", pl, "A"); ignore=x~start; dk=.Desk~new
r=x~run(x~load("::routine a"), "a", "J", 1, 1, "", 1000, "", dk); call check r~status=="LOST" & dk~put=1, "a place lost after it had an answer from the MI: the run is not begun again elsewhere:" r~status r~msg
pl=.UmiPlaces~new~~add("odd", "A", .OddCarrier~new("SILENT")); x=.UmiRemoteHost~new("d", pl, "A"); ignore=x~start; r=x~run(x~load("::routine a"), "a", "J", 1, 1, "", 1000)
call check r~status=="LOST", "no other place:" r~status r~msg
say "RESULT" .pass "PASS" .fail "FAIL"
exit .fail>0

check: procedure
  use arg ok, text
  if ok then do; .local~pass=.pass+1; say "PASS" text; end; else do; .local~fail=.fail+1; say "FAIL" text; end
  return
refused: procedure
  use arg h, job, p, ms, want, text
  h~provide(p); if p==.nil then h~provide(.UmiProvision~new)
  r=h~run(h~load(job), "work", "J", 1, 1, "a", ms)
  call check r~status==want, text":" r~status r~msg
  return
::routine gone
  use arg st
  do 100; d=.directory~new; d["id"]="g"; r=.UmiWire~unpack(st~ask(.UmiWire~pack("UMIASK01", d), "BENCH")); if r["running"]=0 then return .true; call SysSleep .05; end
  return .false
::routine slot
  use arg k, n, c, b
  d=.directory~new; d["kind"]=k; d["name"]=n; d["cap"]=c; d["bytes"]=b; return d
::routine run1
  use arg id, zone, wait=30, text="::routine a", sha=(umiSha(text))
  d=.directory~new; d["id"]=id; d["zone"]=zone; d["heap"]=16; d["libraries"]=""; d["source"]=text; d["sha"]=sha; d["entry"]="a"; d["job"]="J"; d["step"]=1; d["attempt"]=1; d["args"]=id; d["deadline"]=1000; d["wait"]=wait; d["slots"]=""; d["ops"]=""
  return .UmiWire~pack("UMIRUN01", d)
::routine bytesOf
  use arg f
  s=.stream~new(f); s~open("read"); b=s~charin(1, s~chars); s~close; return b
::class Notes
::method note unguarded
  use arg t; say "     note:" t
::class SlowMaker
::attribute top unguarded
::attribute now unguarded
::attribute made unguarded
::attribute broken unguarded
::method init; self~top=0; self~now=0; self~made=0; self~broken=.false
::method guest unguarded; return "stand-in"
::method cores unguarded; return 2
::method make; use arg n, d; self~made+=1; return .SlowHost~new(self)
::method up; self~now+=1; self~top=max(self~top, self~now)
::method down; self~now-=1
::class SlowHost
::method init; expose m; use arg m
::method provide; return self
::method load; return "s"
::method stop unguarded
::method logs; d=.directory~new; do n over .array~of("JobOutput", "JobErrors"); r=.directory~new; r["text"]=""; d[n]=r; end; return d
::method run
  expose m
  use arg sha, entry, job, step, attempt, args, ms, keys, svc
  if m~broken then raise syntax 93.900 array("no folder")
  m~up; call SysSleep .3; m~down
  return .UmiResult~new("OK", "", "", args, 1, 1)
::class Desk
::attribute put
::method init; self~put=0
::method umiOps; return "ADD BIG FAIL PUT"
::method umiService
  use arg op, data
  select case op
    when "ADD" then return data+1
    when "FAIL" then return 1/0
    when "PUT" then do; self~put+=1; return ""; end
    otherwise return data
  end
::class CountCarrier
::attribute bytes unguarded
::attribute asked unguarded
::method init; expose c; use arg c; self~bytes=0; self~asked=0
::method ask unguarded
  expose c
  use arg r, s, desk
  self~bytes+=r~length; self~asked+=1; return c~ask(r, s, desk)
::class OddCarrier
::method init; expose kind; use arg kind
::method ask unguarded
  expose kind
  use arg record, seconds, desk
  if kind=="MIDWAY" then do; r=.UmiWire~unpack(record); d=.directory~new; d["id"]=r["id"]; d["op"]="PUT"; d["data"]="1"; ignore=desk~call(.UmiWire~pack("UMIMSG01", d)); return .nil; end
  if kind=="SILENT" then return .nil
  if kind=="NOISE" then return "UMIANS01 noise"
  r=.UmiWire~unpack(record); d=.directory~new; do n over .UmiWire~fields("UMIANS01")~makeArray(" "); d[n]=""; end
  d["id"]=r["id"]; d["status"]="OK"; d["ran"]=1; d["waited"]=0; d["output"]="wrong"; d["sha256"]=umiSha("wrong")
  if kind=="OTHERS" then d["id"]="someone"
  if kind=="CHANGED" then d["sha256"]=umiSha("right")
  if kind=="BUSY" then d["status"]="BUSY"
  return .UmiWire~pack("UMIANS01", d)
::requires "UmiStarter.cls"
::requires "UmiRemote.cls"
