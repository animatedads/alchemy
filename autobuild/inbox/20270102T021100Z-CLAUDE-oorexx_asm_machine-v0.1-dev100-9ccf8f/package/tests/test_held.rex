/* test_held.rex - a record that another job holds: result 16 of the data management, FILE STATUS 9D in COBOL.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).  Asked for by the AS/400 platform chat (REQ-00016581): on COBOL/400 a program with
 * FILE STATUS gets 9D and goes on, to try again; without FILE STATUS the escape is right.  This emulator has one job: the host says which
 * records are held, in the state key DBn.HELD.  Here the test is the host. */
.local~passed=0; .local~failed=0; nl="0A"x
dds="/* CRTPF: ACCT */"nl"     A                                      UNIQUE"nl"     A          R ACCTR"nl"     A            ID             5A"nl"     A            BAL            7P 2"nl"     A          K ID"nl
head="/* CRTCBLPGM: MAIN */"nl"       ENVIRONMENT DIVISION."nl"       INPUT-OUTPUT SECTION."nl"       FILE-CONTROL."nl"           SELECT AF ASSIGN TO DATABASE-ACCT ORGANIZATION IS INDEXED"nl"               ACCESS MODE IS DYNAMIC"nl"               RECORD KEY IS ID@."nl"       DATA DIVISION."nl"       FILE SECTION."nl"       FD AF."nl"       01 AR."nl"           COPY DDS-ALL-FORMATS OF ACCT."nl"       WORKING-STORAGE SECTION."nl"       01 FS PIC XX."nl"       PROCEDURE DIVISION."nl"       P1."nl
fill="           OPEN OUTPUT AF."nl"           MOVE '00001' TO ID. MOVE 5 TO BAL. WRITE AR."nl"           MOVE '00002' TO ID. MOVE 7 TO BAL. WRITE AR."nl"           CLOSE AF."nl
with=head~changestr("@",nl"               FILE STATUS IS FS"); without=head~changestr("@","")
read="           OPEN I-O AF."nl"           MOVE '00001' TO ID."nl"           READ AF INVALID KEY DISPLAY 'missing'."nl"           DISPLAY 'read ' FS."nl"           MOVE '00002' TO ID."nl"           READ AF."nl"           DISPLAY 'read ' FS ' ' ID."nl"           STOP RUN."nl
call is "COBOL with FILE STATUS: a held record is 9D, and the program goes on to the next",run(dds||with||fill||read,1),"read 9D|read 00 00002"
call is "nothing is held: 00",run(dds||with||fill||read,""),"read 00|read 00 00002"
call is "COBOL without FILE STATUS: the escape CPF5027",run(dds||without||fill||read~changestr(" FS",""),1),"CPF5027"
call is "a file that is open for input reads a held record",run(dds||with||fill||read~changestr("OPEN I-O","OPEN INPUT"),1),"read 00|read 00 00002"
chg="           OPEN I-O AF."nl"           MOVE '00002' TO ID. MOVE 9 TO BAL."nl"           REWRITE AR."nl"           DISPLAY 'rewrite ' FS."nl"           DELETE AF."nl"           DISPLAY 'delete ' FS."nl"           MOVE '00001' TO ID."nl"           DELETE AF."nl"           DISPLAY 'delete ' FS."nl"           STOP RUN."nl
call is "REWRITE and DELETE by key of a held record are 9D; another record is deleted",run(dds||with||fill||chg,2),"rewrite 9D|delete 9D|delete 00"
seq="           OPEN I-O AF."nl"           READ AF NEXT AT END DISPLAY 'end'."nl"           DISPLAY 'next ' FS."nl"           READ AF NEXT AT END DISPLAY 'end'."nl"           DISPLAY 'next ' FS ' ' ID."nl"           STOP RUN."nl
call is "READ NEXT of a held record is 9D, and the file stands where it stood: the next READ meets it again",run(dds||with||fill||seq~changestr(" ' ' ID",""),1),"next 9D|next 9D"
/* the record is let go while the program runs: it tries again, as programs on the machine do */
loop="           OPEN I-O AF."nl"           MOVE '00001' TO ID."nl"       AGAIN."nl"           READ AF."nl"           IF FS = '9D' DISPLAY 'held' GO TO AGAIN."nl"           DISPLAY 'got ' FS."nl"           STOP RUN."nl
m=.AsmMachines~build("ibm-cobol",dds||with||fill||loop); k=held(m,1); m~run(400); do while m~status=="READY" & m~environment~output~countStr("held")<3; m~run(50); end; m~cpu~set(k,.nil); m~run(90000)
t=m~environment~output~changestr("0D"x,"")~strip("T","0A"x)~changestr("0A"x,"|"); call is "the program tries again until the other job lets the record go",t~right(11) (t~countStr("held")>=3),"held|got 00 1"
/* RPG */
rpg="/* CRTBNDRPG: R */"nl"**free"nl"dcl-f ACCT usage(*update) keyed;"nl"chain '00001' ACCT;"nl"dsply 'after';"nl"*inlr = *on;"nl
t="PGM"nl"CALL FILL"nl"CALL R"nl"ENDPGM"nl||dds||"/* CRTCBLPGM: FILL */"nl||without~substr(without~pos("       ENVIRONMENT"))||fill||"           STOP RUN."nl||rpg
signal on syntax name refused; m=.AsmMachines~build("ibm-cl",t); call held m,1; m~run(200000); r=m~environment~output~changestr("0D"x,"")~strip("T","0A"x)~changestr("0A"x,"|"); if m~fault\==.nil then r=m~fault~code m~fault~message
signal shown
refused: r="refused" faultFrom(condition("O"))~message
shown: log=""; do l over m~cpu~jobLog; log=log l; end
call is "ILE RPG: a held record is RPG's status 1218; without an error indicator the program is given up, as with any error of RPG",r~subword(1,6) (log~pos("RPG1218")>0),"MESSAGE sends the escape message RPG9001: 1"
t=t~changestr("chain '00001' ACCT;","chain '00002' ACCT;"); m=.AsmMachines~build("ibm-cl",t); call held m,1; m~run(200000); call is "ILE RPG: another record is read",m~environment~output~changestr("0D"x,"")~strip("T","0A"x),"DSPLY  after"
/* dev55 (AS/400 platform, REQ-00016645): the extender N reads without a lock, so a held record is read; and it leaves no lock for an UPDATE */
t0=t~changestr("chain '00002' ACCT;","chain '00001' ACCT;")
do l over .array~of("chain(n) '00001' ACCT;dsply ID;|DSPLY  00001","setll *start ACCT;read(n) ACCT;dsply ID;|DSPLY  00001","setll '00001' ACCT;reade(n) '00001' ACCT;dsply ID;|DSPLY  00001","setll *end ACCT;readp(n) ACCT;readp(n) ACCT;dsply ID;|DSPLY  00001")
  parse var l code "|" want; u=t0~changestr("chain '00001' ACCT;"nl"dsply 'after';",code~changestr(";",";"nl)); m=.AsmMachines~build("ibm-cl",u); call held m,1; m~run(200000)
  r=m~environment~output~changestr("0D"x,"")~strip("T","0A"x)~changestr("0A"x,"|"); if m~fault\==.nil then r=m~fault~code m~fault~message
  call is "ILE RPG:" code~left(code~pos(";")) "reads a held record",r,want
