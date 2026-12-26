/* test_task.rex -- the plugin task against the sealed expectations TK01-TK20 (tests/expected.txt, REQ-00015541).
 * Three real parts: Cornerman, Cornerman Bench in its own process, and ChatGPT's C interpreter.  A stand-in takes the LLM's place;
 * the person's page is loaded over HTTPS.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 26 Dec 2026.  The helpers for a test
 * core follow oorexx_cornerman_bench's tests/test_cornerman.rex.
 *   rexx tests/with_crypto.rex THIS WORKDIR HOLDPKG BRIDGE CORNERMAN TASK FOLDER ENGINE [PLACES...]        see run_tests.sh */
parse arg work holdDir bridge cm here folder engineDir placeWords
if work~right(1)\=="/" then work=work"/"
nl="0a"x; site="https://cornerman.rasenfalcon.com"; .local~fails=0; webN=0; li=.nil; hpid=""; lastStatus=""
if placeWords=="" then placeWords="BenchOwnPlaces.cls BenchOwnPlaces 2"
signal on syntax name died
address system 'openssl req -x509 -newkey rsa:2048 -nodes -keyout "'work'tls.key" -out "'work'tls.crt" -days 2 -subj /CN=cornerman.rasenfalcon.com -addext "subjectAltName=DNS:cornerman.rasenfalcon.com" >/dev/null 2>&1; chmod 600 "'work'tls.key"'
clock=.ShClock~new; mailer=.ShRecordedMailer~new
key=.ShKeyVault~randomHex(32); base=30000+SysQueryProcess("PID")//9000*2; cp=base; hp=base+1
sha=.SHA256~new(text(folder"/bench/cornerman.plugin.json"))~digest~lower
c=node("core"); s=.ShCornerman~new(c,mailer,.ShRecordedTransport~new,clock)
if s~plugins~stateOf("task")\=="AVAILABLE" then say "  plugin:" s~plugins~stateOf("task") s~plugins~reasonOf("task")
tom=signIn("tom@example.test"); at=bearer(tom); tomA=s~signin~resolve(tom); ann=signIn("ann@example.test"); atA=bearer(ann)
rita=signIn("rita@example.test"); r=s~signin~resolve(rita); atR=bearer(rita); x=s~authority~revokeUser(r~ACCOUNT); x=s~authority~bindUser(r~ACCOUNT,r~TENANT,.CmRoles~READONLY)
lc=c~copy; lc~LISTENPORT=0; lc~TLSCERT=work"tls.crt"; lc~TLSKEY=work"tls.key"; lc~LISTENWORKERS=16; lc~LISTENHOSTS="cornerman.rasenfalcon.com"
li=.CmListener~new(lc); if \li~start(s) then do; say "FAIL listener" li~problem; exit 1; end
hpid=startHost("h1","")

/* ---- the job: sort numbers and add them up; then a second step ---- */
plan='{"title":"Sort and add","scope":"A small tool that sorts numbers and says their sum.","steps":[{"id":"S1","text":"Read a count, then that many whole numbers. Print them in rising order, one on a line, then the word sum and the sum.","engine":"c","attempts":3,"tests":[{"input":"4\n9\n-2\n7\n1\n","expect":"-2\n1\n7\n9\nsum 15\n"},{"input":"1\n5\n","expect":"5\nsum 5"},{"input":"0\n","expect":"sum 0"}]},{"id":"S2","text":"Print done and end with 3.","engine":"c","after":["S1"],"tests":[{"expect":"done","exit":3}]}],"not_taken":[{"id":"P2","text":"Call the sort command","state":"set aside","why":"the tool must stand alone"}]}'
scans='#include <stdlib.h>'nl'int main(void){'nl'  int n;'nl'  n = system("date");'nl'  return 0;'nl'}'nl      /* a command of the host: no version of the interpreter runs one */
good='#include <stdio.h>'nl'int next(void){'nl'  int c = getchar(), s = 1, v = 0;'nl'  while (c == 10 || c == 32) c = getchar();'nl'  if (c == 45) { s = -1; c = getchar(); }'nl'  while (c >= 48 && c <= 57) { v = v * 10 + (c - 48); c = getchar(); }'nl'  return s * v;'nl'}'nl'int main(void){'nl'  int n, a[100], sum = 0;'nl'  n = next();'nl'  for (int i = 0; i < n; i++) a[i] = next();'nl'  for (int i = 0; i < n; i++)'nl'    for (int j = 0; j < n - 1 - i; j++)'nl'      if (a[j] > a[j+1]) { int t = a[j]; a[j] = a[j+1]; a[j+1] = t; }'nl'  for (int i = 0; i < n; i++) { printf("%d\n", a[i]); sum += a[i]; }'nl'  printf("sum %d\n", sum);'nl'  return 0;'nl'}'nl
wrong=good~changeStr("j < n - 1 - i","j < n - 2 - i")                       /* the last of the numbers is never compared */
undefined=good~changeStr("int n, a[100], sum = 0;","int n, a[100], sum = 0, x;")~changeStr("return 0;","if (x == 5) sum = 0;"nl"  return 0;")     /* prints the right thing, and reads x, which never got a value */
endless=good~changeStr("return 0;","for (;;) { sum = 0; }")
two='#include <stdio.h>'nl'int main(void){ printf("done\n"); return 3; }'nl

