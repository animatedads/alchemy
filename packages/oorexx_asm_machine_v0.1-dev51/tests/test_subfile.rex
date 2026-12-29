/* test_subfile.rex - subfiles of a display file: the records are kept by the job, the pages are the workstation's.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).  The contract with the screen designer: REQ-00015875 on Rasen Falcon. */
.local~passed=0; .local~failed=0; nl="0A"x
fs=f("FPICKSCR   CF   E             WORKSTN SFILE(LINE:RRN)")d("RRN","4  0")d("N","3  0")
lr=c("","SETON","","","    LR")
dds="/* CRTDSPF: PICKSCR */"nl||a("","","CA03(03 'Exit')")a("R","LINE","SFL")fld("ITEM","12A  O")fld("QTY"," 3S 0B")a("R","HEAD","SFLCTL(LINE)")a("","","SFLSIZ(0003) SFLPAG(0003)")a("","","SFLCLR","50")a("","","SFLINZ","52")a("","","SFLDSP","51")a("","","PAGEDOWN(26)")fld("TOTAL"," 7S 0O")
three=e("FOR","N = 1 TO 3")e("EVAL","RRN = N")e("EVAL","ITEM = 'Item ' + %CHAR(N)")e("EVAL","QTY = N * 10")c("","WRITE","LINE")e("ENDFOR","")
readAll=c("","READC","LINE")e("DOW","NOT %EOF")c("ITEM","DSPLY","")c("QTY","DSPLY","")c("","READC","LINE")e("ENDDO","")

