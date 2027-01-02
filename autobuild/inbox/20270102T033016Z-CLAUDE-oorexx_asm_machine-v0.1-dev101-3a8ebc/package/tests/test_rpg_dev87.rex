/* Since dev87: input format A, EXCEPT in free form, the zone special cases of & and -, indicators of READ. */
nl="0A"x; passed=0; failed=0
head="     FF         UF A F   10        DISK"nl
idl=   "     IF         AA  01    1 Z&"nl"     I                             A    1    1  CH"nl
idm=   "     IF         AB  02    1 Z-"nl"     I                             A    1    1  CH"nl
ido=   "     IF         AC  03"nl"     I                             A    1    1  CH"nl
recs=""; do k over .array~of("A","&","J","-","*","1"); recs=recs"       CH = '"k"';"nl"       EXCEPT;"nl; end
body="     DR                S              8A"nl||idl||idm||ido"      /free"nl||recs"      /end-free"nl,
  ||"     C                   EVAL      *IN01 = *OFF"nl"     C                   EVAL      *IN02 = *OFF"nl"     C                   EVAL      *IN03 = *OFF"nl,
  ||"     C                   READ      F"nl"     C                   DOW       NOT %EOF(F)"nl,
  ||"     C                   EVAL      R=CH+%CHAR(*IN01)+%CHAR(*IN02)+%CHAR(*IN03)"nl"     C     R             DSPLY"nl,
  ||"     C                   EVAL      *IN01 = *OFF"nl"     C                   EVAL      *IN02 = *OFF"nl"     C                   EVAL      *IN03 = *OFF"nl,
  ||"     C                   READ      F"nl"     C                   ENDDO"nl"     C                   RETURN"nl,
  ||"     OF         EADD"nl"     O                       CH                   1"nl
call is "zone tests with & and -",run(head||body),"A100|&100|J010|-010|*100|1001|"
blank=head||"     IF         AA  01    1 Z "nl"     I                             A    1    1  CH"nl"     C                   RETURN"nl
call is "a zone test with a blank is refused",run(blank),"NOT_MODELLED"
num=head||"     IF         AA  01"nl"     I                             A    1    5 0N"nl"     C                   RETURN"nl
call is "format A with decimal positions is refused",run(num),"BAD_OPERAND"
say passed "passed," failed "failed"; exit failed>0
is: parse arg what,got,want; if got==want then passed=passed+1; else do; failed=failed+1; say "FAILED" what; say "   got " got; say "   want" want; end; return
run: procedure expose nl
  parse arg source
  signal on syntax name off
  m=.AsmMachines~build("ibm-cl","PGM"nl"CRTPF QTEMP/F RCDLEN(10)"nl"CALL M"nl"ENDPGM"nl"/* CRTBNDRPG: M */"nl||source); m~run(60000)
  if m~fault\==.nil then do; f=m~fault; if f~code=="MESSAGE" then return f~message~word(5)~strip("T",":"); return f~code; end
  o=""; do l over m~environment~output~makearray(nl); if l~left(7)=="DSPLY  " then o=o||l~substr(8)~strip"|"; end; return o
off:
  f=faultFrom(condition("O")); return f~code
::requires "AsmMachines.cls"