/* ==== TK01 ==== */
res=""
do t over .array~of('{ x|the plan is not sound JSON','[]|the plan must be an object','{"title":"a","scope":"b"}|steps is missing','{"title":"a","scope":"b","steps":[]}|steps must have 1 to 10','{"title":"a\nb","scope":"b","steps":[1]}|title must be one line',-
  '{"title":7,"scope":"b","steps":[1]}|title must be text in quotes','{"title":"a","scope":"b","steps":[1]}|steps[1] must be an object','{"title":"a","scope":"b","steps":[{"id":"S1","text":"t","engine":"c","tests":[{"expect":"x"}],"verdict":"PASS"}]}|steps[1].verdict is not a field',-
  '{"title":"a","scope":"b","steps":[{"id":"S 1","text":"t","engine":"c","tests":[{"expect":"x"}]}]}|steps[1].id has letters','{"title":"a","scope":"b","steps":[{"id":"S1","text":"t","engine":"c","tests":[{"input":"x"}]}]}|steps[1].tests[1].expect is missing',-
  '{"title":"a","scope":"b","steps":[{"id":"S1","text":"t","engine":"c","tests":[{"expect":"x"}]},{"id":"S1","text":"t","engine":"c","tests":[{"expect":"x"}]}]}|steps[2].id is used twice','{"title":"a","scope":"b","steps":[{"id":"S1","text":"t","engine":"c","after":["S2"],"tests":[{"expect":"x"}]}]}|steps[1].after[1] must name a step',-
  '{"title":"a","scope":"b","steps":[{"id":"S1","text":"t","engine":"c","attempts":0,"tests":[{"expect":"x"}]}]}|steps[1].attempts must be from 1','{"title":"a","scope":"b","steps":[{"id":"S1","text":"t","engine":"c","tests":[{"expect":"x","exit":1.5}]}]}|steps[1].tests[1].exit must be a whole number',-
  '{"title":"a","scope":"b","steps":[{"id":"S1","text":"t","engine":"c","tests":[{"expect":"x"}]},{"id":"S2","text":"t","engine":"c","tests":[{"expect":5}]}]}|steps[2].tests[1].expect must be text')
  p=t~lastPos("|"); r=mcp("task.propose",at,"plan",t~left(p-1)); if r["code"]\=="INVALID_ARGUMENT" | r["detail"]~pos(t~substr(p+1))\=1 then res=res "["t~substr(p+1)":" r["code"] r["detail"]"]"
end
l=mcp("task.list",at); if l["tasks"]~items\=0 | files(c,tomA~TENANT,"record","")~items\=0 | files(c,tomA~TENANT,"tasks","")~items\=0 then res=res "[something was kept]"
call report "TK01",res=="",res
/* ==== TK02, TK04 ==== */
r=mcp("task.propose",at,"plan",plan~changeStr('"engine":"c","after"','"engine":"cobol","after"')); r1=mcp("task.propose",at,"plan",plan)
j=.TskProbe~stateOf(s,tomA,"K1"); d=j["DRAFT"]["STEPS"][1]
call report "TK02",r["code"]=="INVALID_ARGUMENT" & r["detail"]~pos("cobol")>0 & r1["task"]=="K1" & d["ENGINE_TITLE"]\=="" & d["ENGINE_VERSION"]\=="" & d~hasIndex("CAUTION"),say3(r) say3(r1) d["ENGINE_TITLE"] d["ENGINE_VERSION"]
big=copies("x",3501); r=mcp("task.propose",at,"plan",plan~changeStr('"expect":"done"','"expect":"'big'"')); r2=mcp("task.propose",at,"plan",'{"title":"a","scope":"b","steps":['many(5,9)']}'); r3=mcp("task.propose",at,"plan",'{"title":"a","scope":"b","steps":['many(4,10)']}')
p=page(tom); shown=p~pos("K1: a")>0
r4=mcp("task.propose",at,"plan",plan~changeStr("Sort and add",copies("t",101)))
call report "TK04",r["detail"]~pos("3500 characters")>0 & r2["detail"]~pos("the person can be shown 40")>0 & r3["task"]=="K2" & r4["detail"]~pos("title must have")>0 & p~countStr("cannot be approved")=0 & p~countStr("it must print exactly this")=44,say3(r) say3(r2) say3(r3) say3(r4) p~countStr("cannot be approved") p~countStr("it must print exactly this")

/* ==== TK03 ==== the hash covers every text */
h0=j["DRAFT_HASH"]; res=""; seen=.set~new; seen~put(h0)
do t over .array~of("Sort and add|Sort and Add","says their sum|says their Sum","one on a line|one per line","-2\n1\n7|-2\n1\n8","5\nsum 5|5\nsum 6","stand alone|stand by itself",'"exit":3|"exit":4','"attempts":3|"attempts":4')
  parse var t a "|" b; x=mcp("task.propose",at,"plan",plan~changeStr(a,b),"task","K1"); h=.TskProbe~stateOf(s,tomA,"K1")["DRAFT_HASH"]; if seen~hasIndex(h) then res=res "[same for" b"]"; seen~put(h)
end
x=mcp("task.propose",at,"plan",plan,"task","K1"); j=.TskProbe~stateOf(s,tomA,"K1"); tpl=j["DRAFT"]["STEPS"][1]["TEST_TEMPLATE"]
call report "TK03",res=="" & j["DRAFT_HASH"]==h0 & tpl~pos("test 3: exit 0")>0 & tpl~pos(.SHA256~new("sum 0")~digest~lower)>0,res tpl

