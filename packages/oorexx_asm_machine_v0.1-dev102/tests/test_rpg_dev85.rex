/* test_rpg_dev85.rex - conditional compilation, INZ for an array, EVALR: ILE RPG.
 * Architecture: Tom Dyer.  Code: Claude (Sonnet 5.6).
 * Source: IBM i ILE RPG Reference.  test28, 232, 368, 384, 40 and 130 of OpenRPG hold IBM i's own output (tests/witness/openrpg.rex). */
.local~passed=0; .local~failed=0; nl="0A"x
head="PGM"nl"CALL SHOW"nl"ENDPGM"nl"/* CRTBNDRPG: SHOW */"nl"**free"nl
lr="*inlr = *on;"nl
call is "/IF /ELSEIF /ELSE /DEFINE /UNDEFINE",out(head||"/define YES"nl"/if defined(NOPE)"nl"dsply 'a';"nl"/elseif not defined(NOPE)"nl"dsply 'b';"nl"/else"nl"dsply 'c';"nl"/endif"nl"/undefine yes"nl"/if defined(YES)"nl"dsply 'd';"nl"/else"nl"dsply 'e';"nl"/endif"nl||lr),"DSPLY  b|DSPLY  e"
call is "a block inside one that is not compiled",out(head||"/if defined(NOPE)"nl"/define X"nl"/if not defined(X)"nl"dsply 'a';"nl"/else"nl"dsply 'b';"nl"/endif"nl"/endif"nl"/if defined(X)"nl"dsply 'c';"nl"/endif"nl"dsply 'd';"nl||lr),"DSPLY  d"
call is "/EOF",out(head||"dsply 'a';"nl||lr"/eof"nl"this is no RPG"nl),"DSPLY  a"
call is "/IF without /ENDIF",refusal(head||"/if defined(X)"nl||lr)~word(1),"BAD_DIRECTIVE"
call is "/ENDIF without /IF",refusal(head||"/endif"nl||lr)~word(1),"BAD_DIRECTIVE"
call is "another condition",refusal(head||"/if defined(X) and defined(Y)"nl"/endif"nl||lr)~word(1),"NOT_MODELLED"
call is "a name of the compiler",refusal(head||"/if defined(*ILERPG)"nl"/endif"nl||lr)~word(1),"NOT_MODELLED"
call is "INZ for arrays",out(head||"dcl-s n int(10) dim(3) inz(7);"nl"dcl-s c char(3) dim(2) inz('X');"nl"dcl-s p packed(5:2) dim(2) inz(1.5);"nl"dsply (%char(n(1) + n(3)));"nl"dsply ('[' + c(1) + c(2) + ']');"nl"dsply (%char(p(1) + p(2)));"nl||lr),"DSPLY  14|DSPLY  [X  X  ]|DSPLY  3.00"
call is "INZ for an array of varying length (since dev98)",refusal(head||"dcl-s v varchar(3) dim(2) inz('x');"nl||lr)~word(1),"accepted"
call is "EVALR",out(head||"dcl-s m char(6);"nl"dcl-s s char(3);"nl"dcl-s w char(8) inz('ab');"nl"evalr m = 'HI';"nl"dsply ('[' + m + ']');"nl"evalr s = 'abcdef';"nl"dsply ('[' + s + ']');"nl"evalr m = %trim(w);"nl"dsply ('[' + m + ']');"nl"evalr m = '';"nl"dsply ('[' + m + ']');"nl"evalr s = %trim('  abcd ');"nl"dsply ('[' + s + ']');"nl||lr),"DSPLY  [    HI]|DSPLY  [def]|DSPLY  [    ab]|DSPLY  [      ]|DSPLY  [bcd]"
call is "EVALR into a number",refusal(head||"dcl-s n int(10);"nl"evalr n = 1;"nl||lr)~word(1),"NOT_MODELLED"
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
