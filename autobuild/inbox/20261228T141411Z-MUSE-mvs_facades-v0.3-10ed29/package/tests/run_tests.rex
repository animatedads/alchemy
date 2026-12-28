/* MVS facades tests. Architecture: Tom Dyer. Code: Muse. */
parse source . . prog; here=.File~new(prog)~parent
bad=0; n=0
call check .true,"harness"

backend=.StubHerculesBackend~new
gw=.RestGateway~new(backend)
jcl="//PAYROLL JOB (ACCT),CLASS=A"||"0A"x||"//STEP1 EXEC PGM=IEFBR14"
r=gw~handle("POST","/zosmf/restjobs/jobs",'{"jcl":"'jcl~changeStr("0A"x,"\n")'","owner":"HERC01"}',"application/json","application/json",.nil)
call check r["status"]=201 & r["body"]~pos("JOB1001")>0,"REST submit job 201"
r=gw~handle("GET","/zosmf/restjobs/jobs/JOB1001","","","application/json",.nil)
call check r["body"]~pos('"maxcc":0')>0,"REST job status MAXCC 0"
r=gw~handle("GET","/zosmf/restjobs/jobs/JOB1001/output","","","application/xml",.nil)
call check r["contentType"]="application/xml" & r["body"]~pos("IEF404I")>0,"REST output as XML same runtime"
r=gw~handle("GET","/zosmf/restjobs/jobs/JOB9999","","","application/json",.nil)
call check r["status"]=400 & r["body"]~pos("FACADE-103")>0,"unknown job named"
r=gw~handle("GET","/zosmf/restfiles/ds?pattern=HERC01","","","application/json",.nil)
call check r["body"]~pos("HERC01.CNTL")>0,"dataset list pattern"
r=gw~handle("PUT","/zosmf/restfiles/ds/HERC01.CNTL(NEWJOB)",'{"content":"//NEWJOB JOB"}',"application/json","application/json",.nil)
call check r["status"]=200,"dataset write"
r=gw~handle("GET","/zosmf/restfiles/ds/HERC01.CNTL(NEWJOB)","","","application/json",.nil)
call check r["body"]~pos("NEWJOB")>0,"dataset read back"
r=gw~handle("POST","/zosmf/restconsoles/consoles/CONS1",'{"cmd":"D A,L"}',"application/json","application/json",.nil)
call check r["body"]~pos("IEE114I")>0,"console D A,L"
r=gw~handle("POST","/zosmf/restconsoles/consoles/CONS1",'{"cmd":"ZAP EVERYTHING"}',"application/json","application/json",.nil)
call check r["body"]~pos("FACADE-106")>0,"unmodelled console refused named"
gw~linkUp=.false
r=gw~handle("GET","/zosmf/restjobs/jobs/JOB1001","","","application/json",.nil)
call check r["status"]=504 & r["body"]~pos("FACADE-TIMEOUT")>0,"NAT/link break timeout named"
gw~linkUp=.true; gw~tlsRequired=.true
r=gw~handle("GET","/zosmf/restjobs/jobs/JOB1001","","","application/json",.directory~new)
call check r["status"]=403 & r["body"]~pos("plaintext refused")>0,"plaintext refused when TLS required"
h=.directory~new; h["x-scheme"]="https"
r=gw~handle("GET","/zosmf/restjobs/jobs/JOB1001","","","application/json",h)
call check r["status"]=200,"https accepted"
gw~token="s3cret"
r=gw~handle("GET","/zosmf/restjobs/jobs/JOB1001","","","application/json",h)
call check r["status"]=401,"no token refused"
h["authorization"]="Bearer s3cret"
r=gw~handle("GET","/zosmf/restjobs/jobs/JOB1001","","","application/json",h)
call check r["status"]=200,"bearer token accepted"
/* XML in, JSON out equivalence */
gw2=.RestGateway~new(.StubHerculesBackend~new)
xml='<request><cmd>D A,L</cmd></request>'
r=gw2~handle("POST","/zosmf/restconsoles/consoles/C1",xml,"application/xml","application/json",.nil)
call check r["body"]~pos("IEE114I")>0,"XML in JSON out"
/* registry same operations */
reg=.ServiceRegistry~new; gw2~registerOn(reg)
out=reg~handle('{"service":"zosmf","operation":"console","params":{"cmd":"D A,L"}}',"application/json","application/xml")
call check out["body"]~pos("IEE114I")>0,"runtime registry zosmf console XML"
/* card reader seam */
tmp="/tmp/facade-reader.jcl"
cr=.CardReaderBackend~new(tmp,"/tmp/facade-printer.txt")
j=cr~submitJcl(jcl,"HERC01")
call check .stream~new(tmp)~arrayin~items>=2,"card reader file written"

