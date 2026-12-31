/* test_mi_calls.rex - the Machine Interface: several programs, invocations, automatic storage, exceptions that go from one program to another (dev14).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~passed=0; .local~failed=0
/* Leif Svalgaard, "MI Programming", Program Call Example: MICPGM1 calls MICPGM2 with two of three possible arguments, which mark what they got */
two="/* QPRCRTPG: MICPGM2 */ DCL SPCPTR .PARM1 PARM; DCL DD PARM1 CHAR(10) BAS(.PARM1); DCL SPCPTR .PARM2 PARM; DCL DD PARM2 CHAR(10) BAS(.PARM2); DCL SPCPTR .PARM3 PARM; DCL DD PARM3 CHAR(10) BAS(.PARM3);",
  "DCL OL MICPGM2 (.PARM1, .PARM2, .PARM3) PARM EXT MIN(1); DCL DD NBR-PARMS BIN(2); ENTRY * (MICPGM2) EXT; STPLLEN NBR-PARMS; CPYBLAP PARM1, 'PARM1', ' '; CMPNV(B) NBR-PARMS, 2/LO(=+2); CPYBLAP PARM2, 'PARM2', ' ';:",
  "CMPNV(B) NBR-PARMS, 3/LO(=+2); CPYBLAP PARM3, 'PARM3', ' ';: RETURN: RTX *; PEND;"
one="DCL SPCPTR .ARG1 INIT(ARG1); DCL DD ARG1 CHAR(10); DCL SPCPTR .ARG2 INIT(ARG2); DCL DD ARG2 CHAR(10); DCL OL MICPGM2 (.ARG1, .ARG2) ARG; DCL SYSPTR .MICPGM2; DCL DD RESOLVE CHAR(34); DCL DD RESOLVE-TYPE CHAR(2) DEF(RESOLVE) POS(1);",
  "DCL DD RESOLVE-NAME CHAR(30) DEF(RESOLVE) POS(3); DCL DD RESOLVE-AUTH CHAR(2) DEF(RESOLVE) POS(33) INIT(X'0000'); DCL DD MSG-TEXT CHAR(24); ENTRY * EXT;",
  "RESOLVE-TO-PGM: CPYBLA RESOLVE-TYPE, X'0201'; CPYBLAP RESOLVE-NAME, 'MICPGM2', ' '; RSLVSP .MICPGM2, RESOLVE, *, *; CPYBLAP ARG1, 'ARG1', ' '; CPYBLAP ARG2, 'ARG2', ' '; CALLX .MICPGM2, MICPGM2, *;",
  "BACK-FROM-CALL: CAT MSG-TEXT, ARG1, ARG2; RETURN: RTX *; PEND;"