/* ==== TK05 ==== */
res=""
p=page(tom)
do w over .array~of("Seal the plan of K1: Sort and add","that many whole numbers","9"nl"-2"nl"7","sum 15","test 3","end with 3","Way not taken: Call the sort command","the tool must stand alone","at most 3 attempts","Nothing is sent anywhere"); if p~pos(w)=0 then res=res "["w"]"; end
l=.lastBody; n=web("tools/list","{}",at); if n~pos("seal")>0 & n~pos('"name":"task.seal')>0 then res=res "[a tool seals]"
do tn over .array~of("task.seal","task.approval_answer","task.takeAnswer"); r=mcp(tn,at,"id","K1","answer","yes"); if r["code"]\=="NOT_FOUND" then res=res "["tn r["code"]"]"; end
r=mcp("task.claim",at,"task","K1","step","S1"); if r["detail"]~pos("no plan of K1 is sealed")=0 then res=res "[claim" say3(r)"]"
/* the person looks, the agent changes the plan, the person says yes to what is no longer there */
f=form(p,"yes"); x=mcp("task.propose",at,"plan",plan~changeStr("sum 15","sum 16"),"task","K1"); q=page(tom,f)
if q~pos("no longer waited")=0 | .TskProbe~stateOf(s,tomA,"K1")["PLAN"]\==.nil then res=res "[a changed plan" q~right(300)"]"
/* no, and the same again */
p=page(tom); q=page(tom,form(p,"no")); if q~pos("You said no")=0 then res=res "[no]"
r=mcp("task.propose",at,"plan",plan~changeStr("sum 15","sum 16"),"task","K1"); if r["detail"]~pos("said no to exactly this")=0 then res=res "[again" say3(r)"]"
r=mcp("task.show",at,"task","K1"); if r["state"]\=="the person said no" then res=res "[state" r["state"]"]"
if page(tom)~pos("plan of K1")>0 then res=res "[still shown]"
x=mcp("task.propose",at,"plan",plan,"task","K1"); p=page(tom); q=page(tom,form(p,"yes")); j=.TskProbe~stateOf(s,tomA,"K1")
if q~pos("It is done")=0 | j["PLAN_HASH"]\==h0 then res=res "[yes" q~right(300)"]"
last=j["HISTORY"][j["HISTORY"]~items]; if last["ACTOR"]~left(7)\=="person:" | last["REQUEST"]["OP"]\=="PLAN.SEAL" then res=res "[who" last["ACTOR"]"]"
call report "TK05",res=="",res

/* ==== TK18, TK07-TK10: the work ==== */
res=""; r=mcp("task.claim",at,"task","K1","step","S2"); if r["detail"]~pos("S1 must pass before S2")=0 then res=res "[order" say3(r)"]"
w0=used(tom)
k=mcp("task.claim",at,"task","K1","step","S1")
if k["tests"]~items\=3 | k["tests"][1]["input"]~string\=="4"nl"9"nl"-2"nl"7"nl"1"nl | k["attempt"]==.nil | k["until"]~pos("UTC")=0 then res=res "[claim" .lastBody~left(500)"]"
r=mcp("task.claim",at,"task","K1","step","S1"); if r["detail"]~pos("is under way")=0 then res=res "[twice" say3(r)"]"
v=mcp("task.show",at,"task","K1"); if step(v,"S1")["fence"]~string\==k["fence"]~string | step(v,"S2")["state"]\=="waits for S1" then res=res "[show]"
r=mcp("task.submit",at,"task","K1","step","S1","attempt",k["attempt"],"fence","F0","program",good); if r["code"]\=="CONFLICT" then res=res "[fence" say3(r)"]"
call report "TK07",res=="" & used(tom)=w0,res
/* TK21: what the interpreter does not have yet */
e0=mcp("task.show",at,"task","K1")["events"]; r0=mcp("task.submit",at,"task","K1","step","S1","attempt",k["attempt"],"fence",k["fence"],"program",scans); r00=mcp("task.submit",at,"task","K1","step","S1","attempt",k["attempt"],"fence",k["fence"],"program","int main(void){ return }")
v=mcp("task.show",at,"task","K1"); say "  a program that the emulator cannot run:" r0["state"]"." r0["why"]; say "  a program that is not C:" r00["state"]"." r00["why"]
call report "TK21",r0["state"]=="not judged" & r0["why"]~pos("line 4")>0 & r0["next"]~pos("nothing against the program")>0 & r00["state"]=="not judged" & v["events"]=e0 & step(v,"S1")["attemptsUsed"]=1 & step(v,"S1")["state"]=="under way",say3(r0) r0["why"] "|" say3(r00) r00["why"] v["events"] e0
r1=mcp("task.submit",at,"task","K1","step","S1","attempt",k["attempt"],"fence",k["fence"],"program",wrong); w1=used(tom)
why1=whyOf(r1,1); say "  first program:" r1["state"]"." why1
r1b=mcp("task.submit",at,"task","K1","step","S1","attempt",k["attempt"],"fence",k["fence"],"program",wrong); r1c=mcp("task.submit",at,"task","K1","step","S1","attempt",k["attempt"],"fence",k["fence"],"program",good); w1b=used(tom)
r2=turn(at,"K1","S1",undefined); why2=whyOf(r2,1); say "  second program:" r2["state"]"." why2
r3=turn(at,"K1","S1",good); w3=used(tom); say "  third program:" r3["state"]"." r3["next"]
j=.TskProbe~stateOf(s,tomA,"K1"); vs=""; do e over j["HISTORY"]; if e["REQUEST"]["OP"]=="STEP.VERIFY" then vs=vs e["ACTOR"]; end
call report "TK08",r1["state"]=="FAILED" & r3["state"]=="PASSED" & r3["tests"]~items=3 & vs~strip=="cornerman:judge cornerman:judge cornerman:judge" & noVerdictField(at),say3(r1) say3(r3) vs
sess=mcp("bench.sessions",at)["sessions"]~items
call report "TK09",why1~pos('line 3 differs: expected "7" and came')=0 & why1~pos("differs: expected")>0 & whyOf(r1,2)=="" & r2["state"]=="FAILED" & why2~pos("the language does not allow")>0 & why2~pos("on line")>0 & sess=0,why1 "|" why2 "|" sess
call report "TK17",w1>w0 & w1b=w1 & w3>w1,w0 w1 w1b w3
call report "TK15",r1b["repeated"]==1 & r1b["evidence"]~string==r1["evidence"]~string & r1c["code"]=="CONFLICT",r1b["repeated"] say3(r1c)
r=turn(at,"K1","S2",two); v=mcp("task.show",at,"task","K1"); say "  the step after it:" r["state"]"." v["state"]
call report "TK18",r["state"]=="PASSED" & v["state"]=="done" & r["next"]~pos("these tests and no more")>0,say3(r) v["state"]