fw=.SyslogForwarder~new
e=fw~parseLine("IEF403I PAYROLL - STARTED")
call check e~get("type")="JOB_START" & e~get("job")="PAYROLL","syslog job start"
e=fw~parseLine("IEF472I PAYROLL - COMPLETION CODE - SYSTEM=S0C4")
call check e~get("type")="ABEND" & e~get("code")="S0C4" & e~get("severity")=3,"syslog abend severity"
res=fw~forward(.array~of("IEF404I PAYROLL - ENDED - MAXCC=0000","$HASP373 PAYROLL STARTED"),.true)
call check res~get("sent")=2 & fw~collector[1]["syslog"]~left(1)="<","forward structured+syslog"
res=fw~forward(.array~of("IEF403I X - STARTED"),.false)
call check res~get("dropped")=1,"collector down drops counted named"

tls=.TlsFrontEnd~new
call check tls~stunnelConfig~makestring~pos("accept = 992")>0,"stunnel config 992"
call check tls~opensslCommands~makestring~pos("openssl req")>0,"openssl commands"
signal on syntax name tlsPlain
tls~connect(3270,"plain"); call check .false,"plaintext 3270 refused"
tlsPlain: call check condition("O")~message~pos("FACADE-120")>0,"plaintext 3270 refused named"
signal off syntax
call check tls~connect(992,"tls")~get("tls")="TLS1.3","tls connect ok"
tls~certDaysLeft=-3
signal on syntax name tlsExp
tls~connect(992,"tls"); call check .false,"expired cert refused"
tlsExp: call check condition("O")~message~pos("certificate expired")>0,"expired cert fault named"
signal off syntax

sync=.GitPdsSync~new("HERC01")
files=.array~of("src/hello.cbl"||"09"x||"       IDENTIFICATION DIVISION.","jcl/payroll.jcl"||"09"x||"//PAYROLL JOB")
plan=sync~plan(files)
call check plan[1]["dataset"]="HERC01.COBOL(HELLO)","git flatten cobol member"
deck=sync~iebupdte(plan)
call check deck~get("deck")~pos("./ ADD NAME=HELLO")>0 & deck~get("ebcdicBytes")>0,"IEBUPDTE deck + EBCDIC proof"
signal on syntax name collide
sync~plan(.array~of("a/longfilename1.cbl"||"09"x||"x","b/longfilename2.cbl"||"09"x||"y"))
call check .false,"member collision refused"
collide: call check condition("O")~message~pos("collision")>0,"member collision named"
signal off syntax

racf=.RacfLite~new
racf~setDirectoryUser("alice",.true,.array~of("PAYROLL","TSO"))
lines=racf~sync
call check lines~makestring~pos("ADDUSER ALICE")>0,"racf-lite adduser generated"
call check racf~authenticate("ALICE"),"active user authenticates"
racf~setDirectoryUser("alice",.false,.array~of("PAYROLL"))
lines=racf~sync
call check lines~makestring~pos("ALTUSER ALICE REVOKE")>0,"disable propagates revoke"
signal on syntax name revoked
racf~authenticate("ALICE"); call check .false,"revoked refused"
revoked: call check condition("O")~message~pos("ICH408I")>0,"revoked logon named ICH408I"
signal off syntax
lines=racf~sync
call check lines~items=1,"diff only: no change no batch lines"

sched=.Scheduler~new
sched~add("EXTRACT","//EXTRACT JOB"||"0A"x||"//S EXEC PGM=X",10,"",0,0)
sched~add("REPORT","//REPORT JOB"||"0A"x||"//S EXEC PGM=Y",10,"EXTRACT",0,0)
ev=sched~run(0,backend)
call check ev~makestring~pos("REPORT DONE")>0 & ev~makestring~pos("TRIGGER cross-os")>0,"scheduler dependency + cross-OS trigger"
sched2=.Scheduler~new
sched2~add("FLAKY","//FLAKY JOB"||"0A"x||"//S EXEC PGM=ABEND",10,"",0,2)
ev=sched2~run(0,backend)
call check ev~makestring~pos("RETRY")>0,"scheduler retries abend"
sched3=.Scheduler~new
sched3~add("BAD","//BAD JOB"||"0A"x||"//S EXEC PGM=X MAXCC=8",10,"",0,0)
sched3~add("DOWN","//DOWN JOB"||"0A"x||"//S EXEC PGM=Y",10,"BAD",0,0)
ev=sched3~run(0,backend)
call check ev~makestring~pos("DOWN SKIPPED")>0,"MAXCC dependency skips downstream"

