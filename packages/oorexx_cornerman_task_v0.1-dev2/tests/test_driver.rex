/* test_driver.rex -- a driver for a test, a platform for a step, RPG IV as a testable job (tests/driver/expected.txt, REQ-00016017).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 27 Dec 2026.  The start and the helpers are those of test_task.rex.
 *   rexx tests/with_crypto.rex THIS WORKDIR HOLDPKG BRIDGE CORNERMAN TASK FOLDER OLDFOLDER [PLACES...]        see run_tests.sh */
parse arg work holdDir bridge cm here folder old placeWords
if work~right(1)\=="/" then work=work"/"
nl="0a"x; site="https://cornerman.rasenfalcon.com"; .local~fails=0; webN=0; li=.nil; hpid=""; lastStatus=""
if placeWords=="" then placeWords="BenchOwnPlaces.cls BenchOwnPlaces 2"
signal on syntax name died
address system 'openssl req -x509 -newkey rsa:2048 -nodes -keyout "'work'tls.key" -out "'work'tls.crt" -days 2 -subj /CN=cornerman.rasenfalcon.com -addext "subjectAltName=DNS:cornerman.rasenfalcon.com" >/dev/null 2>&1; chmod 600 "'work'tls.key"'
clock=.ShClock~new; mailer=.ShRecordedMailer~new
key=.ShKeyVault~randomHex(32); base=30000+SysQueryProcess("PID")//9000*2; cp=base; hp=base+1
sha=.SHA256~new(text(folder"/bench/cornerman.plugin.json"))~digest~lower
new=folder; folder=old; c=node("core"); s=.ShCornerman~new(c,mailer,.ShRecordedTransport~new,clock)
if s~plugins~stateOf("task")\=="AVAILABLE" then say "  plugin:" s~plugins~stateOf("task") s~plugins~reasonOf("task")
tom=signIn("tom@example.test"); at=bearer(tom); tomA=s~signin~resolve(tom); ann=signIn("ann@example.test"); atA=bearer(ann)
rita=signIn("rita@example.test"); r=s~signin~resolve(rita); atR=bearer(rita); x=s~authority~revokeUser(r~ACCOUNT); x=s~authority~bindUser(r~ACCOUNT,r~TENANT,.CmRoles~READONLY)
lc=c~copy; lc~LISTENPORT=0; lc~TLSCERT=work"tls.crt"; lc~TLSKEY=work"tls.key"; lc~LISTENWORKERS=16; lc~LISTENHOSTS="cornerman.rasenfalcon.com"
li=.CmListener~new(lc); if \li~start(s) then do; say "FAIL listener" li~problem; exit 1; end
hpid=startHost("h1","")


/* ==== TD08 ==== sealed under dev1, worked on under dev2 */
two='{"title":"Two letters","scope":"echo","steps":[{"id":"A1","text":"say the letter","engine":"c","tests":[{"input":"a","expect":"a"},{"input":"b","expect":"b","exit":0}]}],"not_taken":[{"text":"nothing","why":"no"}]}'
k1=sealed(at,tom,two); h1=.TskProbe~stateOf(s,tomA,k1)["PLAN_HASH"]; v1=s~plugins~manifestOf("task")~version
x=li~stop; folder=new; c~PLUGINS=new; zk=linein(c~SECRETS"/zone.key"); call lineout c~SECRETS"/zone.key"
call put c~SECRETS"/plugins.book",.CmPluginBook~signText(.array~of("CORNERMAN-PLUGIN-BOOK 1","PLUGIN id=bench version=0.1-dev7 manifest="sha "dir=bench default=ON","PLUGIN id=task version=0.1-dev2 manifest=".SHA256~new(text(folder"/task/cornerman.plugin.json"))~digest~lower "dir=task default=ON"),zk)
s=.ShCornerman~new(c,mailer,.ShRecordedTransport~new,clock); li=.CmListener~new(lc); x=li~start(s); v2=s~plugins~manifestOf("task")~version
r=turn(at,k1,"A1",'int main(void){ putchar(getchar()); return 0; }'~insert('#include <stdio.h>'nl)); k2=sealed(at,tom,two); h2=.TskProbe~stateOf(s,tomA,k2)["PLAN_HASH"]
call report "TD08",v1=="0.1-dev1" & v2=="0.1-dev2" & r["state"]=="PASSED" & h1==h2,v1 v2 s~plugins~reasonOf("task") say3(r) r["why"] h1 h2

