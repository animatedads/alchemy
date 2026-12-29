/* test_rpg4_strict.rex - what the replay of the trial sources asked for: nothing in the columns of a calculation is passed over; a refusal
 * shows the columns of the line; %DEC and %INT of characters; a command key without a response indicator; keys that go down.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).  Asked for by the Cornerman chat (REQ-00016107, REQ-00016129) and the AS/400 platform
 * (REQ-00016095, REQ-00016101). */
.local~passed=0; .local~failed=0; nl="0A"x
d="     D A               S              5P 0"nl"     D B               S              5P 0"nl
lr=e("EVAL","*INLR = *ON")
/* an operation that takes no result field and sets no indicator has nothing in their columns */
call is "IFEQ with an indicator in the result field",refusal(d||at(c("A","IFEQ","B"),58,"90")c("","ENDIF","")lr),"BAD_OPERAND IFEQ has '90' in the result field, columns 50 to 63, and takes nothing there"
call is "DOWEQ with resulting indicators: it sets none",refusal(d||at(c("A","DOWEQ","B"),75,"90")c("","ENDDO","")lr),"BAD_OPERAND DOWEQ has '90' in the columns of the resulting indicators, columns 71 to 76, and sets none"
call is "the hint says how an indicator is tested in ILE RPG",hint(d||at(c("A","DOWEQ","B"),75,"90")c("","ENDDO","")lr)~left(72),"An indicator is tested as *IN and its number: IF *IN90 = *OFF, or DOW NO"
do o over .array~of("ELSE","ENDIF")
  call is o "with something in the result field",refusal(d||c("A","IFEQ","B")at(c("",o,""),50,"X")copies(c("","ENDIF",""),o=="ELSE")lr)~subword(1,3),"BAD_OPERAND" o "has"
end
call is "EXSR with an indicator",refusal(d||at(c("","EXSR","SUB"),71,"61")lr||c("SUB","BEGSR","")c("","ENDSR",""))~subword(1,3),"BAD_OPERAND EXSR has"
call is "LEAVE with a length",refusal(d||c("A","DOUEQ","B")at(c("","LEAVE",""),64,"    5")c("","ENDDO","")lr)~subword(1,6),"BAD_OPERAND there is a length, and"
call is "SETON keeps its indicators",refusal(d||at(c("","SETON",""),71,"61")lr),"accepted"
call is "COMP keeps its indicators",refusal(d||at(c("A","COMP","B"),75,"61")lr),"accepted"
call is "RPG III: the same, with its own columns",refusal3("     C           A         IFEQ B         X"nl"     C                     END"nl"     C                     SETON                     LR"nl)~subword(1,14),"BAD_OPERAND IFEQ has 'X' in the result field, columns 43 to 48, and takes"
/* the columns of the line under a refusal */
h=hint("     FSTOCK     IF   E             DISK"nl||at(c("","READ","STOCK"),58,"90")lr||"/* CRTPF: STOCK */"nl"     A          R STOCKR"nl"     A            ITEM           8A"nl)
call is "a refusal of a calculation shows the columns as IBM's editor heads them",h~makearray~items h~makearray[2],"3      CL0N01Factor1+++++++Opcode&ExtFactor2+++++++Result++++++++Len++D+HiLoEq"
call is "and the line under them",h~makearray[3],"     C                   READ      STOCK                 90"
call is "a line with an expression has the other head",hint(d||e("EVAL","A = NOPE + 1")lr)~makearray[2],"     CL0N01Factor1+++++++Opcode&ExtExtended-factor2+++++++++++++++++++++++++++++"
/* %DEC and %INT of characters: IBM's rules */
f="**free"nl"dcl-s t char(12);"nl"dcl-s n packed(7:2);"nl"dcl-s k packed(5:0);"nl
call is "%DEC of characters: blanks, a sign in front, a period",out(f"t = ' -123.45 '; n = %dec(t:7:2); dsply %char(n);"nl"*inlr = *on;"nl),"DSPLY  -123.45"
call is "a comma is a decimal point too, and the sign can stand behind",out(f"t = '7,5-'; n = %dec(%trim(t):7:2); dsply %char(n);"nl"*inlr = *on;"nl),"DSPLY  -7.50"
call is "blanks between the digits",out(f"t = '1 2 3'; k = %dec(t:5:0); dsply %char(k);"nl"*inlr = *on;"nl),"DSPLY  123"
call is "%DEC cuts the decimal positions that do not fit, %DECH adjusts",out(f"t = '9.999'; n = %dec(t:7:2); dsply %char(n); n = %dech(t:7:2); dsply %char(n);"nl"*inlr = *on;"nl),"DSPLY  9.99|DSPLY  10.00"
call is "%INT and %INTH of characters",out(f"t = '17.6'; k = %int(t); dsply %char(k); k = %inth(t); dsply %char(k);"nl"*inlr = *on;"nl),"DSPLY  17|DSPLY  18"
do bad over .array~of("12A"," ","1.2.3","-5-","5- 3","+",".")
  call is "'"bad"' is status 105",out(f"monitor; t = '"bad"'; k = %dec(t:5:0); on-error 105; dsply 'status 105'; endmon;"nl"*inlr = *on;"nl),"DSPLY  status 105"
