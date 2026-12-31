/* test_rpg_rename.rex - RENAME of the record format of an externally described disk file, ILE RPG, free and fixed form.
 * Architecture: Tom Dyer.  Code: Claude (Sonnet 5.6).
 * Source: IBM i 7.1, ILE RPG Reference, RENAME(Ext_format:Int_format): the external name of the format is replaced by the other name in
 * the program.  https://www.ibm.com/support/knowledgecenter/en/ssw_ibm_i_71/rzasd/sc092508481.htm */
.local~passed=0; .local~failed=0; nl="0A"x
head="PGM"nl"CALL FILL"nl"CALL LIST"nl"ENDPGM"nl"/* CRTPF: STOCK */"nl"     A                                      UNIQUE"nl"     A          R STOCKR"nl"     A            WH             3A"nl"     A            ITEM           8A"nl"     A            ONHAND         5P 0"nl"     A          K WH"nl"     A          K ITEM"nl||,
 "/* CRTBNDRPG: FILL */"nl"**free"nl"dcl-f STOCK usage(*output);"nl"WH = 'GLA'; ITEM = 'BOLT'; ONHAND = 12; write STOCKR;"nl"WH = 'GLA'; ITEM = 'WIDGET'; ONHAND = 4; write STOCKR;"nl"*inlr = *on;"nl||,
 "/* CRTBNDRPG: LIST */"nl"**free"nl
upd="dcl-f STOCK disk(*ext) usage(*update:*delete:*output) keyed;"nl
lr="*inlr = *on;"nl
two="dcl-f STOCK disk(*ext) usage(*update:*delete:*output) keyed rename(STOCKR:STK);"nl
call is "WRITE, CHAIN, UPDATE, SETLL, READ and DELETE through the new name",out(head||two||"WH = 'PAI'; ITEM = 'NUT'; ONHAND = 7; write STK; chain ('PAI':'NUT') STK; if %found; ONHAND = 8; update STK; endif; chain ('PAI':'NUT') STOCK; dsply %char(ONHAND); setll ('PAI':'NUT') STK; read STK; if not %eof; dsply ITEM; endif; delete STK; chain ('PAI':'NUT') STK; if not %found; dsply 'gone'; endif;"nl||lr),"DSPLY  8|DSPLY  NUT|DSPLY  gone"
call is "%EOF of the file after READ of the new name",out(head||two||"setll *start STOCK; dow not %eof(STOCK); read STK; if not %eof(STOCK); dsply ITEM; endif; enddo;"nl||lr),"DSPLY  BOLT|DSPLY  WIDGET"
call is "the old name is no longer there",refusal(head||two||"read STOCKR;"nl||lr)~subword(1,1),"UNDEFINED_LABEL"
call is "RENAME of a format that the file has not",refusal(head||"dcl-f STOCK keyed rename(OTHER:STK);"nl||lr)~subword(1,1),"BAD_OPERAND"
call is "a new name that is the name of the file",refusal(head||"dcl-f STOCK keyed rename(STOCKR:STOCK);"nl||lr)~subword(1,1),"LABEL_TWICE"
call is "fixed form",out(head~left(head~length-7)||"     FSTOCK     UF   E           K DISK    RENAME(STOCKR:STK)"nl||c("'GLA'","CHAIN","STK")||c("ITEM","DSPLY","")||e("EVAL","*INLR = *ON")),"DSPLY  BOLT"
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
