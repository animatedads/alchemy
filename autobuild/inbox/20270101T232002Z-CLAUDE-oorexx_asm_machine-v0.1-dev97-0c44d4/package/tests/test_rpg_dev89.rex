/* Since dev89: %LEFT, %RIGHT, %XLATE, %CHECK and %CHECKR with a start, %DEC of a number alone. */
nl="0A"x; passed=0; failed=0
d="**FREE"nl"DCL-S s VARCHAR(20) INZ('Hello World');"nl"DCL-S n INT(10);"nl"DCL-S k INT(10);"nl"DCL-S p PACKED(7:2) INZ(3.5);"nl
call is "%LEFT",run("DSPLY %LEFT(s:5);"),"Hello|"
call is "%RIGHT",run("DSPLY %RIGHT(s:5);"),"World|"
call is "%LEFT of nothing",run("DSPLY ('['+%LEFT(s:0)+']');"),"[]|"
call is "%RIGHT of nothing",run("DSPLY ('['+%RIGHT(s:0)+']');"),"[]|"
call is "%LEFT past the end is status 100",run("k=12;"nl"DSPLY %LEFT(s:k);"),"MESSAGE"
call is "%XLATE",run("DSPLY %XLATE('elo':'ELO':s);"),"HELLO WOrLd|"
call is "%XLATE from a place",run("DSPLY %XLATE('l':'L':s:4);"),"HelLo WorLd|"
call is "%XLATE, a character with no partner stays",run("DSPLY %XLATE('He':'h':s);"),"hello World|"
call is "%CHECK with a start",run("n=%CHECK('lo':s:3);"nl"DSPLY %CHAR(n);"),"6|"
call is "%CHECK with a start finds none",run("n=%CHECK('lo':'Hello':3);"nl"DSPLY %CHAR(n);"),"0|"
call is "%CHECKR with a start",run("n=%CHECKR('lo':s:5);"nl"DSPLY %CHAR(n);"),"2|"
call is "%CHECK from outside is status 100",run("k=0;"nl"n=%CHECK('l':s:k);"),"MESSAGE"
call is "%DEC of a number",run("DSPLY %CHAR(%DEC(p)*2);"),"7.00|"
say passed "passed," failed "failed"; exit failed>0
is: parse arg what,got,want; if got==want then passed=passed+1; else do; failed=failed+1; say "FAILED" what; say "   got " got; say "   want" want; end; return
run: procedure expose nl d
  parse arg body
  signal on syntax name off
  m=.AsmMachines~build("ibm-rpgle",d||body||nl"*INLR=*ON;"nl); m~run(60000)
  if m~fault\==.nil then return m~fault~code
  o=""; do l over m~environment~output~makearray(nl); if l~left(7)=="DSPLY  " then o=o||l~substr(8)~strip("T")"|"; end; return o
off:
  f=faultFrom(condition("O")); return f~code":" f~message
::requires "AsmMachines.cls"