call is "Svalgaard's two programs",run(one,two,"MSG-TEXT"),"'PARM1     PARM2         '"
call is "a program that is not here",run(one~changestr("NAME, 'MICPGM2'","NAME, 'MICPGM9'"),two,"MSG-TEXT"),"OBJECT_NOT_FOUND"
call is "fewer arguments than MIN",run(one~changestr("CALLX .MICPGM2, MICPGM2","CALLX .MICPGM2, *"),two,"MSG-TEXT"),"ARGUMENT_LIST"
/* examples/calls.mi: static and automatic storage, recursion; back, forward, frozen in the middle, and in a recording */
s=.stream~new(here()"../examples/calls.mi"); s~open("read"); calls=s~charin(1,s~chars); s~close
m=.AsmMachines~build("ibm-mi",calls); start=snap(m); m~run(500)
call is "calls.mi",m~status value(m,"GROSS") value(m,"F") m~memory~peek(.MiCpu~stride+.MiAssembler~static,2)~left(2)~c2x,"RETURNED 144.00 720 0002"
a=snap(m); do while m~back; end; call is "back through every program",snap(m),start; do while m~forward; end; call is "and forward",snap(m),a
do n over .array~of(3,16,24,31,36,41); m2=.AsmMachines~build("ibm-mi",calls); m2~run(n); f=.AsmState~new~freeze(m2); t=.AsmState~new~thaw(f~encoded); call is "frozen after" n "steps",.AsmState~new~freeze(t)~digest,f~digest; t~run(500); call is "thawed, it ends the same",snap(t),a; end
q=.AsmRecording~request(.AsmMachines~build("ibm-mi",calls),500); rr=.AsmRecording~new(q,asmRun(q))~machine; do while rr~forward; end; call is "in a recording",snap(rr),a
/* the caller | the program SUB | a variable of the caller | what it holds, or the refusal.  P is SUB, A the argument list */
d="DCL SYSPTR P INIT('SUB', TYPE(PGM)); DCL SYSPTR H INIT('HND', TYPE(PGM)); DCL SYSPTR U INIT('NOWHERE', TYPE(PGM)); DCL DD N PKD(5,2) INIT(P'5'); DCL DD S CHAR(3) INIT('abc'); DCL DD G BIN(2) INIT(0); DCL OL A (N) ARG; DCL OL AS (N, S) ARG; DCL SPCPTR Q INIT(S); DCL OL AQ (Q) ARG;"
hnd=info() "ENTRY * EXT; RETEXCPD .I, X'02'; CPYBLA ACT, X'0100'; SUBN PART, AVAIL, 46; ADDSPP .V, .I, PART; CPYBWP .RI, .SRC; RTNEXCP .R; PEND;"
do l over .array~of("CALLX P, A, *|DCL DD X PKD(5,2) PARM; DCL OL L (X) PARM EXT; ENTRY * (L) EXT; ADDN(S) X, 1; RTX *|N|6.00",-
  "CALLX P, A, *|DCL DD X PKD(5,2) PARM; DCL OL L (X) PARM EXT; ENTRY * (L) EXT; ADDN(S) X, 1|N|6.00",-
  "CALLX P, *, *; CALLX P, *, *; CPYNV G, 1|DCL DD X BIN(2) AUTO INIT(7); DCL DD OK BIN(2) INIT(0); ENTRY * EXT; ADDN(S) X, 1; CMPNV(B) X, 8 / EQ(E); DIV X, X, 0; E: RTX *|G|1",-
  "CALLX P, *, *|DCL DD X BIN(2) AUTO; ENTRY * EXT; ADDN(S) X, 1; RTX *|G|UNINITIALISED","CALLX P, *, *|/* QPRCRTPG: *CLRPASA */ DCL DD X BIN(2) AUTO; ENTRY * EXT; ADDN(S) X, 1; RTX *|G|0",-
  "CALLX P, AQ, *|DCL SPCPTR X PARM; DCL DD Y CHAR(3) BAS(X); DCL OL L (X) PARM EXT; ENTRY * (L) EXT; CPYBLA Y, 'xyz'; RTX *|S|'xyz'",-
  "CALLX P, AS, *|DCL DD X PKD(5,2) PARM; DCL OL L (X) PARM EXT; ENTRY * (L) EXT; RTX *|N|ARGUMENT_LIST","CALLX P, A, *|DCL SPCPTR X PARM; DCL OL L (X) PARM EXT; ENTRY * (L) EXT; RTX *|N|ARGUMENT_LIST",-
  "CALLX P, A, *|DCL DD X PKD(5,2) PARM; DCL DD Y CHAR(3) PARM; DCL OL L (X, Y) PARM EXT MIN(1); ENTRY * (L) EXT; CPYBLA Y, 'x'; RTX *|N|PARAMETER_REFERENCE",-
  "CALLX U, *, *|ENTRY * EXT; RTX *|G|OBJECT_NOT_FOUND","XCTL P, A; CPYNV N, 9|DCL DD X PKD(5,2) PARM; DCL OL L (X) PARM EXT; ENTRY * (L) EXT; CPYNV X, 2; RTX *|N|2.00",-
  "CALLX P, *, *|DCL SYSPTR ME INIT('SUB', TYPE(PGM)); ENTRY * EXT; CALLX ME, *, *; RTX *|G|AUTOMATIC_STORAGE",-
  "CALLX P, *, *; CPYNV G, 3|DCL DD X CHAR(4) AUTO; DCL SPCPTR XP AUTO INIT(X); DCL SPCPTR YP; DCL INSPTR IP AUTO INIT(E); ENTRY * EXT; CPYBLA X, 'auto'; SETSPP YP, X; CMPPTRE(B) XP, YP / EQ(IP); RTX 5; E: RTX *|G|3",-
  "/*M*/DCL EXCM M EXCID(H'0C0B') BP(TOOK);|CALLX P, *, *; RTX *; TOOK: CPYNV G, 5|DCL DD X BIN(2); ENTRY * EXT; DIV X, 1, 0; RTX *|G|DIVIDE_BY_ZERO",-
  "/*M*/DCL EXCM M EXCID(H'0C0B') BP(TOOK);|CALLX P, *, *; RTX *; TOOK: CPYNV G, 5|DCL DD X BIN(2); DCL EXCM R EXCID(H'0000') BP(E) RSG; ENTRY * EXT; DIV X, 1, 0; E: RTX *|G|5",-
  "/*M*/DCL EXCM M EXCID(H'0C02') BP(TOOK);|CALLX P, *, *; RTX *; TOOK: CPYNV G, 5|DCL DD X BIN(2); DCL EXCM R EXCID(H'0000') BP(E) RSG; ENTRY * EXT; DIV X, 1, 0; E: RTX *|G|DIVIDE_BY_ZERO",-
  "/*M*/DCL EXCM M EXCID(H'0C0B') INT(FIX);" info()"|CALLX P, *, *; ADDN(S) G, 1; RTX *; ENTRY FIX INT; RETEXCPD .I, X'01'; SUBN PART, AVAIL, 46; ADDSPP .V, .I, PART; ADDN G, SI, 100; CPYBWP .RI, .TGT; RTNEXCP .R|DCL DD X BIN(2); DCL EXCM R EXCID(H'0000') BP(E) RSG; ENTRY * EXT; CPYNV X, 3; DIV X, 1, 0; E: RTX *|G|103",-
  "/*M*/DCL EXCM M EXCID(H'0C0B') EXT(H);|DIV G, 1, 0; ADDN(S) G, 1|ENTRY * EXT; RTX *|G|1",-
  "CALLX P, *, *; CPYNV G, 7|DCL DD X BIN(2) INIT(1); DCL SYSPTR H INIT('HND', TYPE(PGM)); DCL EXCM M EXCID(H'0C0B') EXT(H); ENTRY * EXT; DIV X, 1, 0; RTX *|G|7",-
  "/*M*/DCL EXCM M EXCID(H'0C0B') EXT(P);|DIV G, 1, 0|ENTRY * EXT; RTX *|G|RETURN_INSTRUCTION")
  mon=""; if l~left(5)=="/*M*/" then parse var l "/*M*/" mon "|" l
  parse var l code "|" sub "|" name "|" want
  call is (mon code~left(60) "//" sub~right(60))~space,run(d mon "ENTRY * EXT;" code"; RTX *; PEND;","/* QPRCRTPG: SUB */" sub"; PEND; /* QPRCRTPG: HND */" hnd,name),want