call is "the records go to the workstation with the control format, in the order of their numbers",out(fs||three||c("","WRITE","HEAD")lr||dds,""),"SCREEN PICKSCR HEAD TOTAL=[0]|SFL 1 ITEM=[Item 1] QTY=[10]|SFL 2 ITEM=[Item 2] QTY=[20]|SFL 3 ITEM=[Item 3] QTY=[30]"
call is "READC gives the records that were typed into, lowest number first, and then the end",tail(fs||three||c("","EXFMT","HEAD")readAll||lr||dds,"ENTER; 3:QTY=7; 1:QTY=5"),"DSPLY  Item 1|DSPLY    5|DSPLY  Item 3|DSPLY    7"
call is "READC gives a record one time",tail(fs||three||c("","EXFMT","HEAD")readAll||readAll||lr||dds,"ENTER; 2:QTY=1"),"DSPLY  Item 2|DSPLY    1"
call is "READC puts the number of the record into the field of SFILE",tail(fs||three||c("","EXFMT","HEAD")c("","READC","LINE")c("RRN","DSPLY","")lr||dds,"ENTER; 2:QTY=1"),"DSPLY     2"
call is "CHAIN by number gives the record; %FOUND says so",tail(fs||three||c("2","CHAIN","LINE")e("IF","%FOUND")c("ITEM","DSPLY","")e("ENDIF","")c("9","CHAIN","LINE")e("IF","NOT %FOUND")c("'none'","DSPLY","")e("ENDIF","")lr||dds,""),"DSPLY  Item 2|DSPLY  none"
call is "CHAIN with an indicator for no record",tail(fs||three||c("9","CHAIN","LINE","","60")e("IF","*IN60")c("'none'","DSPLY","")e("ENDIF","")lr||dds,""),"DSPLY  none"
call is "UPDATE writes the record that was read last",out(fs||three||c("2","CHAIN","LINE")e("EVAL","ITEM = 'changed'")c("","UPDATE","LINE")c("","WRITE","HEAD")lr||dds,"")~pos("SFL 2 ITEM=[changed] QTY=[20]")>0,1
call is "UPDATE without a record read before is status 1221",code(fs||three||c("","UPDATE","LINE")lr||dds,""),"RPG1221"
call is "a number that is there already is status 1021",code(fs||three||e("EVAL","RRN = 2")c("","WRITE","LINE")lr||dds,""),"RPG1021"
call is "the number that is there already, with an indicator",tail(fs||three||e("EVAL","RRN = 2")c("","WRITE","LINE","","  61")e("IF","*IN61")c("'twice'","DSPLY","")e("ENDIF","")lr||dds,""),"DSPLY  twice"
call is "a subfile whose size is its page is full behind it: the indicator in 75 and 76",tail(fs||three||e("EVAL","RRN = 4")c("","WRITE","LINE","","    62")e("IF","*IN62")c("'full'","DSPLY","")e("ENDIF","")lr||dds,""),"DSPLY  full"
call is "full, and no indicator: no error, %EOF says so, and the record is not there",tail(fs||three||e("EVAL","RRN = 4")c("","WRITE","LINE")e("IF","%EOF")c("'full'","DSPLY","")e("ENDIF","")c("4","CHAIN","LINE")e("IF","NOT %FOUND")c("'none'","DSPLY","")e("ENDIF","")lr||dds,""),"DSPLY  full|DSPLY  none"
call is "a WRITE that finds room puts %EOF off again",tail(fs||e("EVAL","RRN = 4")c("","WRITE","LINE")e("EVAL","RRN = 1")c("","WRITE","LINE")e("IF","NOT %EOF")c("'room'","DSPLY","")e("ENDIF","")lr||dds,""),"DSPLY  room"
call is "a subfile whose size is not its page grows",out(fs||three||e("EVAL","RRN = 40")c("","WRITE","LINE")c("","WRITE","HEAD")lr||dds~changestr("SFLSIZ(0003) SFLPAG(0003)","SFLSIZ(0006) SFLPAG(0003)"),"")~pos("SFL 40 ")>0,1
call is "SFLCLR, when its indicator is on, empties the subfile before the format is shown",out(fs||three||e("EVAL","*IN50 = *ON")c("","WRITE","HEAD")lr||dds,""),"SCREEN PICKSCR HEAD IN50 TOTAL=[0]"
call is "SFLCLR: the numbers can be written again",code(fs||three||e("EVAL","*IN50 = *ON")c("","WRITE","HEAD")e("EVAL","RRN = 2")c("","WRITE","LINE")lr||dds,""),""
call is "SFLINZ makes all records of the size, with blanks and zeros",out(fs||e("EVAL","*IN52 = *ON")c("","WRITE","HEAD")lr||dds,""),"SCREEN PICKSCR HEAD IN52 TOTAL=[0]|SFL 1 ITEM=[] QTY=[0]|SFL 2 ITEM=[] QTY=[0]|SFL 3 ITEM=[] QTY=[0]"
nx=dds~changestr(a("R","LINE","SFL"),a("R","LINE","SFL")a("","","SFLNXTCHG","70"))
call is "SFLNXTCHG: a record that is updated while its indicator is on is read by READC again",tail(fs||three||c("3","CHAIN","LINE")e("EVAL","*IN70 = *ON")c("","UPDATE","LINE")readAll||lr||nx,""),"DSPLY  Item 3|DSPLY   30"
call is "without SFLNXTCHG an update is no change",tail(fs||three||c("3","CHAIN","LINE")c("","UPDATE","LINE")readAll||c("'end'","DSPLY","")lr||dds,""),"DSPLY  end"
call is "the indicators of a record are those that were on when it was written",out(fs||e("EVAL","RRN = 1")e("EVAL","*IN44 = *ON")c("","WRITE","LINE")e("EVAL","*IN44 = *OFF")c("","WRITE","HEAD")lr||dds,"")~word(6),"IN44"
call is "PAGEDOWN sets its indicator and brings the data",tail(fs||three||c("","EXFMT","HEAD")e("IF","*IN26")readAll||e("ENDIF","")lr||dds,"PAGEDOWN; 2:QTY=4"),"DSPLY  Item 2|DSPLY    4"
call is "ROLLUP is PAGEDOWN",tail(fs||three||c("","EXFMT","HEAD")e("IF","*IN26")c("'down'","DSPLY","")e("ENDIF","")lr||dds,"ROLLUP"),"DSPLY  down"
call is "a key that the DDS does not name is refused",code(fs||three||c("","EXFMT","HEAD")lr||dds,"PAGEUP"),"BAD_OPERAND"
call is "a CA key brings no data: nothing was changed",tail(fs||three||c("","EXFMT","HEAD")readAll||c("'end'","DSPLY","")lr||dds,"F3; 2:QTY=4"),"DSPLY  end"
call is "a changed record that is not there is refused",code(fs||three||c("","EXFMT","HEAD")lr||dds,"ENTER; 7:QTY=4"),"BAD_OPERAND"
call is "a changed field that takes no input is refused",code(fs||three||c("","EXFMT","HEAD")lr||dds,"ENTER; 2:ITEM=x"),"BAD_OPERAND"
call is "a workstation of the host gets the records as a directory, and gives the changed ones",hosted(fs||three||c("","EXFMT","HEAD")readAll||lr||dds),"EXFMT PICKSCR HEAD 1:ITEM=Item 1,QTY=10 2:ITEM=Item 2,QTY=20 3:ITEM=Item 3,QTY=30 / Item 2 8 Item 3 9"
call is "one step back takes a written record back",undone(fs||three||lr||dds),"3 records, then 0"
call is "free form: write, chain, update, readc, %eof and %found",tail(fs||"       rrn = 1; item = 'One'; qty = 1; write line;"nl"       chain 1 line;"nl"       if %found; item = 'Uno'; update line; endif;"nl"       exfmt head;"nl"       readc line;"nl"       dow not %eof(pickscr); dsply item; readc line; enddo;"nl"       *inlr = *on;"nl||dds,"ENTER; 1:QTY=2"),"DSPLY  Uno"
call is "DDS: a subfile keyword that is not modelled is refused by name",refusal(fs||lr||dds||a("","","SFLDROP(CF04)")),"NOT_MODELLED the keyword SFLDROP of a subfile"
call is "DDS: SFLCTL of a format that is no subfile record",refusal(fs||lr||dds~changestr(a("R","LINE","SFL"),a("R","LINE",""))),"BAD_OPERAND SFLCTL(LINE): LINE has no keyword SFL"
call is "DDS: a subfile record without a control format",refusal(fs||lr||dds~changestr("SFLCTL(LINE)","")~changestr("SFLSIZ(0003) SFLPAG(0003)","")),"BAD_DIRECTIVE the subfile record LINE has no control format"
call is "DDS: the size is not less than the page",refusal(fs||lr||dds~changestr("SFLSIZ(0003)","SFLSIZ(0002)")),"BAD_OPERAND SFLSIZ(2) of HEAD is less than SFLPAG(3)"
call is "DDS: a control format needs SFLPAG",refusal(fs||lr||dds~changestr("SFLPAG(0003)","")),"BAD_DIRECTIVE the subfile control format HEAD has no SFLPAG"
call is "RPG: a subfile record without SFILE",refusal(fs~changestr("SFILE(LINE:RRN)","")||c("","WRITE","LINE")lr||dds)~word(1),"BAD_DIRECTIVE"
call is "RPG: SFILE of a format that is no subfile record",refusal(fs~changestr("SFILE(LINE:RRN)","SFILE(HEAD:RRN)")||lr||dds),"BAD_OPERAND SFILE: HEAD of PICKSCR is no subfile record"
call is "RPG: EXFMT of the subfile record itself",refusal(fs||c("","EXFMT","LINE")lr||dds)~word(1),"BAD_OPERAND"
r3="     FPICKSCR CF  E                    WORKSTN"nl"     F                                        RRN   KSFILE LINE"nl||,
   "     C                     Z-ADD1         RRN     40"nl"     C                     MOVE 'One'     ITEM"nl"     C                     Z-ADD5         QTY"nl"     C                     WRITELINE"nl||,
   "     C                     EXFMTHEAD"nl"     C                     READCLINE                     90"nl"     C           *IN90     IFEQ '0'"nl"     C           QTY       DSPLY"nl"     C                     END"nl"     C                     SETON                     LR"nl