/* TK09, TK10: other ways to be wrong */
small='{"title":"Ends","scope":"How a program may end","steps":[{"id":"E1","text":"say hi","engine":"c","attempts":9,"tests":[{"expect":"hi\n\n","exit":-1}]}]}'
t=sealed(at,tom,small); H='#include <stdio.h>'nl; res=""
do x over .array~of('int main(void){ for(;;); return 0; }|had not ended after','int main(void){ printf("hi\n"); return 0; }|ended with 0 where -1','int main(void){ printf("hi "); return -1; }|Only blanks','int main(void){ return -1; }|line 1 is missing: "hi"','int main(void){ printf("hi\nho\n"); return -1; }|line 2 should not be there: "ho"','int main(void){ putchar(255); return -1; }|not text')
  p=x~lastPos("|"); r=turn(at,t,"E1",H||x~left(p-1)); w=whyOf(r,1); if r["state"]\=="FAILED" | (w~pos(x~substr(p+1))=0 & x~substr(p+1)\=="FAIL") then res=res "[end" x~substr(p+1)":" say3(r) w"]"
end
/* right for the first test and wrong for the last */
t3=sealed(at,tom,'{"title":"Two","scope":"x","steps":[{"id":"A1","text":"say the letter","engine":"c","tests":[{"input":"a","expect":"a"},{"input":"b","expect":"b"}]}]}'); r=turn(at,t3,"A1",H'int main(void){ putchar(97); return 0; }')
if r["state"]\=="FAILED" | whyOf(r,1)\=="" | whyOf(r,2)~pos('expected "b"')=0 then res=res "[only the last" say3(r) whyOf(r,1) whyOf(r,2)"]"
r=turn(at,t,"E1",H'int main(void){ printf("hi"); return -1; }'); call report "TK10",res=="" & r["state"]=="PASSED",res say3(r) whyOf(r,1)

/* ==== TK06, TK11, TK13 ==== */
one='{"title":"One go","scope":"x","steps":[{"id":"A1","text":"say 1","engine":"c","attempts":1,"tests":[{"expect":"1"}]}]}'
t=sealed(at,tom,one); k=mcp("task.claim",at,"task",t,"step","A1"); x=mcp("task.propose",at,"plan",one~changeStr('"attempts":1','"attempts":2'),"task",t); q=page(tom,form(page(tom),"yes",t)); j=.TskProbe~stateOf(s,tomA,t)
ok=q~pos("did not work")>0 & q~pos("still under way")>0 & j["PLAN"]["REVISION"]=="r1"
call report "TK06",ok,q~right(400)
r=mcp("task.submit",at,"task",t,"step","A1","attempt",k["attempt"],"fence",k["fence"],"program",two); r2=mcp("task.claim",at,"task",t,"step","A1"); v=mcp("task.show",at,"task",t); b=r["branchesBlocker"]; if b==.nil then b=.directory~new
say "  no attempts left:" r["next"]
call report "TK11",r["state"]=="FAILED" & r["next"]~pos("needs the person's yes")>0 & b["basis"]=="TESTED" & b["source"]~pos(r["evidence"])>0 & r2["detail"]~pos("used its last attempt")>0 & step(v,"A1")["state"]=="closed",say3(r) r["next"] say3(r2) v["state"]
r=mcp("task.propose",at,"plan",one~changeStr("say 1","say one"),"task",t); h1=.TskProbe~stateOf(s,tomA,t)["PLAN_HASH"]; r2=mcp("task.propose",at,"plan",one~changeStr('"attempts":1','"attempts":2'),"task",t)
q=page(tom,form(page(tom),"yes",t)); j=.TskProbe~stateOf(s,tomA,t); r3=turn(at,t,"A1",'int main(void){ return 0; }'); r4=mcp("task.claim",at,"task",t,"step","A1")
call report "TK13",r["code"]=="INVALID_ARGUMENT" & r["detail"]~pos("could never be finished: A1 has used 1 of 1")>0 & j["PLAN"]["REVISION"]=="r2" & j["PLAN"]["PARENT_HASH"]==h1 & r3["state"]=="FAILED" & r4["detail"]~pos("last attempt")>0,say3(r) j["PLAN"]["REVISION"] say3(r3) say3(r4)

/* ==== TK16 ==== */
res=""; r=mcp("task.show",atA,"task","K1"); if r["code"]\=="NOT_FOUND" then res=res "[ann" say3(r)"]"
if mcp("task.list",atA)["tasks"]~items\=0 then res=res "[ann's list]"
if page(ann)~pos("Sort and add")>0 then res=res "[ann's page]"
do n over .array~of("propose","claim","submit","check"); r=mcp("task."n,atR,"task","K1","step","S1","plan",plan,"attempt","A","fence","F","program","x"); if r["code"]\=="REFUSED_SCOPE" & r["code"]\=="INVALID_ARGUMENT" then res=res "[rita" n say3(r)"]"; end
r=mcp("task.propose",atR,"plan",plan); if r["code"]\=="REFUSED_SCOPE" then res=res "[rita proposes" say3(r)"]"
r=mcp("task.list",atR); if r["tasks"]==.nil then res=res "[rita's list]"
do n over .array~of("K0","K01","K99","k1","../x"); r=mcp("task.show",at,"task",n); if r["code"]\=="NOT_FOUND" then res=res "["n say3(r)"]"; end
call report "TK16",res=="",res