/* ==== the RPG job ==== */
d1='/* CRTCLPGM: TEST */'nl'PGM'nl'DCL VAR(&AMT) TYPE(*DEC) LEN(9 2) VALUE(@A)'nl'DCL VAR(&CLS) TYPE(*CHAR) LEN(1) VALUE(''@C'')'nl'DCL VAR(&NET) TYPE(*DEC) LEN(9 2) VALUE(0)'nl'DCL VAR(&TXT) TYPE(*CHAR) LEN(12)'nl'CALL PGM(DISCOUNT) PARM(&AMT &CLS &NET)'nl'CHGVAR VAR(&TXT) VALUE(&NET)'nl'SNDPGMMSG MSG(''NET'' *BCAT &TXT)'nl'ENDPGM'nl
rpgPlan=.CmJson~canon(planOf("Discount","The discount of an invoice, as a program that others call","Program DISCOUNT with parameters amount (9P 2), class (1A) and net (9P 2). Class A: 10 percent from 1000.00 up, else 5 percent, rounded. Others: none.","asm-ibm-rpgle","",.array~of("large|A|1500.00|NET 000001350.00","on the limit|A|1000.00|NET 000000900.00","below|A|999.99|NET 000000949.99","other class|B|1000.00|NET 000001000.00"),d1))
rpg="/* CRTBNDRPG: DISCOUNT */"nl"     D Amount          S              9P 2"nl"     D Class           S              1A"nl"     D Net             S              9P 2"nl"     D Work            S              5P 2"nl"     C     *ENTRY        PLIST"nl"     C                   PARM                    Amount"nl"     C                   PARM                    Class"nl"     C                   PARM                    Net"nl-
 ||"     C                   SELECT"nl"     C                   WHEN      Class = 'A' AND Amount >= 1000"nl"     C                   EVAL(H)   Net = Amount * 0.90"nl"     C                   WHEN      Class = 'A'"nl"     C                   EVAL(H)   Net = Amount * 0.95"nl"     C                   OTHER"nl"     C                   EVAL      Net = Amount"nl"     C                   ENDSL"nl"     C                   EVAL      *INLR = *ON"nl

/* ==== TD01 ==== */
res=""; r=mcp("task.propose",at,"plan",rpgPlan); k=r["task"]~string; if r["code"]\==.nil then res="[propose" say3(r)"]"
j=.TskProbe~stateOf(s,tomA,k); h0=j["DRAFT_HASH"]; p=page(tom)
do w over .array~of("Seal the plan of" k": Discount","test 1: this source calls the program","CALL PGM(DISCOUNT) PARM(&AMT &CLS &NET)","VALUE(999.99)","NET 000000949.99"); if p~pos(w)=0 & p~pos(w~changeStr("&","&amp;"))=0 then res=res "["w"]"; end
if p~countStr("this source calls the program")\=4 | p~countStr("cannot be approved")>0 then res=res "[page" p~countStr("this source calls the program")"]"; if p~pos("this source calls the program")>p~pos("it must print exactly this") then res=res "[order]"
do ch over .array~of("LEN(12)|LEN(13)","1000.00) TYPE|1000.01) TYPE"); parse var ch a "|" b; if rpgPlan~pos(a)=0 then iterate; x=mcp("task.propose",at,"plan",rpgPlan~changeStr(a,b),"task",k); if .TskProbe~stateOf(s,tomA,k)["DRAFT_HASH"]==h0 then res=res "[same hash" a"]"; end
x=mcp("task.propose",at,"plan",rpgPlan,"task",k); if .TskProbe~stateOf(s,tomA,k)["DRAFT_HASH"]\==h0 then res=res "[not the first again]"
base='{"title":"a","scope":"b","steps":[{"id":"S1","text":"t","engine":"c","tests":[{"expect":"x","driver":"@"}]}]}'
do ch over .array~of("|driver must have 1 to 3500",copies("d",3501)"|driver must have 1 to 3500"); p1=ch~lastPos("|"); r=mcp("task.propose",at,"plan",base~changeStr("@",ch~left(p1-1))); if r["detail"]~string~pos(ch~substr(p1+1))=0 then res=res "[size" say3(r)"]"; end
tp=.TskProbe~stateOf(s,tomA,k)["DRAFT"]["STEPS"][1]; if tp["TEST_TEMPLATE"]~pos("driver" .SHA256~new(tp["TESTS"][1]["DRIVER"])~digest~lower)=0 then res=res "[the form of the verdict has no digest of the driver]"
call report "TD01",res=="",res