sb=.S370Backend~new
call check sb~console("D A,L")~makestring~pos("IEE114I")>0,"S370 backend stub fallback console"
call check .EbcdicCards~card("//JOB")~length=80,"EBCDIC card 80 bytes"
/* REQ-00016279: full CP037, punctuation included */
card=.EbcdicCards~card("//BADJOB JOB (1),CLASS=A")
call check card~left(24)~c2x="6161C2C1C4D1D6C240D1D6C2404DF15D6BC3D3C1E2E27EC1","CP037 card // ( ) , = translate, not ASCII"
call check .Ebcdic~fromEbcdic(card,"CP037")~strip="//BADJOB JOB (1),CLASS=A","CP037 card round-trips"
signal on syntax name longcard
.EbcdicCards~card(copies("X",81)); call check .false,"over-80 card refused"
longcard: call check condition("O")~message~pos("FACADE-132")>0,"over-80 card refused named"
signal off syntax
/* fake machine: console/printer scripted, deck captured */
prt="/tmp/facade-printer-real.txt"
call SysFileDelete prt
fm=.FakeMachine~new("good",prt)
rb=.S370Backend~new(fm,prt)
j=rb~submitJcl("//GOODJOB JOB (1),CLASS=A"||"0A"x||"//STEP1 EXEC PGM=IEFBR14","HERC01")
call check j["jobid"]="JOB00001" & j["status"]="OUTPUT","real job number/status from $HASP100/395"
call check j["maxcc"]=0 & j["source"]="S370","MAXCC from printer IEF142I"
call check fm~deckCards[1]~left(2)~c2x="6161","deck to 000C is EBCDIC //"
call check rb~jobs~items=0,"nothing from the stub with a machine"
call check rb~jobOutput("JOB00001")~makestring~pos("IEF142I")>0,"output is the printer file"
call check rb~console("D A,L")~makestring~pos("IEE114I")>0,"real console say/listener, machine driven"
signal on syntax name dsrefuse
rb~listDatasets("HERC01"); call check .false,"datasets refuse with machine"
dsrefuse: call check condition("O")~message~pos("FACADE-151")>0,"stub datasets not served as machine data"
signal off syntax
/* COND CODE 0004 + a step not executed */
call SysFileDelete prt
rb=.S370Backend~new(.FakeMachine~new("cc4",prt),prt)
gw3=.RestGateway~new(rb)
r=gw3~handle("POST","/zosmf/restjobs/jobs",'{"jcl":"//CCJOB JOB (1),CLASS=A\n//S1 EXEC PGM=X"}',"application/json","application/json",.nil)
call check r["body"]~pos('"retcode":"CC 0004"')>0 & r["body"]~pos('"maxcc":4')>0,"MAXCC 4 from printer, not stub 0"
j=rb~jobStatus("JOB00002")
call check j["stepsNotExecuted"]=1 & j["stepsExecuted"]=2,"IEF272I counted, not a code"
/* abend: never MAXCC 0 success */
call SysFileDelete prt
rb=.S370Backend~new(.FakeMachine~new("abend",prt),prt)
gw3=.RestGateway~new(rb)
r=gw3~handle("POST","/zosmf/restjobs/jobs",'{"jcl":"//BADJOB JOB (1),CLASS=A\n//STEP1 EXEC PGM=NOSUCHPG"}',"application/json","application/json",.nil)
call check r["body"]~pos("ABEND S806")>0,"abend reported as abend S806"
call check r["body"]~pos('"retcode":"CC 0000"')=0,"abend never CC 0000"
/* JCL error: IEF452I, no $HASP395, maxcc unknown */
call SysFileDelete prt
rb=.S370Backend~new(.FakeMachine~new("jclerr",prt),prt)
gw3=.RestGateway~new(rb)
r=gw3~handle("POST","/zosmf/restjobs/jobs",'{"jcl":"//ERRJOB JOB (1),CLASS=A\n//S1 EXEC PGM=X"}',"application/json","application/json",.nil)
call check r["body"]~pos("JCL ERROR")>0 & r["body"]~pos('"maxcc":null')>0,"IEF452I JCL error, maxcc null not 0"
/* silent machine: job does not arrive, named, no stub answer */
rb=.S370Backend~new(.FakeMachine~new("silent",prt),prt); rb~maxPolls=5
signal on syntax name noarrive
rb~submitJcl("//LOSTJOB JOB (1),CLASS=A"||"0A"x||"//S1 EXEC PGM=X","HERC01")
call check .false,"silent machine refused"
noarrive: call check condition("O")~message~pos("FACADE-150")>0,"no $HASP100 named, deck unread"
signal off syntax
say "checks:" n "failed:" bad
if bad>0 then exit 1
say "ALL PASS" n
exit 0
check: procedure expose bad n; use arg cond,label; n+=1
  if \cond then do; bad+=1; say "FAIL" label; end
  return

