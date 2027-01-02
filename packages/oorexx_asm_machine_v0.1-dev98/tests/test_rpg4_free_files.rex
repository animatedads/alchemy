/* test_rpg4_free_files.rex - ILE RPG, free form: DCL-F and the operations on files, as a model writes them first; and the names of
 * operations that RPG III cut to five letters, which ILE RPG does not take.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).  Asked for by Tom Dyer ("Freeform next") and the Cornerman chat (REQ-00016107, REQ-00016113)
 * after the trial of 27 December 2026, in which Haiku's first source had DCL-F and passed checks with UPDAT and the name of a file. */
.local~passed=0; .local~failed=0; nl="0A"x
head="PGM"nl"CALL FILL"nl"CALL LIST"nl"ENDPGM"nl"/* CRTPF: STOCK */"nl"     A          R STOCKR"nl"     A            WH             3A"nl"     A            ITEM           8A"nl"     A            ONHAND         5P 0"nl"     A          K WH"nl"     A          K ITEM"nl||,
 "/* CRTBNDRPG: FILL */"nl"**free"nl"dcl-f STOCK usage(*output);"nl"WH = 'GLA'; ITEM = 'BOLT'; ONHAND = 12; write STOCKR;"nl"WH = 'GLA'; ITEM = 'WIDGET'; ONHAND = 4; write STOCKR;"nl"WH = 'EDI'; ITEM = 'NUT'; ONHAND = 7; write STOCKR;"nl"*inlr = *on;"nl||,
 "/* CRTBNDRPG: LIST */"nl"**free"nl
upd="dcl-f STOCK disk(*ext) usage(*update:*delete) keyed;"nl"dcl-s w char(3) inz('GLA');"nl"dcl-s i char(8) inz('WIDGET');"nl
inp="dcl-f STOCK keyed;"nl"dcl-s w char(3) inz('GLA');"nl"dcl-s i char(8) inz('WIDGET');"nl
lr="*inlr = *on;"nl
call is "DCL-F with USAGE(*OUTPUT), and WRITE of the record format",out(head||inp"read STOCK; dsply ITEM;"nl||lr),"DSPLY  NUT"
call is "READ and DOW NOT %EOF(file): the records by their key",out(head||inp"read STOCK;"nl"dow not %eof(STOCK);"nl"  dsply ITEM;"nl"  read STOCK;"nl"enddo;"nl||lr),"DSPLY  NUT|DSPLY  BOLT|DSPLY  WIDGET"
call is "READ of the record format",out(head||inp"read STOCKR; dsply ITEM;"nl||lr),"DSPLY  NUT"
call is "CHAIN with a list of keys, %FOUND, UPDATE of the record format",out(head||upd"chain (w : i) STOCK;"nl"if %found(STOCK);"nl"  ONHAND += 1;"nl"  update STOCKR;"nl"endif;"nl"chain (w:i) STOCKR; dsply ONHAND;"nl||lr),"DSPLY      5"
call is "CHAIN(N): no record is locked here, so it changes nothing",out(head||inp"chain(n) (w:i) STOCK; dsply ONHAND;"nl||lr),"DSPLY      4"
call is "CHAIN that finds nothing",out(head||inp"i = 'NONE'; chain (w:i) STOCK;"nl"if not %found(STOCK); dsply 'none'; endif;"nl||lr),"DSPLY  none"
call is "SETLL and READE with one key of two: a part of the file",out(head||inp"setll w STOCK;"nl"reade w STOCK;"nl"dow not %eof();"nl"  dsply ITEM;"nl"  reade w STOCK;"nl"enddo;"nl||lr),"DSPLY  BOLT|DSPLY  WIDGET"
call is "SETLL with %EQUAL and %FOUND",out(head||inp"setll (w:i) STOCK; if %equal(STOCK); dsply 'there'; endif;"nl"i = 'C'; setll (w:i) STOCK; if %found and not %equal; dsply 'behind'; endif;"nl"w = 'ZZZ'; setll w STOCK; if not %found(STOCK); dsply 'end'; endif;"nl||lr),"DSPLY  there|DSPLY  behind|DSPLY  end"
call is "SETGT and READP",out(head||inp"setgt w STOCK; readp STOCK; dsply ITEM;"nl||lr),"DSPLY  WIDGET"
call is "DELETE with a key, and %FOUND",out(head||upd"i = 'BOLT'; delete (w:i) STOCK; if %found; dsply 'gone'; endif;"nl"delete (w:i) STOCK; if not %found(STOCK); dsply 'twice not'; endif;"nl||lr),"DSPLY  gone|DSPLY  twice not"
call is "DELETE of the record that was read",out(head||upd"chain (w:i) STOCK; delete STOCKR; chain (w:i) STOCK; if not %found; dsply 'gone'; endif;"nl||lr),"DSPLY  gone"
call is "USAGE(*INPUT:*OUTPUT): the file is read and written",out(head||"dcl-f STOCK usage(*input:*output) keyed;"nl"WH = 'ABC'; ITEM = 'NEW'; ONHAND = 1; write STOCKR; setll *loval STOCK; read STOCK; dsply ITEM;"nl||lr),"DSPLY  NEW"
call is "USROPN, OPEN and CLOSE; without KEYED the records come as they were written",out(head||"dcl-f STOCK usropn;"nl"open STOCK; read STOCK; dsply ITEM; close STOCK;"nl||lr),"DSPLY  BOLT"
/* what is refused, and what the refusal says */
call is "UPDATE with the name of the file is refused, and the refusal names the record format",refusal(head||upd"chain (w:i) STOCK; update STOCK;"nl||lr),"BAD_OPERAND UPDATE STOCK: for a file that is described outside of the program UPDATE takes the name of the record format, STOCKR, not the name of the file"
call is "WRITE with the name of the file too",refusal(head||"dcl-f STOCK usage(*input:*output);"nl"write STOCK;"nl||lr)~subword(1,3),"BAD_OPERAND WRITE STOCK:"
call is "UPDATE of a file that is only read",refusal(head||inp"read STOCK; update STOCKR;"nl||lr),"BAD_OPERAND UPDATE of STOCK, which is not a file for update"
call is "a key list with a literal, since dev46",out(head||inp"chain (w:'BOLT') STOCK; dsply ONHAND;"nl||lr),"DSPLY     12"
call is "CHAIN without a key",refusal(head||inp"chain STOCK;"nl||lr)~subword(1,5),"BAD_OPERAND CHAIN needs a key"
call is "an extender that is not modelled is refused by name, with what to write (E on CHAIN is modelled since dev66: tests/test_rpg_error.rex)",refusal(head||inp"chain(h) (w:i) STOCK;"nl||lr)~subword(1,7),"NOT_MODELLED the operation extender (H) of CHAIN"
call is "a printer file in free form",refusal(head||"dcl-f REPORT printer;"nl||lr)~subword(1,7),"UNDEFINED_LABEL the file REPORT is described externally,"
call is "a keyword of DCL-F that is not modelled",refusal(head||"dcl-f STOCK ignore(STOCKR);"nl||lr)~subword(1,7),"NOT_MODELLED the keyword IGNORE of DCL-F STOCK"
/* fixed form: the names of RPG III */
fx="     FSTOCK     UF   E           K DISK"nl"     D W               S              3A   INZ('GLA')"nl"     D I               S              8A   INZ('WIDGET')"nl"     C     KEYS          KLIST"nl"     C                   KFLD                    W"nl"     C                   KFLD                    I"nl
call is "fixed form: UPDATE with the record format",out(head~changestr("**free"nl||"/* @ */","")~left(head~length-7)||fx||c("KEYS","CHAIN","STOCK")e("EVAL","ONHAND = 9")c("","UPDATE","STOCKR")c("KEYS","CHAIN","STOCK")c("ONHAND","DSPLY","")e("EVAL","*INLR = *ON")),"DSPLY      9"
do pair over .array~of("UPDAT UPDATE","DELET DELETE","SETOF SETOFF","RETRN RETURN","EXCPT EXCEPT","REDPE READPE","UNLCK UNLOCK","CHEKR CHECKR","BITOF BITOFF","DEFN DEFINE","LOKUP LOOKUP","OCUR OCCUR","COMIT COMMIT","SELEC SELECT")
  call is "fixed form:" pair~word(1) "is the name of RPG III, and the refusal gives the new one",refusal(head~left(head~length-7)||fx||c("",pair~word(1),"STOCKR")),"BAD_OPERAND '"pair~word(1)"' is the name of this operation in RPG III; in ILE RPG it is" pair~word(2)
