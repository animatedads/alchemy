/* test_rpg_dev86.rex - %SUBST as an assignment target, RESET, *ON for an indicator subfield: ILE RPG.
 * Architecture: Tom Dyer.  Code: Claude (Sonnet 5.6).
 * Source: IBM i ILE RPG Reference.  test131, 344, 347, 379 and 380 of OpenRPG hold IBM i's own output (tests/witness/openrpg.rex). */
.local~passed=0; .local~failed=0; nl="0A"x
head="PGM"nl"CALL SHOW"nl"ENDPGM"nl"/* CRTBNDRPG: SHOW */"nl"**free"nl
lr="*inlr = *on;"nl
d="dcl-s s char(10) inz('abcdefghij');"nl"dcl-s v varchar(10) inz('hello');"nl"dcl-s a char(5) dim(2) inz('xxxxx');"nl"dcl-s i int(10) inz(2);"nl
b="dsply ('[' + s + ']');"nl
call is "a part of a field, padded and cut",out(head||d||"%subst(s : 2 : 3) = 'Q';"nl"%subst(s : 8 : 2) = 'LONG';"nl"%subst(s : i + 3) = '12';"nl||b||lr),"DSPLY  [aQ  12    ]"
call is "variable places",out(head||d||"%subst(s : i : i) = 'XY';"nl||b||lr),"DSPLY  [aXYdefghij]"
call is "varying and element",out(head||d||"%subst(v : 2 : 2) = 'EE';"nl"%subst(a(i) : 1 : 2) = 'Z';"nl"dsply ('[' + v + '][' + a(1) + a(2) + ']');"nl||lr),"DSPLY  [hEElo][xxxxxZ xxx]"
call is "past the end of the field",refusal(head||d||"%subst(s : 9 : 3) = 'x';"nl||lr)~word(1),"OUTSIDE_ARRAY"
call is "past what a varying field holds, when it runs",out(head||d||"%subst(v : i * 3 : 1) = 'x';"nl||lr)~pos("RPG9001")>0,1
call is "+= on %SUBST",refusal(head||d||"%subst(s : 1 : 1) += 'x';"nl||lr)~word(1),"NOT_MODELLED"
r="dcl-s n int(10);"nl"dcl-s m int(10) inz(5);"nl"dcl-s t char(3) inz('abc');"nl"dcl-s x packed(3) dim(3) inz(4);"nl
call is "RESET",out(head||r||"n = 7; m = 9; t = 'z'; x(2) = 1;"nl"reset n;"nl"reset m;"nl"reset t;"nl"reset x;"nl"dsply (%char(n) + ' ' + %char(m) + ' ' + t + ' ' + %char(x(2)));"nl||lr),"DSPLY  0 5 abc 4"
call is "RESET with *INZSR: the value behind it (refused before dev97)",out(head||r||"m = 9;"nl"reset m;"nl"dsply %char(m);"nl||lr"begsr *inzsr;"nl"m = 1;"nl"endsr;"nl),"DSPLY  1"
call is "RESET of an element",refusal(head||r||"reset x(2);"nl||lr)~word(1),"NOT_MODELLED"
call is "*ON in a subfield",out(head||"dcl-ds g qualified;"nl"f ind inz(*on);"nl"end-ds;"nl"if g.f;"nl"dsply 'on';"nl"endif;"nl||lr),"DSPLY  on"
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