end
call is "more whole digits than asked for is status 103",out(f"monitor; t = '123456'; k = %dec(t:5:0); on-error 103; dsply 'status 103'; endmon;"nl"*inlr = *on;"nl),"DSPLY  status 103"
call is "without MONITOR the run ends with RPG0105",out(f"t = 'x'; k = %dec(t:5:0);"nl"*inlr = *on;"nl)~subword(1,6),"MESSAGE sends the escape message RPG0105:"
call is "%DEC of characters needs digits and decimal positions",refusal(f"k = %dec(t);"nl"*inlr = *on;"nl)~subword(1,5),"BAD_OPERAND %DEC with 1 argument(s);"
/* a command key without a response indicator */
k=.DdsDisplay~new("S",("     A                                      CA03"nl"     A                                      CF05('Refresh')"nl"     A                                      CA12(12 'Cancel')"nl"     A          R ONE"nl"     A            NAME          10A  B  5  4"nl)~makearray)
call is "DDS: CA03 and CF05('text') are keys without an indicator, CA12(12) has one",keysOf(k),"CA03.00 CF05.00 CA12.12"
scr="     FS         CF   E             WORKSTN"nl||c("","EXFMT","ONE")e("IF","*IN12")c("'twelve'","DSPLY","")e("ENDIF","")c("'back'","DSPLY","")lr||"/* CRTDSPF: S */"nl"     A                                      CA03"nl"     A                                      CA12(12 'Cancel')"nl"     A          R ONE"nl"     A            NAME          10A  B  5  4"nl
call is "F3 without an indicator: control comes back, and no indicator is on",last(scr,"F3"),"DSPLY  back"
call is "F12 with its indicator, in the same file",last(scr,"F12")~right(11),"DSPLY  back"
call is "a key that the file does not have is still refused",(last(scr,"F7")~pos("has no such key")>0),1
call is "DDS: a key with something else in its brackets",ddsBad("     A                                      CA03(XX)"nl"     A          R ONE"nl"     A            NAME          10A  B  5  4"nl)~subword(1,6),"BAD_OPERAND the command key CA03 with"
/* KA to KY: the command key of the answer, without a response indicator in the DDS */
kk="     FS         CF   E             WORKSTN"nl||c("","EXFMT","ONE")e("IF","*INKC")c("'F3 by KC'","DSPLY","")e("ENDIF","")||"     C   KE'F5 by KE'    DSPLY"nl||e("IF","NOT *INKC AND NOT *INKE AND NOT *INKL")c("'no key'","DSPLY","")e("ENDIF","")lr||"/* CRTDSPF: S */"nl"     A                                      CA03"nl"     A                                      CF05"nl"     A                                      CA12(12)"nl"     A          R ONE"nl"     A            NAME          10A  B  5  4"nl
call is "*INKC is on behind F3, though the DDS gives CA03 no indicator",last(kk,"F3"),"DSPLY  F3 by KC"
call is "KE in the conditioning columns is F5",last(kk,"F5"),"DSPLY  F5 by KE"
call is "Enter: none of them is on",last(kk,"ENTER"),"DSPLY  no key"
call is "F12 is KL; the others are off again",last(kk,"F12"),""
call is "there is no KO",refusal(d||e("IF","*INKO")e("ENDIF","")lr)~subword(1,5),"NOT_MODELLED the indicator KO"
/* the columns of a line of DDS under its refusal */
h=ddsHint("     A          R ONE"nl"     A            NAME         10A  B  5  4"nl)
call is "DDS of a display file: the columns as IBM's editor heads them",h~makearray[h~makearray~items-1],"     AAN01N02N03T.Name++++++RLen++TDpBLinPosFunctions++++++++++++++++++++++++++++"
call is "and the line under them",h~makearray[h~makearray~items],"     A            NAME         10A  B  5  4"
h=pfHint("     A          R REC"nl"     A            CODE         3A"nl)
call is "DDS of a physical file: its own head",h~makearray[h~makearray~items-1],"     A..........T.Name++++++RLen++TDpB......Functions++++++++++++++++++++++++++++"
/* keys that go down: IBM's values of page 71 of "DDS for physical and logical files" */
pf="/* CRTPF: NUMS */"nl"     A          R NUMR"nl"     A            GRP            1A"nl"     A            NUM            3S 0"nl"     A          K GRP"nl"     A          K NUM                       DESCEND"nl
call is "DDS: DESCEND makes the key word end in D",.DdsFile~new("NUMS",pf~makearray~section(2))~marker,"/* MIFILE: QGPL/NUMS 4 1.1.A,2.3.SD N */"
prog="PGM"nl"CALL FILL"nl"CALL LIST"nl"ENDPGM"nl||pf"/* CRTBNDRPG: FILL */"nl"**free"nl"dcl-f NUMS usage(*output);"nl"GRP='A'; NUM=98; write NUMR; NUM=0; write NUMR; NUM=-98; write NUMR; NUM=97; write NUMR; NUM=20; write NUMR; NUM=99; write NUMR;"nl"GRP='B'; NUM=5; write NUMR; NUM=7; write NUMR;"nl"*inlr = *on;"nl"/* CRTBNDRPG: LIST */"nl"**free"nl"dcl-f NUMS keyed;"nl"dcl-s g char(1) inz('A');"nl"dcl-s n zoned(3:0) inz(50);"nl
call is "the records come with the numbers going down inside each group",outCl(prog"read NUMS; dow not %eof(NUMS); dsply (GRP + %char(NUM)); read NUMS; enddo;"nl"*inlr = *on;"nl)~changestr("DSPLY  ",""),"A99|A98|A97|A20|A0|A-98|B7|B5"
call is "SETLL goes to the first record at or behind the key, in the order of the file",outCl(prog"setll (g:n) NUMS; read NUMS; dsply %char(NUM);"nl"*inlr = *on;"nl),"DSPLY  20"
call is "CHAIN by such a key",outCl(prog"n = 20; chain (g:n) NUMS; if %found; dsply 'found'; endif; n = 21; chain (g:n) NUMS; if not %found; dsply 'not'; endif;"nl"*inlr = *on;"nl),"DSPLY  found|DSPLY  not"
call is "SETGT and READP",outCl(prog"n = 20; setgt (g:n) NUMS; readp NUMS; dsply %char(NUM); setgt g NUMS; read NUMS; dsply (GRP + %char(NUM));"nl"*inlr = *on;"nl),"DSPLY  20|DSPLY  B7"
call is "READE over one group",outCl(prog"setll g NUMS; reade g NUMS; dow not %eof; n = NUM; reade g NUMS; enddo; dsply %char(n);"nl"*inlr = *on;"nl),"DSPLY  -98"
say .passed "passed," .failed "failed"
exit .failed>0
is: procedure; use arg what,got,want; if got==want then do; .local~passed=.passed+1; return; end; .local~failed=.failed+1; say "FAILED" what; say "   got " got; say "   want" want; return
c: procedure; use arg f1,op,f2,res="",ind=""; return ("     C     "f1~left(14)||op~left(10)||f2~left(14)||res~left(14))~left(70)||ind||"0A"x
e: procedure; use arg op,ext; return "     C                   "op~left(10)||ext||"0A"x
at: procedure; use arg line,col,text; return line~strip("T","0A"x)~strip("T")~left(col-1)||text||"0A"x
out: procedure; use arg text,input=""; signal on syntax name refusedOut; m=.AsmMachines~build("ibm-rpgle",oneEach(text),input); m~run(300000); if m~fault\==.nil then return m~fault~code m~fault~message; t=""; do l over m~environment~output~makearray; if l~word(1)=="DSPLY" then t=t"|"l~strip("T"); end; return t~substr(2)
refusedOut: f=faultFrom(condition("O")); return f~code f~message "(line" f~line")"
outCl: procedure; use arg text; signal on syntax name refusedCl; m=.AsmMachines~build("ibm-cl",oneEach(text)); m~run(300000); if m~fault\==.nil then return m~fault~code m~fault~message; t=""; do l over m~environment~output~makearray; t=t"|"l~strip("T"); end; return t~substr(2)
refusedCl: f=faultFrom(condition("O")); return f~code f~message "(line" f~line")"
last: procedure; use arg text,input; signal on syntax name refusedLast; m=.AsmMachines~build("ibm-rpgle",oneEach(text),input); m~run(300000); if m~fault\==.nil then return m~fault~code m~fault~message; t=""; do l over m~environment~output~makearray; if l~word(1)=="DSPLY" then t=t"|"l~strip("T"); end; return t~substr(2)
refusedLast: f=faultFrom(condition("O")); return f~code f~message
refusal: procedure; use arg text; signal on syntax name norefusal; m=.AsmMachines~build("ibm-rpgle",oneEach(text)); return "accepted"
norefusal: f=faultFrom(condition("O")); return f~code f~message
hint: procedure; use arg text; signal on syntax name hinted; m=.AsmMachines~build("ibm-rpgle",oneEach(text)); return "accepted"
hinted: f=faultFrom(condition("O")); return f~hint
refusal3: procedure; use arg text; signal on syntax name norefusal3; m=.AsmMachines~build("ibm-rpg",text); return "accepted"
norefusal3: f=faultFrom(condition("O")); return f~code f~message
ddsHint: procedure; use arg text; signal on syntax name ddsH; x=.DdsDisplay~new("S",text~makearray); return "accepted"
ddsH: f=faultFrom(condition("O")); return f~hint
pfHint: procedure; use arg text; signal on syntax name pfH; x=.DdsFile~new("S",text~makearray); return "accepted"
pfH: f=faultFrom(condition("O")); return f~hint
keysOf: procedure; use arg d; t=""; do k over d~keys; t=t k[1]"."k[2]; end; return t~strip
ddsBad: procedure; use arg text; signal on syntax name ddsNo; d=.DdsDisplay~new("S",text~makearray); return "accepted"
ddsNo: f=faultFrom(condition("O")); return f~code f~message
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
::requires "IbmDds.cls"