end
/* a handler that is a program hands the exception on to the caller */
again=info() "ENTRY * EXT; RETEXCPD .I, X'02'; RTX *; PEND;"
sg="DCL SPCPTR .SG INIT(SG); DCL DD SG CHAR(20) BDRY(16); DCL PTR .TO DEF(SG) POS(1); DCL DD OPT CHAR(1) DEF(SG) POS(17) INIT(X'80'); DCL DD O2 CHAR(3) DEF(SG) POS(18) INIT(X'000001');"
again=sg info() "ENTRY * EXT; RETEXCPD .I, X'02'; SUBN PART, AVAIL, 46; ADDSPP .V, .I, PART; SETSPP .W, INP; CPYBWP .TO, INP->.WHO; SIGEXCP .SG, .I; RTX *; PEND;"
main="DCL SYSPTR P INIT('SUB', TYPE(PGM)); DCL DD G BIN(2) INIT(0);" sel() "DCL OL A (.MR) ARG; DCL EXCM M EXCID(H'0C0B') BP(TOOK); ENTRY * EXT; MATINVAT .MR, *, .MS; CALLX P, A, *; RTX *; TOOK: CPYNV G, 5; RTX *; PEND;"
sub="/* QPRCRTPG: SUB */ DCL SPCPTR X PARM; DCL OL L (X) PARM EXT;" sg info() "DCL PTR WHO BAS(X); DCL DD BADN BIN(2); ENTRY * (L) EXT; CPYBWP .TO, WHO; CPYBLA OPT, X'00'; CPYBLAP INFO, X'00', X'00'; CPYNV PROV, 48; CPYBLA ID, X'0C0B'; CPYNV CMPL, 0; SIGEXCP .SG, .I; RTX *; PEND;"
call is "a signal to an earlier invocation",run(main,sub,"G"),5
call is "a signal to it that nobody there takes",run(main~changestr("H'0C0B'","H'0C02'"),sub,"G"),"SIGNALLED"
do l over .array~of("BAD_DIRECTIVE|ENTRY * EXT; RTX *; PEND;~DCL DD X BIN(2); ENTRY * EXT; RTX *; PEND;|begins with its name","LABEL_TWICE|/* QPRCRTPG: A1 */~ENTRY * EXT; RTX *; PEND;~/* QPRCRTPG: A1 */ ENTRY * EXT; RTX *; PEND;|two programs","BAD_DIRECTIVE|ENTRY * EXT; RTX *; PEND;~/* QPRCRTPG: B1 */ ENTRY * EXT; RTX *;|does not end with PEND",-
  "NOT_MODELLED|DCL SYSPTR P INIT('A', TYPE(Q)); ENTRY * EXT; RTX *; PEND;|TYPE(PGM)","NOT_MODELLED|DCL SYSPTR P; DCL INSPTR I; ENTRY * EXT; CALLX P, *, I; RTX *; PEND;|return points","BAD_OPERAND|DCL DD X BIN(2); ENTRY * EXT; CALLX X, *, *; RTX *; PEND;|system pointer","BAD_DIRECTIVE|DCL DD B BIN(2); DCL DD X BIN(2) DEF(B) AUTO; ENTRY * EXT; RTX *; PEND;|cannot be AUTO","BAD_DIRECTIVE|DCL DD X BIN(2) PARM; DCL OL L (X) PARM EXT MIN(2); ENTRY * (L) EXT; RTX *; PEND;|does not fit","UNDEFINED_LABEL|DCL DD X BIN(2); ENTRY * EXT; RTX *; PEND;~/* QPRCRTPG: B1 */ ENTRY * EXT; CPYNV X, 1; PEND;|not declared")
  parse var l code "|" text "|" hint; call onPaper code,text~changestr("~","0A"x),hint