/* ==== TD02, TD03, TD05 ==== */
res=""; J=.TaskJudge; pr="P1"nl"P2"nl; dr="D1"nl"D2"nl"D3"
do e over .array~of("asm-ibm-cl","asm-ibm-rpg","asm-ibm-rpgle","asm-ibm-mi"); if J~whole(e,pr,dr)\==dr||nl||pr then res=res "["e"]"; end
do e over .array~of("c","cpp","objc"); if J~whole(e,pr,dr)\==pr||dr then res=res "["e"]"; end; if J~whole("c",pr,.nil)\==pr then res=res "[none]"
r=mcp("task.propose",at,"plan",base~changeStr('"engine":"c"','"engine":"asm-z80"')~changeStr("@","x")); if r["detail"]~string~pos("steps[1].tests[1].driver cannot be used with the engine asm-z80")=0 then res=res "[z80" say3(r)"]"
call report "TD02",res=="",res
res=""
do ch over .array~of("1 asm-ibm-rpgle on line 1 of the driver","3 asm-ibm-rpgle on line 3 of the driver","4 asm-ibm-rpgle on line 1","5 asm-ibm-rpgle on line 2","2 c on line 2","3 c on line 1 of the driver","5 c on line 3 of the driver"); parse var ch n e w; if J~lineOf(n,e,pr,dr)\==w then res=res "["ch":" J~lineOf(n,e,pr,dr)"]"; end
if J~inWords("bad on line 3, here","c",pr,dr)\=="bad on line 1 of the driver, here" | J~inWords("bad on line 2","c",pr,dr)\=="bad on line 2" | J~inWords("PARSE line 3 x (line 5)","c",pr,dr)\=="PARSE line 1 of the driver x (line 3 of the driver)" | J~inWords("no place","c",pr,dr)\=="no place" then res=res "[words" J~inWords("bad on line 3, here","c",pr,dr)"]"

