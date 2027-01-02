/* test_again.rex - the host calls a program once more in the same job: machine~again.  Static storage stays; LR decides for RPG.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).  Asked for by the AS/400 platform: REQ-00015967, point 3. */
.local~passed=0; .local~failed=0; nl="0A"x
count="     D N               S              5  0"nl"     C                   EVAL      N = N + 1"nl"     C     N             DSPLY"nl
keep=count"     C                   RETURN"nl
lr3=count"     C                   IF        N = 3"nl"     C                   SETON                                        LR"nl"     C                   ENDIF"nl"     C                   RETURN"nl
cl="PGM"nl"DCL VAR(&N) TYPE(*DEC) LEN(5 0) VALUE(0)"nl"DCL VAR(&T) TYPE(*CHAR) LEN(5)"nl"CHGVAR VAR(&N) VALUE(&N + 1)"nl"CHGVAR VAR(&T) VALUE(&N)"nl"SNDPGMMSG MSG(&T)"nl"ENDPGM"nl
dds="/* CRTDSPF: PICKSCR */"nl"     A          R LINE                      SFL"nl"     A            ITEM          12A  O  5  4"nl"     A          R HEAD                      SFLCTL(LINE)"nl"     A                                      SFLSIZ(0005) SFLPAG(0005)"nl
sfl="     FPICKSCR   CF   E             WORKSTN SFILE(LINE:RRN)"nl"     D RRN             S              4  0"nl"     D N               S              3  0"nl"     C                   EVAL      N = N + 1"nl"     C                   EVAL      RRN = N"nl"     C                   EVAL      ITEM = 'Call ' + %CHAR(N)"nl"     C                   WRITE     LINE"nl"     C     1             CHAIN     LINE"nl"     C     ITEM          DSPLY"nl"     C                   RETURN"nl||dds

call is "RPG: a program that returns with LR off keeps its fields for the next call",calls(keep,4),"1 2 3 4"
call is "RPG: after LR everything has its first value again",calls(lr3,5),"1 2 3 1 2"
call is "CL: the variables of a program are new in every call",calls(cl,3,"ibm-cl"),"00001 00001 00001"
call is "the state of the job stays: a subfile record of the first call is there in the third",calls(sfl,3),"Call 1 Call 1 Call 1"
call is "the number of subfile records grows from call to call",records(sfl,3),"1 2 3"
call is "a call is a step of its own: back goes over it, and forward again",tape(keep),"3 calls; back to 0; forward to the end; then 4"
call is "a machine that has not returned cannot be called once more",notYet(keep)~word(1),"BAD_COMMAND"
call is "a refused machine cannot be called once more",afterRefusal()~word(1),"BAD_COMMAND"
call is "other surroundings do not model it, and nothing changes",other(),"NOT_MODELLED RETURNED 0"
call is "a frozen machine goes on where the job was: the host can keep the job as text between two calls",frozen(keep),"1 2 | 3 4"
say .passed "passed," .failed "failed"
exit .failed>0

is: procedure; use arg what,got,want; if got==want then do; .local~passed=.passed+1; return; end; .local~failed=.failed+1; say "FAILED" what; say "   got " got; say "   want" want; return
shown: procedure; use arg m; t=""; do l over m~environment~output~makearray; t=t l~subword(2); if l~word(1)\=="DSPLY" then t=t l~strip; end; return t~space
calls: procedure; use arg text,n,chip="ibm-rpgle"; m=.AsmMachines~build(chip,text); do k=1 to n; if k>1 then m~again; how=m~run(90000); if how\=="RETURNED" then return how m~fault~code m~fault~message; end; return shown(m)
records: procedure; use arg text,n; m=.AsmMachines~build("ibm-rpgle",text); t=""; do k=1 to n; if k>1 then m~again; m~run(90000); t=t m~cpu~at("SFL PICKSCR/LINE")~words; end; return t~strip
tape: procedure; use arg text; m=.AsmMachines~build("ibm-rpgle",text); m~run(9000); m~again; m~run(9000); m~again; m~run(9000); n=m~steps; do while m~back; end; a=m~steps; do while m~forward; end
  t="3 calls; back to" a"; forward to" word("somewhere the_end",1+(m~steps=n))~translate(" ","_"); m~again; m~run(9000); return t"; then" shown(m)~word(shown(m)~words)
notYet: procedure; use arg text; signal on syntax name no; m=.AsmMachines~build("ibm-rpgle",text); m~again; return "accepted"
no: f=faultFrom(condition("O")); return f~code f~message
afterRefusal: procedure; signal on syntax name no2; nl="0A"x; m=.AsmMachines~build("ibm-rpgle","     D N               S              5  0"nl"     D Z               S              5  0"nl"     C                   EVAL      N = 1 / Z"nl"     C                   RETURN"nl); m~run(9000); m~again; return "accepted" m~status
no2: f=faultFrom(condition("O")); return f~code f~message
other: procedure; signal on syntax name no3; nl="0A"x; m=.AsmMachines~build("x86-64","section .text"nl"global f"nl"f: xor eax, eax"nl"  ret"nl); m~run(900); n=m~steps; m~again; return "accepted"
no3: f=faultFrom(condition("O")); return f~code m~status m~steps-n
frozen: procedure; use arg text; s=.AsmState~new; m=.AsmMachines~build("ibm-rpgle",text); m~run(9000); m~again; m~run(9000); a=shown(m)
  b=s~thaw(s~freeze(m)~encoded); b~again; b~run(9000); b~again; b~run(9000); t=shown(b); return a "|" t~subword(t~words-1)
::requires "AsmMachines.cls"
::requires "AsmState.cls"
::options digits 45