/* ==== TK12 ==== the bench goes away and comes back */
t=sealed(at,tom,small); k=mcp("task.claim",at,"task",t,"step","E1"); x=stopHost("h1"); w0=used(tom); good1=H'int main(void){ printf("hi"); return -1; }'
r1=mcp("task.submit",at,"task",t,"step","E1","attempt",k["attempt"],"fence",k["fence"],"program",good1); v=mcp("task.show",at,"task",t); r2=mcp("task.check",at,"task",t,"step","E1"); if used(tom)\=w0 then r1["state"]="charged"
r5=mcp("task.propose",at,"plan",one)
hpid=startHost("h1",""); /* and a bench that is full is no verdict either: the person has all the sessions open that the operator allows */
t4=sealed(at,tom,small); k=mcp("task.claim",at,"task",t4,"step","E1"); do i=1 to 6; x=mcp("bench.open",at,"engine","c","source","int main(void){return 0;}"); end; r6=mcp("task.submit",at,"task",t4,"step","E1","attempt",k["attempt"],"fence",k["fence"],"program",good1)
do x over mcp("bench.sessions",at)["sessions"]; y=mcp("bench.close",at,"session",x["session"]); end; r7=mcp("task.check",at,"task",t4,"step","E1"); w1=used(tom)
/* nine tests where the operator allows six sessions: what is done stays done, and the rest follows */
t5=sealed(at,tom,'{"title":"Nine","scope":"x","steps":['many(1,9)~changeStr('"expect":"x','"expect":"')']}'); r8=turn(at,t5,"S1",'int main(void){ int c = getchar(); putchar(c); return 0; }'); w4=used(tom); n8=mcp("bench.sessions",at)["sessions"]~items; r9=mcp("task.check",at,"task",t5,"step","S1"); w5=used(tom)
say "  nine tests, six sessions:" r8["state"]"." r8["why"]"  Then" r9["state"]; nine=(r8["state"]=="no verdict yet" & r8["why"]~pos("6 of 9 tests are done")>0 & n8=0 & r9["state"]=="PASSED" & r9["tests"]~items=9 & (w5-w4-1)*2=w4-w1); w1=w5
r3=mcp("task.check",at,"task",t,"step","E1"); w2=used(tom); r4=mcp("task.check",at,"task",t,"step","E1"); w3=used(tom); v2=mcp("task.show",at,"task",t)
call report "TK12",nine & r6["state"]=="no verdict yet" & r6["why"]~pos("6 sessions")>0 & r7["state"]=="PASSED" & r1["state"]=="no verdict yet" & step(v,"E1")["state"]~pos("no verdict yet")>0 & r2["state"]=="no verdict yet" & r5["code"]=="PLUGIN_UNAVAILABLE" & r3["state"]=="PASSED" & w2>w1 & r4["state"]=="PASSED" & r4["repeated"]==1 & w3=w2 & step(v2,"E1")["attemptsUsed"]=1,"[nine" nine n8 w1 w4 w5"]" say3(r6) r6["why"] say3(r7) say3(r1) say3(r2) say3(r5) say3(r3) say3(r4) w0 w1 w2 w3

/* ==== TK22 ==== */
t2=sealed(at,tom,small); k=mcp("task.claim",at,"task",t2,"step","E1"); x=stopHost("h1"); r1=mcp("task.submit",at,"task",t2,"step","E1","attempt",k["attempt"],"fence",k["fence"],"program",scans); hpid=startHost("h1",""); r2=mcp("task.check",at,"task",t2,"step","E1")
call report "TK22",r1["state"]=="no verdict yet" & r2["state"]=="FAILED" & r2["tests"][1]["why"]~pos("nothing against the program")>0 & text(here"/README.md")~pos("costs the attempt")>0,say3(r1) say3(r2) whyOf(r2,1)