call is "RPG III: the continuation line with SFILE, WRITE and READC",tail(r3||dds,"ENTER; 1:QTY=6","ibm-rpg"),"DSPLY    6"
say .passed "passed," .failed "failed"
exit .failed>0

is: procedure; use arg what,got,want; if got==want then do; .local~passed=.passed+1; return; end; .local~failed=.failed+1; say "FAILED" what; say "   got " got; say "   want" want; return
f: procedure; use arg t; return "     "t||"0A"x
d: procedure; use arg n,rest; return "     D "n~left(15)" S"copies(" ",14)rest||"0A"x
c: procedure; use arg f1,op,f2,res="",ind=""; return ("     C     "f1~left(14)||op~left(10)||f2~left(14)||res~left(14))~left(70)||ind||"0A"x
e: procedure; use arg op,ext; return "     C                   "op~left(10)||ext||"0A"x
a: procedure; use arg t,n,kw,cond=""; return ("     A  "cond~left(8)||t~left(1)" "n~left(10))~left(44)||kw||"0A"x
fld: procedure; use arg n,spec; return ("     A            "n~left(10))~left(32)||spec"  5  4"||"0A"x
run: procedure; use arg text,input,chip="ibm-rpgle"; m=.AsmMachines~build(chip,oneEach(text),input); m~run(90000); return m
out: procedure; use arg text,input,chip="ibm-rpgle"; signal on syntax name refused; m=run(text,input,chip); if m~isA(.string) then return m; t=""; do l over m~environment~output~makearray; t=t"|"l~strip; end; return t~substr(2)
refused: f=faultFrom(condition("O")); return "refused" f~code f~message
tail: procedure; use arg text,input,chip="ibm-rpgle"; t=out(text,input,chip); p=t~pos("DSPLY"); if p=0 then return t; return t~substr(p)
code: procedure; use arg text,input; signal on syntax name refused2; m=run(text,input); if m~isA(.string) then return m; if m~fault==.nil then return ""; f=m~fault; if f~code=="MESSAGE" then return f~message~word(5)~strip("T",":"); return f~code
refused2: f=faultFrom(condition("O")); return f~code
refusal: procedure; use arg text; signal on syntax name norefusal; m=.AsmMachines~build("ibm-rpgle",oneEach(text)); return "accepted"
norefusal: f=faultFrom(condition("O")); return f~code f~message
hosted: procedure; use arg text; m=.AsmMachines~build("ibm-rpgle",oneEach(text)); w=.HostScreen~new; m~environment~workstation=w; m~run(90000); if m~fault\==.nil then return m~fault~code m~fault~message
  t=""; do l over m~environment~output~makearray; t=t l~subword(2); end; return w~seen "/" t~space
