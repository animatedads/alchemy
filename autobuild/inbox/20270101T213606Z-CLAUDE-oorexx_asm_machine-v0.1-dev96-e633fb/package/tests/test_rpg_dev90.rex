/* Since dev90: arrays of data structures, DS(I).SUB, and subfields of varying length. */
nl="0A"x; passed=0; failed=0
d="**FREE"nl"DCL-DS items QUALIFIED DIM(3);"nl" name CHAR(6);"nl" qty INT(10);"nl" note VARCHAR(8);"nl"END-DS;"nl
d=d"DCL-DS one QUALIFIED;"nl" t VARCHAR(10) INZ('ab');"nl" n INT(10) INZ(4);"nl"END-DS;"nl"DCL-S i INT(10);"nl"DCL-S s INT(10);"nl
call is "a subfield of an element",run("items(2).qty=7;"nl"DSPLY %CHAR(items(2).qty);"),"7|"
call is "a loop over %ELEM",run("FOR i=1 TO %ELEM(items);"nl"items(i).qty=i*10;"nl"ENDFOR;"nl"FOR i=1 TO %ELEM( items );"nl"s+=items(i).qty;"nl"ENDFOR;"nl"DSPLY %CHAR(s);"),"60|"
call is "an expression as the index",run("i=1;"nl"items(i+2).name='third';"nl"DSPLY %TRIM(items(3).name);"),"third|"
call is "an index that is a subfield",run("items(1).qty=2;"nl"items(2).name='two';"nl"DSPLY %TRIM(items(items(1).qty).name);"),"two|"
call is "a varying subfield of an element",run("items(1).note='abc';"nl"items(2).note='';"nl"DSPLY (items(1).note+'.'+items(2).note+'.'+%CHAR(%LEN(items(1).note)));"),"abc..3|"
call is "a varying subfield starts with its INZ",run("DSPLY (one.t+'.'+%CHAR(%LEN(one.t))+%CHAR(one.n));"),"ab.24|"
call is "a varying subfield takes a new length",run("one.t='abcdefg';"nl"DSPLY (one.t+%CHAR(%LEN(one.t)));"),"abcdefg7|"
call is "a quoted name is text",run("DSPLY 'items and one';"),"items and one|"
call is "a whole element (since dev92)",run("items(1).qty=4;"nl"CLEAR items(1);"nl"DSPLY %CHAR(items(1).qty);"),"0|"
call is "%SIZE of the array is one element (since dev92): 6 + 4 + 2 + 8",run("DSPLY %CHAR(%SIZE(items));"),"20|"
call is "a varying structure as a whole (since dev92): 2 + 10 + 4",run("DSPLY %CHAR(%LEN(one));"),"16|"
call is "an index out of range stops",run("i=4;"nl"items(i).qty=1;"),"MESSAGE"
d="**FREE"nl"DCL-DS a QUALIFIED DIM(2);"nl" t CHAR(2) DIM(3);"nl"END-DS;"nl
call is "an array inside an array of structures (since dev92)",run("a(2).t(3)='zz';"nl"DSPLY (a(2).t(3)+%CHAR(%SIZE(a:*ALL)));"),"zz12|"
d="**FREE"nl"DCL-DS a DIM(2);"nl" t CHAR(2);"nl"END-DS;"nl
call is "DIM without QUALIFIED is refused",run("DSPLY 'x';"),"BAD_OPERAND"
d="**FREE"nl"DCL-DS pat QUALIFIED;"nl" k CHAR(2);"nl" q INT(10);"nl"END-DS;"nl"DCL-DS two LIKEDS(pat) DIM(2);"nl"DCL-DS home LIKEDS(pat);"nl
call is "LIKEDS with DIM",run("two(1).k='AA';"nl"two(2).k='BB';"nl"two(2).q=5;"nl"home.k='HH';"nl"DSPLY (two(1).k+two(2).k+%CHAR(two(2).q)+home.k);"),"AABB5HH|"
say passed "passed," failed "failed"; exit failed>0
is: parse arg what,got,want; if got==want then passed=passed+1; else do; failed=failed+1; say "FAILED" what; say "   got " got; say "   want" want; end; return
run: procedure expose nl d
  parse arg body
  signal on syntax name off
  m=.AsmMachines~build("ibm-rpgle",d||body||nl"*INLR=*ON;"nl); m~run(60000)
  if m~fault\==.nil then return m~fault~code
  o=""; do l over m~environment~output~makearray(nl); if l~left(7)=="DSPLY  " then o=o||l~substr(8)~strip("T")"|"; end; return o
off:
  f=faultFrom(condition("O")); return f~code
::requires "AsmMachines.cls"