/* ==== TK14 ==== the record */
res=""; before=.lastBody; a=mcp("task.show",at,"task","K1"); before=.lastBody~changeStr(.json~fromJson(.lastBody)["result"]["_meta"]["cornerman/requestId"],"R")
x=li~stop; s2=.ShCornerman~new(c,mailer,.ShRecordedTransport~new,clock); s=s2; li=.CmListener~new(lc); x=li~start(s)
a=mcp("task.show",at,"task","K1"); after=.lastBody~changeStr(.json~fromJson(.lastBody)["result"]["_meta"]["cornerman/requestId"],"R"); if before\==after | after~pos("Sort and add")=0 then res=res "[restart]"
e1=files(c,tomA~TENANT,"record","|K1|000004"); e2=files(c,tomA~TENANT,"record","|K1|000005"); lastF=files(c,tomA~TENANT,"record","|K1|count"); n=.TskProbe~stateOf(s,tomA,"K1")["SEQUENCE"]; tail=files(c,tomA~TENANT,"record","|K1|"n~right(6,"0")); other=files(c,tomA~TENANT,"record","|"t"|000004")
if e1~items\=1 | tail~items\=1 | lastF~items\=1 | other~items\=1 then res=res "[files" e1~items tail~items lastF~items other~items"]"
cnt=files(c,tomA~TENANT,"record","")~items
o=swap(e1[1],'"OP":"','"OP":"x'); res=res unsoundNow("changed"); call put e1[1],o
o=text(tail[1]); call SysFileDelete tail[1]; res=res unsoundNow("the last one gone"); call put tail[1],o
o=text(e2[1]); call SysFileDelete e2[1]; res=res unsoundNow("one in the middle gone"); call put e2[1],o
o=text(e1[1]); z=text(other[1]); parse var o hd (nl) .; parse var z . (nl) body; call put e1[1],hd||nl||body; res=res unsoundNow("of another task"); call put e1[1],o
o=text(e2[1]); z=text(e1[1]); parse var o hd (nl) .; parse var z . (nl) body; call put e2[1],hd||nl||body; res=res unsoundNow("an earlier one in its place"); call put e2[1],o
o=text(lastF[1]); parse var o hd (nl) mk (nl) num; call put lastF[1],hd||nl||mk||nl||"3"; res=res unsoundNow("the count"); call put lastF[1],o
r=mcp("task.show",at,"task","K1"); if r["state"]\=="done" then res=res "[whole again" say3(r)"]"
if files(c,tomA~TENANT,"record","")~items\=cnt then res=res "[something was written]"
/* a verdict that is changed is no evidence */
ev=step(r,"S1"); rf=files(c,tomA~TENANT,"results",""); o=text(rf[1]); 
do f over rf; if text(f)~pos('"VERDICT":"FAIL"')>0 then leave; end
o=swap(f,'"VERDICT":"FAIL"','"VERDICT":"PASS"'); if .TskProbe~evidenceHolds(s,tomA,f) then res=res "[a changed verdict holds]"; call put f,o; if \.TskProbe~evidenceHolds(s,tomA,f) then res=res "[the whole verdict does not hold]"
call report "TK14",res~strip=="",res

/* ==== TK19, TK20 ==== */
res=""; m=.stream~new(engineDir"/MANIFEST.sha256")~arrayIn
do line over m; parse var line h f; f=f~strip~strip("L","*")~changeStr("./",""); if f=="" then iterate; if .SHA256~new(text(engineDir"/"f))~digest~lower\==h then res=res "["f"]"; end
call report "TK19",res=="" & m~items>5 & .TaskSlam~package~name~pos(engineDir)=1,res m~items .TaskSlam~package~name
rm=text(here"/README.md"); call report "TK20",rm~pos("sees the tests")>0 & rm~pos("fit them alone")>0,""
all=text(c~LOGS"/cornerman.log"); bad=all~countStr("an error at")+all~countStr("INTERNAL"); if bad>0 then do; say "FAIL errors in the log:" bad; .local~fails=.fails+1; do line over all~makeArray; if line~pos("an error at")>0 then say "  " line~left(300); end; end
if all~pos("Sort and add")+all~pos("scanf")>0 then do; say "FAIL the log holds a person's text"; .local~fails=.fails+1; end
x=stopHost("h1"); x=li~stop
say "FAILS" .fails
exit (.fails>0)

died:
  o=condition("O"); say "DIED line" sigl o~code o~message
  if li\==.nil then x=li~stop(3)
  if hpid\=="" then if hpid~datatype("W") then address system "kill" hpid
  exit 1

/* ---------- helpers ---------- */
report: procedure
  use arg id, ok, detail = ""
  if ok==.true | ok==1 then say id "PASS"
  else do; say id "FAIL" detail; .local~fails=.fails+1; end
  return
many: procedure
  use arg steps, tests
  out=""
  do i=1 to steps; t=""; do k=1 to tests; if k>1 then t=t","; t=t||'{"input":"'k'","expect":"x'k'"}'; end; if i>1 then out=out","; out=out'{"id":"S'i'","text":"t","engine":"c","tests":['t']}'; end
  return out
whyOf: procedure
  use arg r, n
  if r["tests"]==.nil then return say3(r)
  w=r["tests"][n]["why"]; if w==.nil then return ""
  return w~string
noVerdictField: procedure expose work li webN
  /* no argument of any tool can carry a verdict, an output or evidence */
  use arg at
  l=.json~fromJson(web("tools/list","{}",at))["result"]["tools"]; f=""
  do t over l; if t["name"]~left(5)=="task." then do k over t["inputSchema"]["properties"]~allIndexes; if wordPos(k,f)=0 then f=f k; end; end
  r=mcp("task.submit",at,"task","K1","step","S1","attempt","A","fence","F","program","x","verdict","PASS")
  return f~makeArray(" ")~sort~makeString("L"," ")~strip=="attempt fence plan program step task" & r["code"]=="INVALID_ARGUMENT"
unsoundNow: procedure expose work li webN at tom
  /* every way in refuses the task, and the list and the page live on */
  use arg what
  out=""
  do n over .array~of("show","claim","submit","check","propose")
    select case n
      when "show" then r=mcp("task.show",at,"task","K1")
      when "propose" then r=mcp("task.propose",at,"task","K1","plan",'{"title":"a","scope":"b","steps":[{"id":"S1","text":"t","engine":"c","tests":[{"expect":"x"}]}]}')
      when "submit" then r=mcp("task.submit",at,"task","K1","step","S1","attempt","A","fence","F","program","x")
      otherwise r=mcp("task."n,at,"task","K1","step","S1")
    end
    if r["code"]\=="CONFLICT" | r["detail"]~pos("is not sound")=0 then out=out "["what n say3(r)"]"
  end
  l=mcp("task.list",at); if l["tasks"]==.nil then out=out "["what "list" say3(l)"]"
  else if l["tasks"][1]["state"]\=="not sound" | l["tasks"][2]["state"]=="not sound" then out=out "["what "list" l["tasks"][1]["state"]"]"
  if page(tom)~pos("cannot be asked")>0 then out=out "["what "page]"
  return out
