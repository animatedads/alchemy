/* test_orphan.rex - Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2 January 2027.
 * Needs REXX_PATH with src and the two interpreters, and ALCHEMY_REPO_ROOT; run_tests.sh sets them. */
  parse source . . me
  here=filespec("L",me); nl="0a"x
  .local~checks=0; .local~fails=0
  c=.OrphanCSurvey; p=.OrphanPl1Survey

  say "the two examples"
  s=c~new(file(here"../examples/wages.c")); s~run(file(here"../examples/wages.in1")); s~run(file(here"../examples/wages.in2"))
  f=s~findings; do x over f; s~open(x); end
  call check "wages: what was found",codes(f),"ISLAND:14 ORPHAN:16 NOT_CALLED:18 NO_CASE:9 SHUT:22 GUARD_SHUT:24 GUARD_SHUT:27 BEHIND_JUMP:31"
  call check "wages: what the bench says",trials(f),"ENDS ENDS ENDS ENDS ENDS BREAKS ENDS CANNOT"
  call check "wages: the dormant branch divides by zero",f[6]~trial~text~left(11),"UB_DIV_ZERO"
  call check "wages: both runs are counted",f[6]~why~pos("asked 3 times")>0 & f[6]~why~pos("hours was 38 to 45")>0,1
  call check "wages: the bench leaves the count of the runs alone",s~map~measure~makeString("L"," "),"23 14"
  s=p~new(file(here"../examples/stock.pli")); s~run(file(here"../examples/stock.in"))
  f=s~findings; do x over f; s~open(x); end
  call check "stock: what was found",codes(f),"NOT_CALLED:14 ORPHAN:20 ISLAND:24 NO_CONDITION:4 GUARD_SHUT:9"
  call check "stock: what the bench says",trials(f),"BREAKS ENDS ENDS ENDS BREAKS"

  say "modules without a main program"
  lib="static int half(int a){"nl"return a/2;"nl"}"nl"static int lost(int a){"nl"return a;"nl"}"nl"int used(int a){"nl"return half(a);"nl"}"nl"int unused(int a){"nl"return half(a)+1;"nl"}"nl
  s=c~new(lib,"int main(void){ return used(8); }"); o=s~run
  call check "a driver runs the module",o~code,"RETURNED"
  call check "the driver is not part of the module",codes(s~findings),"ORPHAN:4 ORPHAN:10"
  s=c~new(lib); f=s~findings
  call check "alone: what others can call is an entry, what they cannot is an orphan",codes(f),"ISLAND:1 ORPHAN:4 ENTRY_UNUSED:7 ENTRY_UNUSED:10"
  s=c~new(lib,"int main(void){ return used(8); }"); s~entries("unused"); s~run
  call check "a named entry is no orphan",codes(s~findings),"ORPHAN:4 ENTRY_UNUSED:10"

  say "ways to be wrong about C"
  t="int a(int x){ return x+1; }"nl"int b(int x){ return x*2; }"nl"int never(int x){ return x; }"nl"int main(void){"nl"int (*f[2])(int)={a,b};"nl"return f[1](6);"nl"}"
  s=c~new(t); s~run
  call check "a function that only a table holds",codes(s~findings),"HELD:1 ORPHAN:3"
  t="int main(void){"nl"int i=0;"nl"again:"nl"i++;"nl"if(i<3) goto again;"nl"return i;"nl"out:"nl"return 9;"nl"}"
  s=c~new(t); s~run; f=s~findings
  call check "code behind a return with a label is not called unreachable",codes(f),"STOPPED_BEFORE:8"
  t="int main(void){"nl"int i=0;"nl"for(;;){"nl"if(++i>4) return i;"nl"}"nl"i=7;"nl"return i;"nl"}"
  s=c~new(t); s~run
  call check "behind an endless loop",codes(s~findings),"BEHIND_JUMP:6"
  t="int main(void){"nl"int i=0;"nl"while(1){"nl"if(++i>4) break;"nl"}"nl"return i;"nl"}"
  s=c~new(t); s~run
  call check "an endless loop with a break is left",codes(s~findings),""
  t="int main(void){"nl"int v=3,r=0;"nl"switch(v){"nl"case 1:"nl"case 2: r=1; break;"nl"case 3: r=2;"nl"case 4: r=r+1; break;"nl"default: r=9;"nl"}"nl"return r;"nl"}"
  s=c~new(t); o=s~run; f=s~findings; do x over f; s~open(x); end
  call check "statements are counted, not only marked",s~map~routine("main")~body~statements[1]~hits,1
  call check "falling through is running",codes(f),"NO_CASE:5 NO_CASE:8"
  call check "the bench opens a case and the default",trials(f),"ENDS ENDS"
  call check "and the program answers for them",f[1]~trial~text f[2]~trial~text,"returned 1 returned 9"
  t="int g(int n){"nl"if(n==0) return 0;"nl"return g(n-1);"nl"}"nl"int main(void){"nl"return 0;"nl"}"
  s=c~new(t); s~run; f=s~findings
  call check "one that only calls itself",codes(f) f[1]~why,"ORPHAN:1 only it calls itself"
  t="int z(int *q){ return *q; }"nl"int main(void){ return 0; }"
  s=c~new(t); s~run; f=s~findings; s~open(f[1])
  call check "a pointer is not made up",f[1]~trial~code,"CANNOT"
  f[1]~trial=.nil
  t="int z(int a,int b){"nl"return a/b;"nl"}"nl"int main(void){ return 0; }"
  s=c~new(t); s~run; f=s~findings
  s~enter(f[1],.array~of(9,3)); one=f[1]~trial~text; s~enter(f[1],.array~of(9,0))
  call check "an orphan is called with the caller's values",one f[1]~trial~code,"returned 3 BREAKS"
  t="int main(void){"nl"int i=0;"nl"if(i) while(1) i++;"nl"return 0;"nl"}"
  s=c~new(t); s~stepLimit=5000; s~run; f=s~findings; s~open(f[1])
  call check "a dormant endless loop is stopped",f[1]~trial~code,"LIMIT"

  say "the listener changes nothing"
  root=value("ALCHEMY_REPO_ROOT",,"ENVIRONMENT")
  folder=value("ORPHAN_PL1",,"ENVIRONMENT")"/tests/programs/"
  call SysFileTree folder"*.pli","pl.","FO"
  seen=0; wrong=""; lines=0
  names=.array~of("list_tree_stack.pli","word_tree.pli")      /* in these two an early listener ended the program */
  do i=1 to pl.0 by 9; names~append(filespec("N",pl.i)); end
  do n over names
    t=file(folder||n)
    e=.PlEngine~new; e~maxSteps=20000; r=e~run(t,"")
    if r["outcome"]=="REFUSE" then iterate
    s=p~new(t); s~stepLimit=20000; o=s~run("")
    out=r["output"]; if out~isA(.array) then out=out~makeString("L",nl)
    seen=seen+1; if out\==o~output then wrong=wrong n
    hit=.table~new
    do x over s~map~statements~allItems; if hit[x~line]==.nil then hit[x~line]=0; hit[x~line]=hit[x~line]+x~hits; end
    do l over hit~allIndexes; lines=lines+1; if (r["coverage"][l]\==.nil)\=(hit[l]>0) then wrong=wrong n":"l; end
  end
  call check "PL/I: output, and the engine's own count of each line",wrong,""
  call check "PL/I: enough programs and lines to mean it",seen>30 & lines>400,1; say "  " seen "programs," lines "lines"
  /* KEY is reached through Q, which has no value yet: the program does not ask for it, and the listener must not either */
  t="M: PROC OPTIONS(MAIN);"nl"DCL 1 NODE BASED(Q), 2 KEY FIXED BIN, Q PTR, FOUND BIT(1) INIT('0'B);"nl"IF FOUND & KEY > 3 THEN PUT LIST('BIG');"nl"PUT LIST('END');"nl"END M;"
  s=p~new(t); o=s~run("")
  call check "PL/I: a member behind a pointer without a value",o~code codes(s~findings),"RETURNED GUARD_SHUT:3"
  folder=value("ORPHAN_C",,"ENVIRONMENT")"/shared/"
  call SysFileTree folder"*.c","cs.","FO"
  seen=0; wrong=""
  do i=1 to cs.0 by 3
    t=file(cs.i); e=.CEngine~new; plain=outcome(e,t); if plain\=="RETURNED" then iterate
    s=c~new(t); o=s~run; seen=seen+1
    if o~code\==plain | o~output\==e~output then wrong=wrong filespec("N",cs.i)
  end
  call check "C: outcome and output",wrong,""
  call check "C: enough programs to mean it",seen>40,1

  say "the rest"
  signal on syntax name refused
  s=c~new("int main(void){ return 0 }"); call check "a source that is not C is refused","taken","refused"
  signal go_on
refused:
  call check "a source that is not C is refused","refused","refused"
go_on:
  signal off syntax
  call check "every class says its version",.OrphanMap~new("")~module_version .OrphanCSurvey~new("int x;")~module_version,"0.1-dev1 0.1-dev1"
  say .checks "checks," .fails "failed"
  exit (.fails>0)
::requires "OrphanC.cls"
::requires "OrphanPl1.cls"
::routine check
  use strict arg what,is,should
  .local~checks=.checks+1
  if is==should then return
  .local~fails=.fails+1
  say "FAIL" what; say "  is    :" is; say "  should:" should
::routine codes
  use strict arg list
  t=""; do f over list; t=t f~code":"f~from; end
  return t~strip
::routine trials
  use strict arg list
  t=""; do f over list; t=t f~trial~code; end
  return t~strip
::routine file
  use strict arg name
  s=.stream~new(name)
  if s~open("READ")\=="READY:" then raise syntax 93.900 additional("cannot read" name)
  t=s~charIn(1,s~chars); s~close
  return t
::routine outcome
  use strict arg e,t
  signal on syntax name no
  e~run(t); return "RETURNED"
  no: return condition("O")~message~word(1)
