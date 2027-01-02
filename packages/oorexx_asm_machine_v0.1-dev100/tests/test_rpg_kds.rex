/* test_rpg_kds.rex - %KDS: the subfields of a data structure as the key of a keyed operation, ILE RPG free form.
 * Architecture: Tom Dyer.  Code: Claude (Sonnet 5.6).
 * Source: IBM i 7.4, ILE RPG Reference, %KDS(data-structure-name{:num-keys}): the parts of the key are the subfields in turn; num-keys
 * says how many of them.  https://www.ibm.com/docs/en/ssw_ibm_i_74/rzasd/bbkds.htm */
.local~passed=0; .local~failed=0; nl="0A"x
head="PGM"nl"CALL FILL"nl"CALL LIST"nl"ENDPGM"nl"/* CRTPF: STOCK */"nl"     A                                      UNIQUE"nl"     A          R STOCKR"nl"     A            WH             3A"nl"     A            ITEM           8A"nl"     A            ONHAND         5P 0"nl"     A          K WH"nl"     A          K ITEM"nl||,
 "/* CRTBNDRPG: FILL */"nl"**free"nl"dcl-f STOCK usage(*output);"nl"WH = 'GLA'; ITEM = 'BOLT'; ONHAND = 12; write STOCKR;"nl"WH = 'GLA'; ITEM = 'WIDGET'; ONHAND = 4; write STOCKR;"nl"*inlr = *on;"nl||,
 "/* CRTBNDRPG: LIST */"nl"**free"nl
upd="dcl-f STOCK disk(*ext) usage(*update:*delete:*output) keyed;"nl
lr="*inlr = *on;"nl
k="dcl-f STOCK disk(*ext) usage(*update:*delete:*output) keyed;"nl"dcl-ds k qualified;"nl"wh char(3);"nl"item char(10);"nl"end-ds;"nl
call is "CHAIN with the whole key, and with a part of it",out(head||k||"k.wh = 'GLA'; k.item = 'WIDGET'; chain %kds(k) STOCK; if %found; dsply %char(ONHAND); endif; chain %kds(k : 1) STOCK; dsply ITEM;"nl||lr),"DSPLY  4|DSPLY  BOLT"
call is "SETLL, READE and SETGT",out(head||k||"k.wh = 'GLA'; setll %kds(k : 1) STOCK; reade %kds(k : 1) STOCK; dow not %eof(STOCK); dsply ITEM; reade %kds(k : 1) STOCK; enddo; setgt %kds(k : 1) STOCK; read STOCK; if %eof(STOCK); dsply 'end'; else; dsply WH; endif;"nl||lr),"DSPLY  BOLT|DSPLY  WIDGET|DSPLY  end"
call is "DELETE",out(head||k||"k.wh = 'GLA'; k.item = 'BOLT'; delete %kds(k) STOCK; chain %kds(k) STOCK; if not %found; dsply 'gone'; endif;"nl||lr),"DSPLY  gone"
call is "a structure that is not there",refusal(head||k||"chain %kds(nothere) STOCK;"nl||lr)~subword(1,1),"UNDEFINED_LABEL"
call is "more keys than subfields",refusal(head||k||"chain %kds(k : 3) STOCK;"nl||lr)~subword(1,1),"BAD_OPERAND"
call is "a number of keys that is a variable is not modelled",refusal(head||k||"dcl-s n int(10);"nl"n = 1; chain %kds(k : n) STOCK;"nl||lr)~subword(1,1),"NOT_MODELLED"
call is "a subfield of the wrong type for its key",refusal(head||"dcl-f STOCK keyed;"nl"dcl-ds b qualified;"nl"wh packed(3:0);"nl"end-ds;"nl"chain %kds(b) STOCK;"nl||lr)~subword(1,1),"BAD_OPERAND"
say .passed "passed," .failed "failed"
exit .failed>0
is: procedure; use arg what,got,want; if got==want then do; .local~passed=.passed+1; return; end; .local~failed=.failed+1; say "FAILED" what; say "   got " got; say "   want" want; return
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
