/* test_rpg4_files.rex - ILE RPG on a disk file as a model writes it: READ and CHAIN without indicators, %EOF and %FOUND of a file,
 * and refusals that name the columns of ILE RPG, not those of RPG III.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).  Found by Tom Dyer's test with Haiku in Cornerman, 27 December 2026: a refusal of READ
 * named columns 58 and 59 for a source of ILE RPG, where the indicator stands in 75 and 76. */
.local~passed=0; .local~failed=0; nl="0A"x
head="PGM"nl"CALL FILL"nl"CALL LIST"nl"ENDPGM"nl"/* CRTPF: STOCK */"nl"     A          R STOCKR"nl"     A            ITEM           8A"nl"     A            ONHAND         5P 0"nl"     A          K ITEM"nl||,
 "/* CRTPF: OTHER */"nl"     A          R OTHERR"nl"     A            CODE           2A"nl||,
 "/* CRTBNDRPG: FILL */"nl"     FSTOCK     O    E             DISK"nl||e("EVAL","ITEM = 'BOLT'")e("EVAL","ONHAND = 12")c("","WRITE","STOCKR")e("EVAL","ITEM = 'WIDGET'")e("EVAL","ONHAND = 4")c("","WRITE","STOCKR")e("EVAL","*INLR = *ON"),
 ||"/* CRTBNDRPG: LIST */"nl"     FSTOCK     IF   E           K DISK"nl"     FOTHER     IF   E             DISK"nl"     D KEY             S              8A   INZ('WIDGET')"nl
