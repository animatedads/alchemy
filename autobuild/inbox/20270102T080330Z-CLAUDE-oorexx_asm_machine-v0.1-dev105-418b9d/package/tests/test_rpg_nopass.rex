/* test_rpg_nopass.rex - a program prototype with OPTIONS(*NOPASS): the call leaves trailing parameters out, ILE RPG free form.
 * Architecture: Tom Dyer.  Code: Claude (Sonnet 5.6).
 * Source: IBM i ILE RPG Reference, OPTIONS(*NOPASS): a parameter with it can be left out, and every parameter behind it has it too. */
.local~passed=0; .local~failed=0; nl="0A"x
head="PGM"nl"CALL CALLER"nl"ENDPGM"nl
show="/* CRTBNDRPG: SHOW */"nl"**free"nl"dcl-pi *n;"nl"a char(3);"nl"b char(3) options(*nopass);"nl"c char(3) options(*nopass);"nl"end-pi;"nl"if %parms() >= 3; dsply (a + b + c); elseif %parms() = 2; dsply (a + b); else; dsply a; endif;"nl"*inlr = *on;"nl
main="/* CRTBNDRPG: CALLER */"nl"**free"nl"dcl-pr show extpgm('SHOW');"nl"a char(3) const;"nl"b char(3) const options(*nopass);"nl"c char(3) const options(*nopass);"nl"end-pr;"nl
lr="*inlr = *on;"nl
call is "one, two and three parameters",out(head||show||main||"show('abc'); show('abc' : 'def'); show('abc' : 'def' : 'ghi');"nl||lr),"DSPLY  abc|DSPLY  abcdef|DSPLY  abcdefghi"
call is "too few",refusal(head||show||main||"show();"nl||lr)~subword(1,1),"BAD_OPERAND"
call is "a parameter without *NOPASS behind one with it",refusal(head||show||"/* CRTBNDRPG: CALLER */"nl"**free"nl"dcl-pr show extpgm('SHOW');"nl"a char(3) const options(*nopass);"nl"b char(3) const;"nl"end-pr;"nl"show('abc' : 'def');"nl||lr)~subword(1,1),"BAD_OPERAND"
call is "another option is refused by name",refusal(head||show||"/* CRTBNDRPG: CALLER */"nl"**free"nl"dcl-pr show extpgm('SHOW');"nl"a char(3) const options(*string);"nl"end-pr;"nl"show('abc');"nl||lr)~subword(1,1),"NOT_MODELLED"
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