end
u=t0~changestr("chain '00001' ACCT;"nl"dsply 'after';","chain(n) '00002' ACCT;"nl"monitor;"nl"  update ACCTR;"nl"on-error;"nl"  dsply 'no lock';"nl"endmon;"nl"chain '00002' ACCT;"nl"update ACCTR;"nl"dsply 'updated';"); m=.AsmMachines~build("ibm-cl",u); m~run(200000)
r=m~environment~output~changestr("0D"x,"")~strip("T","0A"x)~changestr("0A"x,"|"); if m~fault\==.nil then r=m~fault~code m~fault~message
call is "ILE RPG: a record read with N is not locked: UPDATE is an error; read without N it is updated",r,"DSPLY  no lock|DSPLY  updated"
fixed="/* CRTBNDRPG: R */"nl"     FACCT      UF   E           K DISK"nl"     C     '00001'       CHAIN(N)  ACCT                               90"nl"     C     ID            DSPLY"nl"     C                   SETON                                        LR"nl
u=t0~left(t0~pos("/* CRTBNDRPG: R */")-1)||fixed; m=.AsmMachines~build("ibm-cl",u); call held m,1; m~run(200000); r=m~environment~output~changestr("0D"x,"")~strip("T","0A"x); if m~fault\==.nil then r=m~fault~code m~fault~message
call is "ILE RPG in columns: CHAIN(N) reads a held record",r,"DSPLY  00001"
say .passed "passed," .failed "failed"
exit .failed>0
is: procedure; use arg what,got,want; if got==want then do; .local~passed=.passed+1; return; end; .local~failed=.failed+1; say "FAILED" what; say "   got " got~left(300); say "   want" want~left(300); return
held: procedure; use arg m,records                /* the host: these records of ACCT are held by another job */
  do w over m~cpu~at("FILES")~makearray(" "); parse var w name ":" . ":" id ":" .; if name~substr(name~pos("/")+1)=="ACCT" then do; k="DB"id".HELD"; if records\=="" then m~cpu~set(k,records); return k; end; end
  return ""
run: procedure; use arg text,records
  signal on syntax name no; m=.AsmMachines~build("ibm-cobol",text)
  call held m,records; m~run(200000)
  if m~fault\==.nil then do; f=m~fault; if f~code=="MESSAGE" then return f~message~word(5)~strip("T",":"); return f~code f~message; end
  return m~environment~output~changestr("0D"x,"")~strip("T","0A"x)~changestr("0A"x,"|")
no: f=faultFrom(condition("O")); return "refused" f~code f~message
::requires "AsmMachines.cls"