/* ==== TD04, TD10, TD06 ==== */
q=page(tom,form(page(tom),"yes",k)); j=.TskProbe~stateOf(s,tomA,k); if j["PLAN"]==.nil then res=res "[not sealed" q~right(300)"]"
cl=mcp("task.claim",at,"task",k,"step","S1"); v=mcp("task.show",at,"task",k); t4=""
if cl["tests"][2]["driver"]~string~pos("VALUE(1000.00)")=0 | cl["next"]~string~pos("without the driver itself")=0 | step(v,"S1")["tests"][1]["driver"]~string~pos("DISCOUNT")=0 then t4=t4 "[claim" say3(cl)"]"
do tn over .array~of("task.submit","task.claim","task.check"); r=mcp(tn,at,"task",k,"step","S1","attempt",cl["attempt"],"fence",cl["fence"],"program",rpg,"driver","x"); if r["code"]\=="INVALID_ARGUMENT" then t4=t4 "["tn say3(r)"]"; end
call report "TD04",t4=="",t4
bad=J~whole("asm-ibm-rpgle",rpg,"x"); nope=mcp("task.submit",at,"task",k,"step","S1","attempt",cl["attempt"],"fence",cl["fence"],"program",rpg~changeStr("SELECT","SELEKT")); lack=mcp("task.submit",at,"task",k,"step","S1","attempt",cl["attempt"],"fence",cl["fence"],"program",rpg~changeStr("EVAL      *INLR","TIME      *INLR")); v=mcp("task.show",at,"task",k)
say "  RPG that is not taken:" nope["why"]; say "  RPG that is not modelled:" lack["why"]
t7=sealed(at,tom,'{"title":"Command","scope":"x","steps":[{"id":"E1","text":"any","engine":"asm-ibm-cl","tests":[{"expect":"ok"}]}]}'); late=turn(at,t7,"E1","PGM"nl"DCL VAR(&C) TYPE(*CHAR) LEN(7) VALUE('WRKSPLF')"nl"DCL VAR(&L) TYPE(*DEC) LEN(15 5) VALUE(7)"nl"CALL PGM(QCMDEXC) PARM(&C &L)"nl"ENDPGM"); say "  a command that is not modelled, met in the run:" late["state"]"." late["why"]
call report "TD07",late["state"]=="not judged" & mcp("task.show",at,"task",t7)["steps"][1]["attemptsUsed"]=1 & nope["state"]=="not judged" & lack["state"]=="not judged" & step(v,"S1")["attemptsUsed"]=1 & step(v,"S1")["state"]=="under way",say3(nope) nope["why"] "|" say3(lack) lack["why"]
r1=mcp("task.submit",at,"task",k,"step","S1","attempt",cl["attempt"],"fence",cl["fence"],"program",rpg~changeStr(">= 1000","> 1000")); say "  > in place of >=:" r1["state"]"." whyOf(r1,2)
r2=turn(at,k,"S1",rpg~changeStr("EVAL(H)   Net = Amount * 0.90","EVAL      Work = Amount * 0.90")); say "  a field that is too small:" r2["state"]"." whyOf(r2,1)
r3=turn(at,k,"S1",rpg); say "  the sound one:" r3["state"]"." whyOf(r3,1)
call report "TD10",r1["state"]=="FAILED" & whyOf(r1,1)=="" & whyOf(r1,2)~pos('expected "NET 000000900.00" and came "NET 000000950.00"')>0 & whyOf(r1,3)=="" & r2["state"]=="FAILED" & r3["state"]=="PASSED",say3(r1) whyOf(r1,1) "|" whyOf(r1,2) "|" say3(r2) whyOf(r2,1) "|" say3(r3) whyOf(r3,1) r3["why"]
/* the ways an IBM program ends with an error, without a driver */
o6=""; f6='{"title":"Errors","scope":"x","steps":[{"id":"E1","text":"any","engine":"asm-ibm-rpgle","attempts":9,"tests":[{"expect":"DSPLY  ok"}]}]}'; t6=sealed(at,tom,f6)
do ch over .array~of("dcl-s a packed(3:0) inz(0);\ndcl-s b packed(3:0) inz(5);\nb = b / a;|MCH1211","dcl-s a packed(3:0) inz(990);\na += 100;|RPG0103","dcl-s a packed(3:0);\ndcl-ds r;\n x packed(3:0);\nend-ds;\na = x + 1;|MCH1202"); parse var ch a "|" mg
  r=turn(at,t6,"E1","**FREE"nl||a~changeStr("\n",nl)||nl"*inlr = *on;"nl); y=whyOf(r,1); say "  " mg":" r["state"]"." y; if r["state"]\=="FAILED" | y~pos(mg)=0 | y~pos("it ended with an error: ")\=1 | y~pos("on line")>0 then o6=o6 "[" mg say3(r) y r["why"]"]"
end
if whyOf(r2,1)~pos("RPG9001")=0 then o6=o6 "[too small" whyOf(r2,1)"]"
call report "TD06",o6=="",o6

/* ==== TD05, TD11, TD03 ==== */
o5=""; do ch over .array~of("windows|c|must be one of linux ibmi aix64 aix32","aix32|asm-ibm-rpgle|is for c and cpp only","linux aix32|c|must be one of"); parse var ch a "|" e "|" b; r=mcp("task.propose",at,"plan",'{"title":"a","scope":"b","steps":[{"id":"S1","text":"t","engine":"'e'","platform":"'a'","tests":[{"expect":"x"}]}]}'); if r["detail"]~string~pos("steps[1].platform" b)=0 then o5=o5 "["a say3(r)"]"; end
main='#include <stdio.h>'nl'int main(void){'nl'  printf("%d %d\n", twice(21), (int)sizeof(long));'nl'  return 0;'nl'}'nl
do ch over .array~of("linux 8","aix32 4","none 8"); parse var ch a n
  pl=.CmJson~canon(planOf("Twice" a,"a function","int twice(int): two times its argument","c",a~changeStr("none",""),.array~of("one|||42" n),main)); t=sealed(at,tom,pl); say "  " a":" t
  if a\=="none" then if .TskProbe~stateOf(s,tomA,t)["PLAN"]["STEPS"][1]["PLATFORM"]\==a then o5=o5 "[sealed" a"]"; if a\=="none" then if mcp("task.show",at,"task",t)["steps"][1]["platform"]~string\==a then o5=o5 "[shown" a"]"
  r1=turn(at,t,"S1","int twice(int a) { return a + a + 1; }"); r3=turn(at,t,"S1","int twice(int a) { return a + a; }"); say "   " r1["state"] whyOf(r1,1) "|" r3["state"] whyOf(r3,1)
  if whyOf(r1,1)~pos('expected "42' n'" and came "43' n'"')=0 | r3["state"]\=="PASSED" then o5=o5 "["a say3(r1) whyOf(r1,1) say3(r3) whyOf(r3,1) r3["why"]"]"
