/* test_readpe.rex - READPE: the record before, if its key is the one asked for.  ILE RPG in free and fixed form.
 * (RPG III writes REDPE: tests/test_rpg.rex.)  Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 * Source: IBM i 7.2, ILE RPG Reference, READPE (Read Prior Equal): the search argument is compared with the key of the record before;
 * if they are not equal, %EOF is on and no record is read. */
.local~passed=0; .local~failed=0; nl="0A"x
head="PGM"nl"CALL FILL"nl"CALL LIST"nl"ENDPGM"nl"/* CRTPF: STOCK */"nl"     A          R STOCKR"nl"     A            WH             3A"nl"     A            ITEM           8A"nl"     A            ONHAND         5P 0"nl"     A          K WH"nl"     A          K ITEM"nl||,
 "/* CRTBNDRPG: FILL */"nl"**free"nl"dcl-f STOCK usage(*output);"nl"WH = 'GLA'; ITEM = 'BOLT'; ONHAND = 12; write STOCKR;"nl"WH = 'GLA'; ITEM = 'WIDGET'; ONHAND = 4; write STOCKR;"nl"WH = 'EDI'; ITEM = 'NUT'; ONHAND = 7; write STOCKR;"nl"*inlr = *on;"nl||,
 "/* CRTBNDRPG: LIST */"nl"**free"nl
upd="dcl-f STOCK disk(*ext) usage(*update:*delete) keyed;"nl"dcl-s w char(3) inz('GLA');"nl"dcl-s i char(8) inz('WIDGET');"nl
inp="dcl-f STOCK keyed;"nl"dcl-s w char(3) inz('GLA');"nl"dcl-s i char(8) inz('WIDGET');"nl
lr="*inlr = *on;"nl
call is "SETGT and READPE with one key of two: a part of the file, backwards",out(head||inp"setgt w STOCK;"nl"readpe w STOCK;"nl"dow not %eof(STOCK);"nl"  dsply ITEM;"nl"  readpe w STOCK;"nl"enddo;"nl||lr),"DSPLY  WIDGET|DSPLY  BOLT"
call is "READPE with a list of keys: the one record, and then the end",out(head||inp"setgt (w:i) STOCK; readpe (w:i) STOCK; dsply ONHAND; readpe (w:i) STOCK; if %eof; dsply 'end'; endif;"nl||lr),"DSPLY      4|DSPLY  end"
call is "the record before has another key: %EOF, no record is read, and the place stays",out(head||inp"setll w STOCK; ITEM = 'none'; readpe w STOCK; if %eof(STOCK); dsply ITEM; endif; read STOCK; dsply ITEM;"nl||lr),"DSPLY  none|DSPLY  BOLT"
call is "at the beginning of the file: %EOF",out(head||inp"setll *loval STOCK; readpe w STOCK; if %eof(); dsply 'top'; endif;"nl||lr),"DSPLY  top"
call is "READPE(N): the record is read and not locked",out(head||upd"setgt w STOCK; readpe(n) w STOCK; dsply ITEM;"nl||lr),"DSPLY  WIDGET"
call is "an UPDATE behind READPE(N) is the error of an update without a record",out(head||upd"setgt w STOCK; readpe(n) w STOCK; update STOCKR;"nl||lr)~subword(1,6),"MESSAGE sends the escape message RPG9001:"
call is "READPE, then UPDATE of that record",out(head||upd"setgt w STOCK; readpe w STOCK; ONHAND = 9; update STOCKR; chain (w:i) STOCK; dsply ONHAND;"nl||lr),"DSPLY      9"
call is "fixed form, with the indicator for the end in 75 and 76",out(head~left(head~length-7)||"     FSTOCK     IF   E           K DISK"nl"     D W               S              3A   INZ('GLA')"nl||c("W","SETGT","STOCK")||c("W","READPE","STOCK","","    90")||c("*IN90","DOWEQ","'0'")||c("ITEM","DSPLY","")||c("W","READPE","STOCK","","    90")||c("","ENDDO","")||c("","SETON","","","LR")),"DSPLY  WIDGET|DSPLY  BOLT"
call is "READPE without a key is refused",refusal(head||inp"readpe STOCK;"nl||lr)~subword(1,5),"BAD_OPERAND READPE needs a key"
call is "READPE on a file that is not read by key is refused",refusal(head||"dcl-f STOCK;"nl"dcl-s w char(3);"nl"readpe w STOCK;"nl||lr)~subword(1,4),"BAD_OPERAND READPE on STOCK,"
/* dev66: READE and READPE with no search argument.  Source: IBM i 7.3, ILE RPG Reference, READE: "*KEY or (in traditional syntax only)
 * no value": the next record is read if its whole key is equal to that of the current record.  The file BINS has one key field, and
 * three records with the same key. */