text: procedure
  use arg name
  t=.stream~new(name); if t~open("read shared")\=="READY:" then return ""
  x=t~charin(1,t~chars); t~close
  return x
put: procedure
  use arg name,x
  t=.stream~new(name); t~open("write replace"); t~charout(x); t~close
  return
allPackages: procedure
  use arg p,seen
  if seen~hasIndex(p~name) then return seen
  seen~put(p~name); do q over p~importedPackages; x=allPackages(q,seen); end
  return seen
node: procedure expose work holdDir bridge cm folder cp hp key nl sha
  use arg name
  d=work||name; c=.directory~new
  c~ROOT=d"/state"; c~SECRETS=d"/secrets"; c~LOGS=d"/logs"; c~ROLEFILE=d"/role"; c~SNAPSHOTS=d"/snapshots"; c~POLICIES=d"/policies"
  c~NODE="newyork1"; c~ZONE="US"; c~HOLDPKG=holdDir; c~SERVICEPKG=cm; c~BRIDGE=bridge; c~CRYPTOBRIDGE=bridge; c~PLUGINS=folder
  address system 'mkdir -p "'c~POLICIES'" "'c~LOGS'"'
  call put c~ROLEFILE,"role=MAIN epoch=1 main=newyork1"nl
  .ShCornerman~provisionSecrets(c~SECRETS)
  do k over .array~of("statement","transfer","oauth"); x=.ShKeyVault~writeMasterFile(c~SECRETS"/"k".key"); end
  x=.CmTestZones~write(c~SECRETS,"newyork1","US",.array~new)
  address system 'chmod 600 "'c~SECRETS'/zone.key"'
  zk=linein(c~SECRETS"/zone.key"); call lineout c~SECRETS"/zone.key"
  call put c~SECRETS"/plugins.book",.CmPluginBook~signText(.array~of("CORNERMAN-PLUGIN-BOOK 1","PLUGIN id=bench version=0.1-dev5 manifest="sha "dir=bench default=ON","PLUGIN id=task version=0.1-dev1 manifest=".SHA256~new(text(folder"/task/cornerman.plugin.json"))~digest~lower "dir=task default=ON"),zk)
  call put c~SECRETS"/wlu.book",.CmWluBook~signText(.array~of("CORNERMAN-WLU-BOOK 1","CARD test CARD-O","PLAN MONTHLY 1000000","RATE BENCH.STEPS 0.01","RATE TASK.VERDICTS 1"),zk)
  c~PLUGINLINKS=c~ROOT".links"
  call put c~PLUGINLINKS,"LINK id=bench to=127.0.0.1:"hp "listen=127.0.0.1:"cp "seconds=60"nl"LIMIT id=bench sessions=6 steps=20000"nl
  call put c~SECRETS"/link-bench.key",key||nl
  return c
startHost: procedure expose work cm key sha cp hp nl bridge folder placeWords
  use arg name,more
  address system 'mkdir -p "'work||name'/logs" "'work||name'/state"; rm -f "'work||name'.out"'
  call put work"link.key",key||nl
  x="id=bench"nl"manifest="sha||nl"plugins="folder||nl"dir=bench"nl"root="work||name"/state"nl"key="work"link.key"nl"zone=US"nl"listen=127.0.0.1:"hp||nl"to=127.0.0.1:"cp||nl"atonce=4"nl"logs="work||name"/logs"nl"cryptobridge="bridge||nl"bench.places="placeWords||nl
  if more=="" then x=x"bench.test=1"nl
  call put work||name".conf",x||more
  address system 'cd "'cm'"; BENCH_CONFIG="'work||name'.conf" setsid rexx tools/cornerman_plugin_host.rex --config "'work||name'.conf" > "'work||name'.out" 2>&1 & echo $! > "'work||name'.pid"'
  do 600 until text(work||name".out")~pos("host R")>0 | text(work||name".out")~pos("Error")>0; call SysSleep .05; end
  return text(work||name".pid")~strip(,nl)
stopHost: procedure expose work
  use arg name
  call put work||name"/state/host.stop","x"
  do 200 until text(work||name".out")~pos("host STOPPED")>0; call SysSleep .05; end
  p=text(work||name".pid")~strip(,"0a"x); ended=0
  do 200 until ended; call SysSleep .1; ended=\.File~new("/proc/"p)~exists; end
  if \ended then address system "kill -9" p
  return 0
signIn: procedure expose s mailer
  use arg who
  x=s~signin~request(who); t=mailer~sent[mailer~sent~items]~TEXT
  parse var t . "?t=" tok "0a"x .
  return s~signin~confirm(tok~strip)~SESSION
dirOf: procedure
  d=.directory~new; do i=1 to arg() by 2; d[arg(i)]=arg(i+1); end
  return d
bearer: procedure expose s site
  use arg who
  back="https://client.example.com/cb"; verifier=copies("v3rif1er",8)
  cl=s~oauth~register(dirOf("redirect_uris",.array~of(back),"client_name","A real client","token_endpoint_auth_method","none"))~BODY["client_id"]
  a=s~oauth~authorize(dirOf("client_id",cl,"redirect_uri",back,"response_type","code","code_challenge",.Pkce~challenge(verifier),"code_challenge_method","S256","resource",site"/mcp","scope","cornerman","state","st"),who)
  ap=s~oauth~approve(a~HEADERS["X-Cornerman-Tx"],who,.true)
  parse value ap~LOCATION with "code=" code "&"
  return s~oauth~token(dirOf("grant_type","authorization_code","code",code,"client_id",cl,"redirect_uri",back,"code_verifier",verifier,"resource",site"/mcp"))~BODY["access_token"]
