/* test_rpg_error.rex - the operation extender E on the operations of a disk file, with %ERROR and %STATUS.  ILE RPG, free and fixed form.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 * Source: IBM i 7.3, ILE RPG Reference: %ERROR "returns '1' if the most recent operation with extender 'E' specified resulted in an
 * error condition"; the operation sets it and %STATUS to no error when it begins.  File status codes: 01021 a key that is there
 * already, 01211 the file is not open, 01221 an update with no record read before. */
.local~passed=0; .local~failed=0; nl="0A"x
head="PGM"nl"CALL FILL"nl"CALL LIST"nl"ENDPGM"nl"/* CRTPF: STOCK */"nl"     A                                      UNIQUE"nl"     A          R STOCKR"nl"     A            WH             3A"nl"     A            ITEM           8A"nl"     A            ONHAND         5P 0"nl"     A          K WH"nl"     A          K ITEM"nl||,
 "/* CRTBNDRPG: FILL */"nl"**free"nl"dcl-f STOCK usage(*output);"nl"WH = 'GLA'; ITEM = 'BOLT'; ONHAND = 12; write STOCKR;"nl"WH = 'GLA'; ITEM = 'WIDGET'; ONHAND = 4; write STOCKR;"nl"*inlr = *on;"nl||,
 "/* CRTBNDRPG: LIST */"nl"**free"nl
upd="dcl-f STOCK disk(*ext) usage(*update:*delete:*output) keyed;"nl
lr="*inlr = *on;"nl
call is "UPDATE(E) with no record read: %ERROR is on, %STATUS is 1221, and the program goes on",out(head||upd"update(e) STOCKR; if %error; dsply %char(%status); endif; dsply 'on';"nl||lr),"DSPLY  1221|DSPLY  on"
call is "without E the same is an escape message",out(head||upd"update STOCKR; dsply 'on';"nl||lr)~subword(1,6),"MESSAGE sends the escape message RPG9001:"
call is "WRITE(E) of a key that is in the file: 1021",out(head||upd"WH = 'GLA'; ITEM = 'BOLT'; write(e) STOCKR; if %error; dsply %char(%status); endif;"nl||lr),"DSPLY  1021"
call is "an operation with E that goes well sets %ERROR off and %STATUS to 0",out(head||upd"update(e) STOCKR; chain(e) ('GLA':'BOLT') STOCK; if not %error and %found(STOCK); dsply %char(%status); dsply ITEM; endif;"nl||lr),"DSPLY  0|DSPLY  BOLT"
call is "CHAIN(EN): both extenders",out(head||upd"chain(en) ('GLA':'WIDGET') STOCK; dsply ITEM; update(e) STOCKR; dsply %char(%status);"nl||lr),"DSPLY  WIDGET|DSPLY  1221"
call is "READ(E) of a file that is not open: 1211",out(head||"dcl-f STOCK keyed usropn;"nl"read(e) STOCK; if %error; dsply %char(%status); endif; open(e) STOCK; read(e) STOCK; dsply ITEM; dsply %char(%status);"nl||lr),"DSPLY  1211|DSPLY  BOLT|DSPLY  0"
call is "DELETE(E) with no record read",out(head||upd"delete(e) STOCKR; if %error; dsply %char(%status); endif;"nl||lr),"DSPLY  1221"
call is "an operation without E leaves %ERROR as it was",out(head||upd"update(e) STOCKR; chain ('GLA':'BOLT') STOCK; if %error; dsply 'still'; endif;"nl||lr),"DSPLY  still"
call is "fixed form: UPDATE(E), and %ERROR in an expression",out(head~left(head~length-7)||"     FSTOCK     UF   E           K DISK"nl||e("UPDATE(E)","STOCKR")||e("IF","%ERROR")||e("EVAL","*IN50 = *ON")||e("ENDIF","")||c("*IN50","DSPLY","")||c("","SETON","","","LR")),"DSPLY  1"
call is "SETLL(E) and SETGT(E) that go well, and READ after them (dev68)",out(head||upd"setll(e) ('GLA':'WIDGET') STOCK; if not %error; read STOCK; dsply ITEM; endif; setgt(e) ('GLA':'BOLT') STOCK; read STOCK; dsply ITEM; dsply %char(%status);"nl||lr),"DSPLY  WIDGET|DSPLY  WIDGET|DSPLY  0"
call is "SETLL(E) on a file that is not open: 1211, and the program goes on",out(head||"dcl-f STOCK keyed usropn;"nl"setll(e) ('GLA':'BOLT') STOCK; dsply %char(%status); setgt(e) ('GLA':'BOLT') STOCK; if %error; dsply 'gt'; endif;"nl||lr),"DSPLY  1211|DSPLY  gt"
call is "CLOSE(E) and OPEN(E): the file closed and opened again reads from its start",out(head||"dcl-f STOCK keyed usropn;"nl"open(e) STOCK; read STOCK; close(e) STOCK; dsply %char(%status); read(e) STOCK; dsply %char(%status); open(e) STOCK; read STOCK; dsply ITEM;"nl||lr),"DSPLY  0|DSPLY  1211|DSPLY  BOLT"
call is "E on an operation that is no file operation is refused by name",refusal(head||upd"dcl-s a char(3);"nl"clear(e) a;"nl||lr)~subword(1,1),"NOT_MODELLED"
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