end
say .local~passed "passed," .local~failed "failed"; exit .local~failed>0
info: procedure
  return "DCL SPCPTR .I INIT(INFO); DCL DD INFO CHAR(304) BDRY(16); DCL DD PROV BIN(4) DEF(INFO) POS(1) INIT(304); DCL DD AVAIL BIN(4) DEF(INFO) POS(5); DCL DD ID CHAR(2) DEF(INFO) POS(9); DCL DD CMPL BIN(2) DEF(INFO) POS(11);",
    "DCL DD PART BIN(2); DCL SPCPTR .V; DCL DD INV CHAR(46) BAS(.V); DCL PTR .SRC DEF(INV) POS(1); DCL PTR .TGT DEF(INV) POS(17); DCL DD SI BIN(2) DEF(INV) POS(33);",
    "DCL SPCPTR .R INIT(RET); DCL DD RET CHAR(19) BDRY(16); DCL PTR .RI DEF(RET) POS(1); DCL DD MBZ CHAR(1) DEF(RET) POS(17) INIT(X'00'); DCL DD ACT CHAR(2) DEF(RET) POS(18) INIT(X'0100');"
sel: procedure
  t="DCL SPCPTR .MR INIT(MR); DCL DD MR CHAR(16) BDRY(16); DCL SPCPTR .MS INIT(MS); DCL DD MS CHAR(32);"; k=0
  do v over .array~of(1,0,0,0,1,0,0,16); t=t "DCL DD M"k "BIN(4) DEF(MS) POS("4*k+1") INIT("v");"; k=k+1; end; return t
run: procedure; use arg main,sub,name; signal on syntax name runNo
  m=.AsmMachines~build("ibm-mi",main"0A"x||sub); b=snap(m); m~run(30000); if m~fault\==.nil then got=m~fault~code; else got=value(m,name)
  if m~steps<900 & m~fault==.nil then do; a=snap(m); do while m~back; end; if snap(m)\==b then return "did not come back"; do while m~forward; end; if snap(m)\==a then return "did not go forward"; end
  return got
runNo: f=faultFrom(condition("O")); return "line" f~line f~code f~message f~hint
value: procedure; use arg m,name
  do x over m~cpu~people; if x~word(1)==name then return x~substr(27)~strip("L"); end; return "?"
onPaper: procedure; use arg code,text,hint
  signal on syntax name yes
  m=.AsmMachines~build("ibm-mi",text); call ok text~right(60) "- it was taken",.false; return
yes: f=faultFrom(condition("O")); call ok code text~right(60) "-" f~code f~message f~hint,f~code==code & (f~message f~hint)~pos(hint)>0; return
snap: procedure; use arg m
  t=m~steps m~status m~cpu~pc m~cpu~at("CALLS") m~cpu~at("PGM") m~cpu~at("AUTO")
  do x over m~memories; do p over x~pagesInUse; b=x~peek(p,256); if b~pos("1",257)>0 then t=t p"="||b; end; end
  return t
here: procedure; h=.context~package~name; return h~left(h~lastPos("/"))
ok: procedure; use arg what,good
  if good then .local~passed=.local~passed+1; else do; .local~failed=.local~failed+1; say "FAILED" what; end
  return
is: procedure; use arg what,got,want
  call ok what,got==want
  if got\==want then do; say "   got " got~left(200)~strip; say "   want" want~left(200)~strip; end
  return
::requires "AsmMachines.cls"
::requires "AsmState.cls"
::requires "AsmEngine.cls"
::requires "AsmRecording.cls"
::options digits 45