undone: procedure; use arg text; m=.AsmMachines~build("ibm-rpgle",oneEach(text)); m~run(90000); a=m~cpu~at("SFL PICKSCR/LINE")~words; do while m~back; end; b=m~cpu~at("SFL PICKSCR/LINE"); if b==.nil then b=0; else b=b~words; return a "records, then" b
/* the sources of these tests were written with several statements on a line; ILE RPG takes one, so each gets a line of its own here */
oneEach: procedure
  use arg text
  nl="0A"x; out=""; data=.false
  do l over text~makearray(nl)
    if l~left(2)=="**" & l~strip~upper\=="**FREE" then data=.true
    if data then do; out=out||l||nl; iterate; end
    if l~left(5)="" & pos(l~substr(6,1)~upper,"HFDICOPA")>0 & l~substr(7,1)\==" " | l~pos(";")=0 then do; out=out||l||nl; iterate; end
    quote=.false; t=""
    do i=1 to l~length
      c=l~subchar(i); if c=="'" then quote=\quote
      if \quote & c=="/" & l~substr(i+1,1)=="/" then do; t=t||l~substr(i); leave; end
      t=t||c
      if \quote & c==";" then do; r=l~substr(i+1)~strip; if r\=="" & r~left(2)\=="//" then do; out=out||t||nl; t=copies(" ",7); end; end
    end
    out=out||t||nl
  end
  return out
::requires "AsmMachines.cls"
::options digits 45
::class HostScreen
::attribute seen
::method exchange
  expose seen
  use arg file,format,operation,out
  seen=operation file format; rows=out["SUBFILE"]
  do r over rows~allIndexes~sort; d=rows[r]; seen=seen r":ITEM="d["ITEM"]~strip",QTY="d["QTY"]; end
  a=.directory~new; a["AID"]="ENTER"; ch=.directory~new; x=.directory~new; x["QTY"]=9; ch[3]=x; y=.directory~new; y["QTY"]=8; ch[2]=y; a["CHANGED"]=ch; return a