end
x=mcp("task.propose",at,"plan",.CmJson~canon(planOf("Shown","a function","x","c","aix32",.array~of("one|||42"),main))); if page(tom)~pos("it is run as on this platform")=0 then o5=o5 "[page]"
call report "TD05",o5=="",o5; call report "TD11",o5=="",o5
/* a fault in a line of the driver, and one of the program, in C */
t=sealed(at,tom,.CmJson~canon(planOf("Lines","a function","x","c","",.array~of("one|||0"),'#include <stdio.h>'nl'int main(void){'nl'  int u;'nl'  printf("%d\n", u + get());'nl'  return 0;'nl'}')))
r=turn(at,t,"S1","int get(void)"nl"{"nl" return 0;"nl"}"); y1=whyOf(r,1); t=sealed(at,tom,.CmJson~canon(planOf("Lines 2","a function","x","c","",.array~of("one|||0"),"#include <stdio.h>"nl"int main(void){"nl"  int u;"nl"  u = get();"nl"  return u * 0;"nl"}"))); r=turn(at,t,"S1","int get(void)"nl"{"nl" int q;"nl" return q;"nl"}"); y2=whyOf(r,1); say "  lines:" y1 "|" y2
if y1~pos("on line 4 of the driver")=0 then res=res "[driver" y1"]"; if y2~pos("on line 4")=0 | y2~pos("driver")>0 then res=res "[program" y2"]"
call report "TD03",res=="",res
all=text(c~LOGS"/cornerman.log"); bad=all~countStr("an error at")+all~countStr("INTERNAL"); if bad>0 then do; say "FAIL errors in the log:" bad; .local~fails=.fails+1; do line over all~makeArray; if line~pos("an error at")>0 then say "  " line~left(300); end; end
x=stopHost("h1"); x=li~stop
say "FAILS" .fails
exit (.fails>0)

died:
  o=condition("O"); say "DIED line" sigl o~code o~message
  if li\==.nil then x=li~stop(3)
  if hpid\=="" then if hpid~datatype("W") then address system "kill" hpid
  exit 1

/* ---------- helpers ---------- */
planOf: procedure expose nl
  /* a plan of one step; each test: name|class|amount|expected, put into the driver */
  use arg title, scope, words, engine, platform, tests, driver
  p=.directory~new; p["title"]=js(title); p["scope"]=js(scope); st=.directory~new; st["id"]=js("S1"); st["text"]=js(words); st["engine"]=js(engine); if platform\=="" then st["platform"]=js(platform)
  st["attempts"]=.CmJsonNum~new("5"); st["tests"]=.array~new
  do x over tests; parse var x . "|" cls "|" amt "|" want; t=.directory~new; t["driver"]=js(driver~changeStr("@A",amt)~changeStr("@C",cls)); t["expect"]=js(want); st["tests"]~append(t); end
  p["steps"]=.array~of(st); return p
js: procedure
  use arg t
  return .JsonString~new(t)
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
  call put c~SECRETS"/plugins.book",.CmPluginBook~signText(.array~of("CORNERMAN-PLUGIN-BOOK 1","PLUGIN id=bench version=0.1-dev7 manifest="sha "dir=bench default=ON","PLUGIN id=task version="word("0.1-dev2 0.1-dev1",1+(folder~right(3)=="old")) "manifest=".SHA256~new(text(folder"/task/cornerman.plugin.json"))~digest~lower "dir=task default=ON"),zk)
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
::requires "TaskJudge.cls"