head2="PGM"nl"CALL FILL"nl"CALL LIST"nl"ENDPGM"nl"/* CRTPF: BINS */"nl"     A          R BINR"nl"     A            WH             3A"nl"     A            ITEM           8A"nl"     A          K WH"nl||,
 "/* CRTBNDRPG: FILL */"nl"**free"nl"dcl-f BINS usage(*output);"nl"WH = 'GLA'; ITEM = 'BOLT'; write BINR;"nl"WH = 'GLA'; ITEM = 'WIDGET'; write BINR;"nl"WH = 'EDI'; ITEM = 'NUT'; write BINR;"nl"WH = 'GLA'; ITEM = 'CLAMP'; write BINR;"nl"*inlr = *on;"nl||,
 "/* CRTBNDRPG: LIST */"nl"**free"nl
bin="dcl-f BINS keyed;"nl
call is "READE *KEY: the records with the key of the one that CHAIN read",out(head2||bin"chain 'GLA' BINS; dow not %eof(BINS); dsply ITEM; reade *key BINS; enddo;"nl||lr),"DSPLY  BOLT|DSPLY  WIDGET|DSPLY  CLAMP"
call is "READE *KEY when the next record has another key: the end, and no record",out(head2||bin"chain 'EDI' BINS; reade *KEY BINS; if %eof; dsply 'end'; endif; dsply ITEM;"nl||lr),"DSPLY  end|DSPLY  NUT"
call is "READPE *KEY goes back over the same key, stops before another one, and the place stays",out(head2||bin"chain 'GLA' BINS; reade *key BINS; reade *key BINS; dsply ITEM; readpe *key BINS; dsply ITEM; readpe *key BINS; dsply ITEM; readpe *key BINS; if %eof; dsply 'end'; endif; reade *key BINS; dsply ITEM;"nl||lr),"DSPLY  CLAMP|DSPLY  WIDGET|DSPLY  BOLT|DSPLY  end|DSPLY  WIDGET"
call is "READE *KEY in a file that was just opened: no current record, so the end",out(head2||bin"reade *key BINS; if %eof; dsply 'end'; endif;"nl||lr),"DSPLY  end"
call is "READPE *KEY behind SETGT finds no record, as IBM's book warns",out(head2||bin"setgt 'EDI' BINS; readpe *key BINS; if %eof; dsply 'end'; endif;"nl||lr),"DSPLY  end"
call is "READE(N) *KEY",out(head2||"dcl-f BINS usage(*update) keyed;"nl"chain 'GLA' BINS; reade(n) *key BINS; dsply ITEM;"nl||lr),"DSPLY  WIDGET"
call is "fixed form: factor 1 is blank",out(head2~left(head2~length-7)||"     FBINS      IF   E           K DISK"nl||c("'GLA'","CHAIN","BINS","","90")||c("","READE","BINS","","    91")||c("*IN91","DOWEQ","'0'")||c("ITEM","DSPLY","")||c("","READE","BINS","","    91")||c("","ENDDO","")||c("","READPE","BINS","","    91")||c("ITEM","DSPLY","")||c("","SETON","","","LR")),"DSPLY  WIDGET|DSPLY  CLAMP|DSPLY  WIDGET"
call is "free form still needs a search argument or *KEY",refusal(head2||bin"reade BINS;"nl||lr)~subword(1,5),"BAD_OPERAND READE needs a key"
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
