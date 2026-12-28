/* test_commit.rex - RPG: COMIT and ROLBK go to the commander of the host; and the second DDS file that this package shares with the screen designer.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).  Asked for by the AS/400 platform (REQ-00016049) and the screen designer (REQ-00016057).
 * tests/data/WRKSCR.dspf and tests/data/WRKCUST.rpgle are from oorexx_screen_designer v0.1-dev10, code Claude (Opus 5.6), unchanged. */
.local~passed=0; .local~failed=0; nl="0A"x
lr=c("","SETON","","","    LR")
call is "fixed form: COMMIT and ROLBK give the host the commands COMMIT and ROLLBACK",seen(c("","COMMIT","")c("","ROLBK","")lr),"COMMIT|ROLLBACK"
call is "free form: commit and rolbk",seen("       commit;"nl"       rolbk;"nl"       *inlr = *on;"nl),"COMMIT|ROLLBACK"
call is "RPG III: COMIT",seen("     C                     COMIT"nl"     C                     SETON                     LR"nl,"ibm-rpg"),"COMMIT"
call is "what the host refuses is status 804 for COMMIT: the run ends with it",code(c("","COMMIT","")lr,"CPF8350"),"RPG0804"
call is "and status 805 for ROLBK",code(c("","ROLBK","")lr,"CPF8350"),"RPG0805"
call is "with an indicator in 73 and 74 the program goes on",out(c("","COMMIT","","","  61")e("IF","*IN61")c("'not done'","DSPLY","")e("ENDIF","")lr,"CPF8350"),"DSPLY  not done"
call is "the indicator is off when the host takes the command",out(c("","SETON","","","  61")c("","COMMIT","","","  61")e("IF","NOT *IN61")c("'done'","DSPLY","")e("ENDIF","")lr,""),"DSPLY  done"
call is "MONITOR takes it, and %STATUS is 804",out("       monitor; commit; on-error; dsply %char(%status); endmon;"nl"       *inlr = *on;"nl,"CPF8350")~space,"DSPLY 804"
call is "without a commander the command is refused by name when it is reached",code(c("","COMMIT","")lr,.nil),"NOT_MODELLED runs the command COMMIT"
call is "COMIT with a boundary in factor 1 is refused",refusal(c("1","COMMIT","")lr)~subword(1,6),"NOT_MODELLED COMMIT with a boundary in"
/* the DDS that both packages read */
d=.DdsDisplay~new("WRKSCR",textOf("data/WRKSCR.dspf")~makearray)
call is "the shared DDS: what this reader makes of WRKSCR.dspf",d~marker,"/* MIDSPF: QGPL/WRKSCR CUSTL:46:OPT.A.1.0.B.1,CUSTNO.S.6.0.O.2,CNAME.A.30.0.O.8,BAL.S.9.2.O.38:CA03.03:S,- CUSTC:14:POSN.A.10.0.B.1,TOPREC.S.4.0.H.11:CA03.03,PGDN.25:C,CUSTL,50,5,N50,- FOOT:0:-:CA03.03:- */"
call is "the shared DDS: the conditions of the subfile keywords",conds(d),"SFLCLR=N50 SFLDSP=50 SFLDSPCTL= SFLEND=51"
w=textOf("data/WRKCUST.rpgle")||"/* CRTDSPF: WRKSCR */"nl||textOf("data/WRKSCR.dspf")
call is "the designer's program runs here: a page down loads more, option 4 takes a customer off",work(w,"PAGEDOWN"nl"ENTER; 2:OPT=4; 9:OPT=2"nl"F3"),"7 records, then 12; record 2 [(deleted)] 0.00; record 9 [Customer 9] 0.00; DSPLY 1"
say .passed "passed," .failed "failed"
exit .failed>0
is: procedure; use arg what,got,want; if got==want then do; .local~passed=.passed+1; return; end; .local~failed=.failed+1; say "FAILED" what; say "   got " got; say "   want" want; return
c: procedure; use arg f1,op,f2,res="",ind=""; return ("     C     "f1~left(14)||op~left(10)||f2~left(14)||res~left(14))~left(70)||ind||"0A"x
e: procedure; use arg op,ext; return "     C                   "op~left(10)||ext||"0A"x
build: procedure; use arg text,chip,refuse; m=.AsmMachines~build(chip,text); if refuse\==.nil then m~environment~commander=.Host~new(refuse); return m
seen: procedure; use arg text,chip="ibm-rpgle"; m=build(text,chip,""); m~run(90000); if m~fault\==.nil then return m~fault~code m~fault~message; return m~environment~commander~seen~substr(2)
code: procedure; use arg text,refuse; m=build(text,"ibm-rpgle",refuse); m~run(90000); if m~fault==.nil then return "no refusal"; f=m~fault; if f~code=="MESSAGE" then return f~message~word(5)~strip("T",":"); return f~code f~message~subword(1,4)
out: procedure; use arg text,refuse; m=build(text,"ibm-rpgle",refuse); m~run(90000); if m~fault\==.nil then return m~fault~code m~fault~message; t=""; do l over m~environment~output~makearray; t=t"|"l~strip; end; return t~substr(2)
refusal: procedure; use arg text; signal on syntax name norefusal; m=.AsmMachines~build("ibm-rpgle",text); return "accepted"
norefusal: f=faultFrom(condition("O")); return f~code f~message
conds: procedure; use arg d; x=d~format("CUSTC"); t=""; do o over x~options~allIndexes~sort; t=t o"="||x~options[o]~space(0)~changestr(" ","+"); end; return t~strip
textOf: procedure; use arg n; parse source . . p; s=.stream~new(p~left(p~lastPos("/"))n); s~open("read"); t=s~charin(1,s~chars); s~close; return t
work: procedure; use arg text,input; m=.AsmMachines~build("ibm-rpgle",text,input); m~run(400000); if m~fault\==.nil then return m~fault~code m~fault~message
  o=m~environment~output~makearray; first=0; most=0; n=0; r2=""; r9=""; last=""
  do l over o
    if l~left(7)=="SCREEN " then do; if n>0 & first=0 then first=n; most=max(most,n); n=0; end
    if l~strip~left(4)=="SFL " then do; n=n+1; if l~word(2)==2 then r2=l; if l~word(2)==9 then r9=l; end
    if l~word(1)=="DSPLY" then last=l~space
  end
  most=max(most,n); if first=0 then first=most
  return first "records, then" most"; record 2" part(r2)"; record 9" part(r9)";" last
part: procedure; use arg l; parse var l "CNAME=[" nm "]"; parse var l "BAL=[" b "]"; return "["nm"]" b
::requires "AsmMachines.cls"
::requires "IbmDds.cls"
::options digits 45
::class Host
::attribute seen
::method init
  expose seen refuse
  use arg refuse
  seen=""
::method command
  expose seen refuse
  use arg text
  seen=seen"|"text; if refuse=="" then return .nil
  a=.directory~new; a["ID"]=refuse; a["TEXT"]="Commitment definition not found."; return a
