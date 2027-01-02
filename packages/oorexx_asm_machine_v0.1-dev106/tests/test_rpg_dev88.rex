/* Since dev88: /COPY and /INCLUDE of copy members that stand behind the source. */
nl="0A"x; passed=0; failed=0
mem="**FREE"nl"DCL-S n INT(10) INZ(5);"nl
fm="**FREE"nl
end_="*INLR=*ON;"nl
call is "a member, named as /COPY writes it",run(fm"/COPY QRPGLESRC,DEFS"nl"DSPLY %CHAR(n);"nl||end_||"/* RPGCOPY: QRPGLESRC,DEFS */"nl||mem),"5|"
call is "/INCLUDE, and a member that copies another",run(fm"/INCLUDE outer"nl"DSPLY %CHAR(n);"nl||end_||"/* RPGCOPY: outer */"nl"**FREE"nl"/COPY inner"nl||"/* RPGCOPY: inner */"nl||mem),"5|"
call is "/EOF ends the member only",run(fm"/COPY m"nl"DSPLY 'after';"nl||end_||"/* RPGCOPY: m */"nl"**FREE"nl"DSPLY 'in';"nl"/EOF"nl"DSPLY 'no';"nl),"in|after|"
call is "a member that is not compiled is not looked for",run(fm"/IF DEFINED(X)"nl"/COPY nowhere"nl"/ENDIF"nl"DSPLY 'ok';"nl||end_),"ok|"
call is "a /DEFINE of a member holds behind it",run(fm"/COPY d"nl"/IF DEFINED(Y)"nl"DSPLY 'y';"nl"/ENDIF"nl||end_||"/* RPGCOPY: d */"nl"**FREE"nl"/DEFINE Y"nl),"y|"
call is "a member that is not there",run(fm"/COPY nowhere"nl||end_),"OBJECT_NOT_FOUND"
call is "a member that includes itself",run(fm"/COPY m"nl||end_||"/* RPGCOPY: m */"nl"**FREE"nl"/COPY m"nl),"BAD_DIRECTIVE"
call is "/IF left open in a member",run(fm"/COPY m"nl||end_||"/* RPGCOPY: m */"nl"**FREE"nl"/IF DEFINED(X)"nl),"BAD_DIRECTIVE"
call is "a fully free member inside fixed form",run("      /COPY m"nl"      /FREE"nl"        DSPLY %CHAR(n);"nl"        *INLR=*ON;"nl"      /END-FREE"nl"/* RPGCOPY: m */"nl||mem),"5|"
say passed "passed," failed "failed"; exit failed>0
is: parse arg what,got,want; if got==want then passed=passed+1; else do; failed=failed+1; say "FAILED" what; say "   got " got; say "   want" want; end; return
run: procedure expose nl
  parse arg source
  signal on syntax name off
  m=.AsmMachines~build("ibm-rpgle",source); m~run(60000)
  if m~fault\==.nil then return m~fault~code
  o=""; do l over m~environment~output~makearray(nl); if l~left(7)=="DSPLY  " then o=o||l~substr(8)~strip"|"; end; return o
off:
  f=faultFrom(condition("O")); return f~code
::requires "AsmMachines.cls"