used: procedure expose s
  use arg who
  return s~usagePage(who)~value["usedWlu"]
web: procedure expose work li webN
  use arg method,params,at
  webN=webN+1; o=work"web"webN
  call put o".f",'{"jsonrpc":"2.0","id":1,"method":"'method'","params":'params'}'
  address system '(curl --noproxy "*" -s -m 90 --cacert "'work'tls.crt" --connect-to cornerman.rasenfalcon.com:443:127.0.0.1:'li~port '-o "'o'.b" --data-binary "@'o'.f" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" -H "MCP-Protocol-Version: 2025-06-18" -H "Authorization: Bearer 'at'" https://cornerman.rasenfalcon.com/mcp; echo done > "'o'.tmp"; mv "'o'.tmp" "'o'.done") >/dev/null 2>&1 &'
  do 1800 until .File~new(o".done")~exists; n=li~pump(.05); end
  return text(o".b")
page: procedure expose work li webN lastStatus
  /* the person's browser */
  use arg cook, form = ""
  webN=webN+1; o=work"web"webN; more=""
  if form\=="" then do; call put o".f",form; more='-X POST --data-binary "@'o'.f" -H "Content-Type: application/x-www-form-urlencoded" -H "Origin: https://cornerman.rasenfalcon.com"'; end
  address system '(curl --noproxy "*" -s -m 90 --cacert "'work'tls.crt" --connect-to cornerman.rasenfalcon.com:443:127.0.0.1:'li~port '-w "%{http_code}" -o "'o'.b" -H "Cookie: cm_session='cook'"' more 'https://cornerman.rasenfalcon.com/approvals > "'o'.s"; echo done > "'o'.done") >/dev/null 2>&1 &'
  do 1800 until .File~new(o".done")~exists; n=li~pump(.05); end
  lastStatus=text(o".s")
  return text(o".b")
form: procedure
  /* the button under the plan of one task */
  use arg p, answer, task = "K1"
  id=""
  do while p\=="" & id~word(1)\==task; parse var p 'name="plugin" value="' pid '"' . 'name="id" value="' id '"' . 'name="digest" value="' dg '"' p; id=id~changeStr("_"," "); end
  id=id~changeStr(" ","_")
  return "plugin="pid"&id="id"&digest="dg"&answer="answer
mcp: procedure expose work li webN
  /* a tool as an agent calls it: the structured answer; an error has code and detail */
  use arg tool,at
  d=.directory~new
  do i=3 to arg() by 2; d[arg(i)]=.JsonString~new(arg(i+1)); end
  t=web("tools/call",'{"name":"'tool'","arguments":'.CmJson~canon(d)'}',at)
  .local~lastBody=t
  r=.json~fromJson(t)
  if r["result"]==.nil then return r["error"]
  return r["result"]["structuredContent"]
say3: procedure
  /* an answer in short: the code of an error, or the state */
  use arg r
  if r["code"]\==.nil then return r["code"] r["detail"]
  return r["state"]
step: procedure
  use arg r, id
  do x over r["steps"]; if x["step"]~string==id then return x; end
  return .nil
sealed: procedure expose work li webN lastStatus
  /* propose, and the person's yes */
  use arg at, cook, plan, task = ""
  if task=="" then r=mcp("task.propose",at,"plan",plan)
  else r=mcp("task.propose",at,"plan",plan,"task",task)
  if r["code"]\==.nil then return r["code"] r["detail"]
  x=page(cook,form(page(cook),"yes",r["task"]~string))
  return r["task"]~string
turn: procedure expose work li webN
  /* claim and hand in: the answer of task.submit */
  use arg at, task, s, program
  c=mcp("task.claim",at,"task",task,"step",s)
  if c["code"]\==.nil then return c
  return mcp("task.submit",at,"task",task,"step",s,"attempt",c["attempt"],"fence",c["fence"],"program",program)
files: procedure expose work
  /* where a store of a tenant keeps its entries: names of files whose key ends so */
  use arg c, tenant, store, ending
  call SysFileTree c~ROOT"/plugins_data/"tenant"/task/"store"/*.e","f.","FO"; out=.array~new
  do i=1 to f.0; parse value text(f.i) with "CMSTORE/1" k .; if k~x2c~right(ending~length)==ending then out~append(f.i); end
  return out
swap: procedure
  /* a file with one change, and its text before */
  use arg f, a, b
  t=text(f); call put f,t~changeStr(a,b,1)
  return t

/* the engine's own view of a task, made with the plugin's host classes */
::class TskProbe
::method contextOf class
  use arg s, acc
  return s~plugins~contextFor(s~plugins~manifestOf("task"),acc,"probe")
::method stateOf class
  use arg s, acc, id
  c=self~contextOf(s,acc)
  return .TaskSlam~new(id,.TaskJournal~new(c,id),.TaskWho~new,.TaskEvidence~new(c,id),.TaskClock~new(c),.TaskIds~new)~get(.TaskWho~caller("AGENT",acc~ACCOUNT))
::method evidenceHolds class
  use arg s, acc, file
  parse value text(file) with "CMSTORE/1" k .; parse value k~x2c with . "|" id "|" ref
  return .TaskEvidence~new(self~contextOf(s,acc),id)~result(ref)\==.nil
::routine text
  use arg name
  t=.stream~new(name); if t~open("read shared")\=="READY:" then return ""
  x=t~charin(1,t~chars); t~close
  return x
::requires "CornermanAllowance.cls"
::requires "CornermanService.cls"
::requires "CornermanHost.cls"
::requires "CornermanListener.cls"
::requires "TestZones.cls"
::requires "json.cls"
::requires "TaskHost.cls"
