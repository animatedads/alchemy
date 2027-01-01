/* test_rpg_tlookup.rex - %TLOOKUP, %TLOOKUPLT, %TLOOKUPLE, %TLOOKUPGT and %TLOOKUPGE, and tables (arrays whose names begin with TAB) in ILE RPG.
 * Architecture: Tom Dyer.  Code: Claude (Sonnet 5.6).
 * Source: IBM i 7.2, ILE RPG Reference, "%TLOOKUPxx (Look Up a Table Element)"
 * https://www.ibm.com/support/knowledgecenter/en/ssw_ibm_i_72/rzasd/bbtloo.htm  and "Table Names", "Array Names" of 7.1; which of several
 * equal elements is taken and which side is nearest: "%LOOKUPxx" of 7.4, https://www.ibm.com/docs/ssw_ibm_i_74/rzasd/bbloo.htm */
.local~passed=0; .local~failed=0; nl="0A"x
decl="**free"nl"dcl-s tabUp char(3) dim(5) ascend ctdata;"nl"dcl-s tabUpNo packed(3:0) dim(5) ctdata;"nl"dcl-s tabDown packed(3:0) dim(5) descend ctdata;"nl"dcl-s tabTwice packed(3:0) dim(4) ascend ctdata;"nl"dcl-s tabMark char(1) dim(4) ctdata;"nl"dcl-s x char(3);"nl
data="**CTDATA tabUp"nl"BBB"nl"DDD"nl"FFF"nl"HHH"nl"JJJ"nl"**CTDATA tabUpNo"nl"010"nl"020"nl"030"nl"040"nl"050"nl"**CTDATA tabDown"nl"090"nl"070"nl"050"nl"030"nl"010"nl"**CTDATA tabTwice"nl"010"nl"020"nl"020"nl"030"nl"**CTDATA tabMark"nl"a"nl"b"nl"c"nl"d"nl
end="*inlr = *on;"nl||data
call is "a table stands at its first element before anything is looked up",run(decl"dsply tabUp; dsply %char(tabUpNo);"nl||end),"BBB|10"
call is "an exact match, and the other table stands at the same place",run(decl"if %tlookup('FFF' : tabUp : tabUpNo); dsply tabUp; dsply %char(tabUpNo); endif;"nl||end),"FFF|30"
call is "no match: false, and both tables keep their places",run(decl"if %tlookup('FFF' : tabUp : tabUpNo); endif;"nl"if not %tlookup('GGG' : tabUp : tabUpNo); dsply tabUp; dsply %char(tabUpNo); endif;"nl||end),"FFF|30"
call is "ascending: LT, LE, GT, GE of a value between two elements",run(decl"if %tlookuplt('EEE':tabUp); dsply tabUp; endif; if %tlookuple('EEE':tabUp); dsply tabUp; endif; if %tlookupgt('EEE':tabUp); dsply tabUp; endif; if %tlookupge('EEE':tabUp); dsply tabUp; endif;"nl||end),"DDD|DDD|FFF|FFF"
call is "ascending: LT, LE, GT, GE of an element",run(decl"if %tlookuplt('FFF':tabUp); dsply tabUp; endif; if %tlookuple('FFF':tabUp); dsply tabUp; endif; if %tlookupgt('FFF':tabUp); dsply tabUp; endif; if %tlookupge('FFF':tabUp); dsply tabUp; endif;"nl||end),"DDD|FFF|HHH|FFF"
call is "descending: LT, LE, GT, GE of a value between two elements",run(decl"if %tlookuplt(60:tabDown); dsply %char(tabDown); endif; if %tlookuple(60:tabDown); dsply %char(tabDown); endif; if %tlookupgt(60:tabDown); dsply %char(tabDown); endif; if %tlookupge(60:tabDown); dsply %char(tabDown); endif;"nl||end),"50|50|70|70"
call is "beyond the ends: none",run(decl"if %tlookuplt('BBB':tabUp); dsply 'lt'; endif; if %tlookupgt('JJJ':tabUp); dsply 'gt'; endif; dsply tabUp;"nl||end),"BBB"
call is "equal elements: the first of them (the other table shows which)",run(decl"if %tlookup(20:tabTwice:tabMark); dsply tabMark; endif; if %tlookupge(15:tabTwice:tabMark); dsply tabMark; endif; if %tlookuple(25:tabTwice:tabMark); dsply tabMark; endif; if %tlookuplt(30:tabTwice:tabMark); dsply tabMark; endif;"nl||end),"b|b|c|c"
call is "a shorter value is compared with blanks behind it; the result is an indicator",run(decl"dcl-s f ind;"nl"x = 'HH'; f = %tlookup(%trim(x) + 'H' : tabUp); dsply f; f = %tlookup('B' : tabUp); dsply f;"nl||end),"1|0"
call is "assignment to a table name changes the current element only",run(decl"if %tlookup('DDD' : tabUp); tabUp = 'DXD'; endif; if %tlookup('DXD':tabUp); dsply tabUp; endif; if %tlookup('BBB':tabUp); dsply tabUp; endif;"nl||end),"DXD|BBB"
call is "%ELEM of a table",run(decl"dsply %char(%elem(tabUp));"nl||end),"5"
call is "%TLOOKUP of an array that is no table",refusal("**free"nl"dcl-s codes char(3) dim(3);"nl"if %tlookup('LAX':codes); endif;"nl"*inlr = *on;"nl),"BAD_OPERAND"
call is "%LOOKUP of a table",refusal(decl"dsply %char(%lookup('BBB':tabUp));"nl||end),"BAD_OPERAND"
call is "a table has no index",refusal(decl"dsply tabUp(2);"nl||end),"BAD_OPERAND"
call is "%TLOOKUPLT of a table with no order",refusal(decl"if %tlookuplt('b':tabMark); endif;"nl||end),"BAD_OPERAND"
call is "another table with fewer elements is not modelled",refusal(decl"if %tlookup('BBB':tabUp:tabMark); endif;"nl||end),"NOT_MODELLED"
say .passed "passed," .failed "failed"
exit .failed>0
is: procedure; use arg what,got,want; if got==want then do; .local~passed=.passed+1; return; end; .local~failed=.failed+1; say "FAILED" what; say "   got " got; say "   want" want; return
run: procedure; use arg text; signal on syntax name no; m=.AsmMachines~build("ibm-rpgle",oneEach(text)); m~run(200000); if m~fault\==.nil then return m~fault~code m~fault~message; t=""; do l over m~environment~output~makearray; t=t"|"l~strip("T")~changestr("DSPLY  ",""); end; return t~substr(2)
no: f=faultFrom(condition("O")); return "refused" f~code f~message "(line" f~line")"
refusal: procedure; use arg text; signal on syntax name no2; m=.AsmMachines~build("ibm-rpgle",oneEach(text)); return "accepted"
no2: return faultFrom(condition("O"))~code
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