/* Fake ooRexx S/370 machine object: deck to 000C, console 0009
   say/listener, printer file, run/poll drives it. Scripted by mode. */
::class FakeMachine
::attribute mode; ::attribute printerPath; ::attribute deckCards; ::attribute emitted; ::attribute pendingConsole; ::attribute conn
::method init; expose mode printerPath deckCards emitted pendingConsole conn
  use arg mode,printerPath; deckCards=.array~new; emitted=.false; pendingConsole=""; conn=.FakeConnection~new(self)
::method channels; return .FakeChannels~new(self)
::method connection; expose conn; use arg addr; return conn
::method takeDeck; expose deckCards; use arg cards; deckCards=cards; return self
::method sayConsole; expose pendingConsole; use arg cmd; pendingConsole=cmd; return self
::method poll; return self
::method run; expose mode printerPath emitted pendingConsole; use arg quantum
  conn=self~connection("0009")
  if pendingConsole\="" then do
    if conn\==.nil & conn~listener\==.nil then conn~listener~line("IEE114I ACTIVE: JES2 VTAM TSO")
    pendingConsole=""; return self
  end
  if emitted | mode="silent" then return self
  emitted=.true
  if conn==.nil | conn~listener==.nil then return self
  L=conn~listener
  select
    when mode="good" then do
      L~line("10.01.47 JOB 1 $HASP100 GOODJOB ON READER1")
      L~line("10.01.48 JOB 1 $HASP373 GOODJOB STARTED - INIT 1 - CLASS A - SYS TK5R")
      L~line("10.01.49 JOB 1 $HASP395 GOODJOB ENDED")
      x=self~print("IEF142I GOODJOB STEP1 - STEP WAS EXECUTED - COND CODE 0000")
      L~line("10.01.50 JOB 1 $HASP250 GOODJOB PURGED")
    end
    when mode="cc4" then do
      L~line("10.02.47 JOB 2 $HASP100 CCJOB ON READER1")
      L~line("10.02.48 JOB 2 $HASP373 CCJOB STARTED - INIT 1 - CLASS A - SYS TK5R")
      L~line("10.02.49 JOB 2 $HASP395 CCJOB ENDED")
      x=self~print("IEF142I CCJOB S1 - STEP WAS EXECUTED - COND CODE 0000")
      x=self~print("IEF142I CCJOB S2 - STEP WAS EXECUTED - COND CODE 0004")
      x=self~print("IEF272I CCJOB S3 - STEP WAS NOT EXECUTED")
      L~line("10.02.50 JOB 2 $HASP250 CCJOB PURGED")
    end
    when mode="abend" then do
      L~line("10.03.47 JOB 3 $HASP100 BADJOB ON READER1")
      L~line("10.03.48 JOB 3 $HASP373 BADJOB STARTED - INIT 1 - CLASS A - SYS TK5R")
      L~line("10.03.49 JOB 3 IEF450I BADJOB STEP1 - ABEND S806 U0000")
      L~line("10.03.50 JOB 3 $HASP395 BADJOB ENDED")
      x=self~print("IEF142I BADJOB STEP0 - STEP WAS EXECUTED - COND CODE 0000")
      L~line("10.03.51 JOB 3 $HASP250 BADJOB PURGED")
    end
    when mode="jclerr" then do
      L~line("10.04.47 JOB 4 $HASP100 ERRJOB ON READER1")
      L~line("10.04.48 JOB 4 IEF452I ERRJOB - JOB NOT RUN - JCL ERROR")
    end
    otherwise nop
  end
  return self
::method print; expose printerPath; use arg line
  s=.stream~new(printerPath); s~open("write append"); s~lineout(line); s~close; return self

::class FakeChannels
::attribute machine
::method init; expose machine; use arg machine
::method device; expose machine; use arg addr; return .FakeDevice~new(machine)

::class FakeDevice
::attribute machine
::method init; expose machine; use arg machine
::method deck; expose machine; use arg cards; machine~takeDeck(cards); return self

::class FakeConnection
::attribute machine; ::attribute listener
::method current class; return .local~fakeConnection
::method init; expose machine listener; use arg machine; listener=.nil; .local~fakeConnection=self
::method say; expose machine; use arg cmd; machine~sayConsole(cmd); return self

::requires "Facades.cls"
