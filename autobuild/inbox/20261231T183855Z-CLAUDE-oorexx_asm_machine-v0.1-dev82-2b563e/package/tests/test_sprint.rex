/* test_sprint.rex - a run without the tape (sprint) against a run step by step: the same machine at the end, on several chips.
 * Architecture: Tom Dyer ("we can either elect for step for testing or performance", 28 December 2026).  Code: Claude (Fable 5.2).
 * Stepping is the reference.  The digest is the one of AsmState: registers, storage, what is known, the state of the environment. */
.local~passed=0; .local~failed=0; nl="0A"x
x86="section .data"nl"dst: times 32 db '.'"nl"section .text"nl"global _start"nl"_start:"nl"  xor ebx, ebx"nl"  mov ecx, 200"nl"again:"nl"  add ebx, ecx"nl"  mov [dst], bl"nl"  dec ecx"nl"  jnz again"nl"  mov eax, 60"nl"  mov edi, ebx"nl"  and edi, 127"nl"  syscall"nl
rpg="**free"nl"dcl-s k int(10);"nl"dcl-s t packed(15:2);"nl"dcl-s c char(20);"nl"for k = 1 to 150;"nl"  t += k * 1.5;"nl"  if %rem(k : 7) = 0;"nl"    c = %char(k);"nl"  endif;"nl"endfor;"nl"dsply %char(t);"nl"dsply c;"nl"*inlr = *on;"nl
cl="PGM"nl"DCL VAR(&N) TYPE(*DEC) LEN(5 0) VALUE(0)"nl"DCL VAR(&T) TYPE(*CHAR) LEN(5)"nl"LOOP: CHGVAR VAR(&N) VALUE(&N + 1)"nl"IF COND(&N *LT 40) THEN(GOTO CMDLBL(LOOP))"nl"CHGVAR VAR(&T) VALUE(&N)"nl"SNDPGMMSG MSG(&T)"nl"ENDPGM"nl
cbl="       DATA DIVISION."nl"       WORKING-STORAGE SECTION."nl"       77 N PIC 9(3) VALUE 0."nl"       77 S PIC 9(5) VALUE 0."nl"       PROCEDURE DIVISION."nl"       P1."nl"           PERFORM VARYING N FROM 1 BY 1 UNTIL N > 60"nl"               ADD N TO S"nl"           END-PERFORM."nl"           DISPLAY S."nl"           STOP RUN."nl
bad="**free"nl"dcl-s k int(10);"nl"dcl-s z int(10);"nl"dcl-s a int(10) dim(3);"nl"for k = 1 to 5;"nl"  a(k) = k;"nl"endfor;"nl"*inlr = *on;"nl
do p over .array~of(.array~of("x86-64",x86),.array~of("ibm-rpgle",rpg),.array~of("ibm-cl",cl),.array~of("ibm-cobol",cbl),.array~of("ibm-rpgle",bad))
  a=.AsmMachines~build(p[1],p[2]); ra=a~run(900000); b=.AsmMachines~build(p[1],p[2]); rb=b~sprint(900000)
  who=p[1]; if p[2]==bad then who="a program that is refused,"
  call is who "the same end",rb b~status b~steps,ra a~status a~steps
  call is who "the same machine",.AsmState~new~freeze(b)~digest,.AsmState~new~freeze(a)~digest
  call is who "the same output",b~environment~output,a~environment~output
  if a~fault\==.nil then call is who "the same refusal",b~fault~code b~fault~message b~fault~line,a~fault~code a~fault~message a~fault~line
end
/* in pieces: a sprint to a limit, then steps, then a sprint again */
a=.AsmMachines~build("ibm-rpgle",rpg); a~run(900000)
b=.AsmMachines~build("ibm-rpgle",rpg); r1=b~sprint(500); n1=b~steps; b~run(37); r2=b~sprint(900000)
call is "a sprint to a limit says so, and stands there",r1 n1,"STEP_LIMIT 500"
call is "sprint, steps, sprint: the same machine as a run",.AsmState~new~freeze(b)~digest b~steps,.AsmState~new~freeze(a)~digest a~steps
/* what a sprint gives up */
b=.AsmMachines~build("ibm-rpgle",rpg); b~run(20); b~sprint(100)
call is "after a sprint there is no step back",b~back b~steps,"0 120"
b~run(5); call is "steps behind a sprint can be taken back, up to its end",b~back b~back b~back b~back b~back b~back b~steps,"1 1 1 1 1 0 120"
/* a breakpoint */
m=.AsmMachines~build("x86-64",x86); m~run(3); at=m~cpu~pc; m~run(2); stops=.directory~new; stops[at]=1
call is "a sprint stops at a breakpoint",m~sprint(900000,stops) (m~cpu~pc=at),"BREAKPOINT 1"
/* a machine that has ended */
m=.AsmMachines~build("ibm-cl",cl); m~sprint(900000); n=m~steps
call is "a sprint of a machine that has ended does nothing",m~sprint(10) m~steps,m~status n
say .passed "passed," .failed "failed"
exit .failed>0
is: procedure; use arg what,got,want; if got==want then do; .local~passed=.passed+1; return; end; .local~failed=.failed+1; say "FAILED" what; say "   got " got~left(300); say "   want" want~left(300); return
::requires "AsmMachines.cls"
::requires "AsmState.cls"