end
call is "RPG III keeps its names",refusal3("     C                     SETOF                     61"nl"     C                     SETON                     LR"nl),"accepted"
call is "fixed form: UPDATE with the name of the file",refusal(head~left(head~length-7)||fx||c("KEYS","CHAIN","STOCK")c("","UPDATE","STOCK")e("EVAL","*INLR = *ON"))~subword(1,3),"BAD_OPERAND UPDATE STOCK:"
call is "fixed form: a refusal says DELETE, not DELET",refusal(head~left(head~length-7)||fx||c("","DELETE","STOCKR","","    61")e("EVAL","*INLR = *ON")),"BAD_OPERAND DELETE takes no indicator in columns 75 and 76"
say .passed "passed," .failed "failed"
exit .failed>0
is: procedure; use arg what,got,want; if got==want then do; .local~passed=.passed+1; return; end; .local~failed=.failed+1; say "FAILED" what; say "   got " got; say "   want" want; return
c: procedure; use arg f1,op,f2,res="",ind=""; return ("     C     "f1~left(14)||op~left(10)||f2~left(14)||res~left(14))~left(70)||ind||"0A"x
e: procedure; use arg op,ext; return "     C                   "op~left(10)||ext||"0A"x
out: procedure; use arg text; signal on syntax name refusedOut; m=.AsmMachines~build("ibm-cl",oneEach(text)); m~run(300000); if m~fault\==.nil then return m~fault~code m~fault~message; t=""; do l over m~environment~output~makearray; t=t"|"l~strip("T"); end; return t~substr(2)
refusedOut: f=faultFrom(condition("O")); return f~code f~message "(line" f~line")"
refusal: procedure; use arg text; signal on syntax name norefusal; m=.AsmMachines~build("ibm-cl",oneEach(text)); return "accepted"
norefusal: f=faultFrom(condition("O")); return f~code f~message
refusal3: procedure; use arg text; signal on syntax name norefusal3; m=.AsmMachines~build("ibm-rpg",text); return "accepted"
norefusal3: f=faultFrom(condition("O")); return f~code f~message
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