lr=e("EVAL","*INLR = *ON")
call is "READ without an indicator, and DOW NOT %EOF(file)",out(head||c("","READ","STOCK")e("DOW","NOT %EOF(STOCK)")c("ITEM","DSPLY","")c("","READ","STOCK")e("ENDDO","")lr),"DSPLY  BOLT|DSPLY  WIDGET"
call is "%EOF without a name is the last operation",out(head||c("","READ","STOCK")e("DOW","NOT %EOF")c("ITEM","DSPLY","")c("","READ","STOCK")e("ENDDO","")lr),"DSPLY  BOLT|DSPLY  WIDGET"
call is "%EOF of one file is not that of another",out(head||c("","READ","OTHER")c("","READ","STOCK")e("IF","%EOF(OTHER) AND NOT %EOF(STOCK)")c("'each its own'","DSPLY","")e("ENDIF","")lr),"DSPLY  each its own"
call is "the indicator in 75 and 76 works beside %EOF",out(head||c("","READ","OTHER","","    61")e("IF","*IN61 AND %EOF(OTHER)")c("'both'","DSPLY","")e("ENDIF","")lr),"DSPLY  both"
call is "CHAIN without an indicator, and %FOUND(file)",out(head||c("KEY","CHAIN","STOCK")e("IF","%FOUND(STOCK)")c("ONHAND","DSPLY","")e("ENDIF","")lr),"DSPLY      4"
call is "CHAIN that finds nothing: NOT %FOUND",out(head||e("EVAL","KEY = 'NONE'")c("KEY","CHAIN","STOCK")e("IF","NOT %FOUND")c("'none'","DSPLY","")e("ENDIF","")lr),"DSPLY  none"
call is "the indicator in 71 and 72 works beside %FOUND",out(head||e("EVAL","KEY = 'NONE'")c("KEY","CHAIN","STOCK","","62")e("IF","*IN62 AND NOT %FOUND(STOCK)")c("'both'","DSPLY","")e("ENDIF","")lr),"DSPLY  both"
call is "READE without an indicator",out(head||c("KEY","SETLL","STOCK")c("KEY","READE","STOCK")e("DOW","NOT %EOF(STOCK)")c("ITEM","DSPLY","")c("KEY","READE","STOCK")e("ENDDO","")lr),"DSPLY  WIDGET"
/* refusals name the columns of the language of the source */
call is "ILE RPG: READ with an indicator in 71 and 72 is told where it belongs",refusal(head||c("","READ","STOCK","","61")lr),"BAD_OPERAND READ takes no indicator in columns 71 and 72; the one for the end of the file stands in 75 and 76"
call is "ILE RPG: CHAIN with an indicator in 75 and 76",refusal(head||c("KEY","CHAIN","STOCK","","    62")lr),"BAD_OPERAND CHAIN takes no indicator in columns 75 and 76; the one for no record stands in 71 and 72"
call is "ILE RPG: SETGT",refusal(head||c("KEY","SETGT","STOCK","","    62")lr),"BAD_OPERAND SETGT takes no indicator in columns 75 and 76"
/* found by the Cornerman chat's replay on 0.1-dev41: an indicator in the result field was passed over, and the loop on the end of the file never ended */
call is "ILE RPG: an indicator in the result field of READ is refused, not passed over",refusal(head||at(c("","READ","STOCK"),58,"90")lr),"BAD_OPERAND READ has '90' in the result field, columns 50 to 63, and takes nothing there"
call is "ILE RPG: the same for CHAIN",refusal(head||at(c("KEY","CHAIN","STOCK"),50,"62")lr)~subword(1,10),"BAD_OPERAND CHAIN has '62' in the result field, columns 50"
call is "ILE RPG: an indicator in the columns of the length",refusal(head||at(c("","READ","STOCK"),64,"90")lr)~word(1),"BAD_OPERAND"
call is "ILE RPG: an indicator in the columns of the decimal positions",refusal(head||at(c("","READ","STOCK"),69,"90")lr)~word(1)~right(8),"MODELLED"
call is "ILE RPG: READ into a data structure that is not there is refused",refusal(head||at(c("","READ","STOCK"),50,"RECDS")lr)~subword(1,7),"UNDEFINED_LABEL READ: RECDS is not defined"
call is "ILE RPG: an indicator in 73 and 74 is the one for an error, and the program runs",out(head||at(c("","READ","STOCK"),73,"90")c("ITEM","DSPLY","")lr),"DSPLY  BOLT"
call is "ILE RPG: no refusal of a calculation names a column of RPG III",threes(),""
three="     FSTOCK   IF  F       8            DISK"nl
call is "RPG III: READ still needs its indicator, in 58 and 59",refusal3(three"     C                     READ STOCK"nl"     C                     SETON                     LR"nl),"BAD_OPERAND READ needs an indicator in columns 58 and 59, for the end of the file"
say .passed "passed," .failed "failed"
exit .failed>0
is: procedure; use arg what,got,want; if got==want then do; .local~passed=.passed+1; return; end; .local~failed=.failed+1; say "FAILED" what; say "   got " got; say "   want" want; return
c: procedure; use arg f1,op,f2,res="",ind=""; return ("     C     "f1~left(14)||op~left(10)||f2~left(14)||res~left(14))~left(70)||ind||"0A"x
at: procedure; use arg line,col,text; return line~strip("T","0A"x)~left(col-1)||text||"0A"x
e: procedure; use arg op,ext; return "     C                   "op~left(10)||ext||"0A"x
out: procedure; use arg text; signal on syntax name refusedOut; m=.AsmMachines~build("ibm-cl",text); m~run(200000); if m~fault\==.nil then return m~fault~code m~fault~message; t=""; do l over m~environment~output~makearray; t=t"|"l~strip("T"); end; return t~substr(2)
refusedOut: f=faultFrom(condition("O")); return f~code f~message "(line" f~line")"
refusal: procedure; use arg text; signal on syntax name norefusal; m=.AsmMachines~build("ibm-cl",text); return "accepted"
norefusal: f=faultFrom(condition("O")); return f~code f~message
refusal3: procedure; use arg text; signal on syntax name norefusal3; m=.AsmMachines~build("ibm-rpg",text); return "accepted"
norefusal3: f=faultFrom(condition("O")); return f~code f~message
/* every text of the translator that names columns of a calculation of RPG III comes out in the columns of ILE RPG */
threes: procedure
  t=.RpgIvTranslator~new; bad=""
  do w over .array~of("columns 54 and 55","columns 56 and 57","columns 58 and 59","columns 54 to 59","columns 56 to 59","none in 58 and 59","columns 49 to 51","in column 52","in column 53","columns 28 to 32")
    got=t~columnsOf("X needs an indicator in" w "here"); if got~pos(w)>0 then bad=bad w";"
  end
  return bad
::requires "AsmMachines.cls"
::requires "IbmRpg.cls"
