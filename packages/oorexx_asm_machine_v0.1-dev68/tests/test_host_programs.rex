/* test_host_programs.rex - CALL of a program that is not in the source: the host has it.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).  Asked for by the AS/400 platform chat (REQ-00016075 point 3, REQ-00016177): programs call
 * QUSCRTUS, QSNDDTAQ and others of the system, and the platform wants to answer them itself, with the parameters by reference.
 * machine~environment~programs is an object of the host with knows(name) and call(name, parameters). */
.local~passed=0; .local~failed=0; nl="0A"x
cl="PGM"nl"DCL VAR(&N) TYPE(*CHAR) LEN(10) VALUE('MYSPACE')"nl"DCL VAR(&L) TYPE(*DEC) LEN(5 0) VALUE(7)"nl"DCL VAR(&OUT) TYPE(*CHAR) LEN(8)"nl
h=.Host~new; r=run("ibm-cl",cl"CALL PGM(QUSXYZ) PARM(&N &L &OUT)"nl"SNDPGMMSG MSG(&OUT)"nl"ENDPGM"nl,h)
call is "CL: the program of the host changes a parameter of its caller",r,"ABCDEFGH"
call is "the host gets the name and the bytes of each parameter, as long as the caller declared them",h~got~strip,"QUSXYZ 3: 10/D4E8E2D7C1C3C5404040 3/00007F 8/4040404040404040"
h=.Host~new; r=run("ibm-cl",cl"CALL PGM(QUSXYZ) PARM(&N &L &OUT)"nl"CALL PGM(QUSXYZ) PARM(&OUT &L &N)"nl"SNDPGMMSG MSG(&N)"nl"ENDPGM"nl,h)
call is "two calls of the same program",r,"ABCDEFGH"
h=.Host~new; r=run("ibm-cl",cl"CALL PGM(QUSBAD) PARM(&N)"nl"MONMSG MSGID(CPF9801) EXEC(SNDPGMMSG MSG('monitored'))"nl"ENDPGM"nl,h)
call is "an escape message of the host's program is monitored",r,"monitored"
h=.Host~new; r=run("ibm-cl",cl"CALL PGM(QUSBAD) PARM(&N)"nl"ENDPGM"nl,h)
call is "and without a monitor it ends the program",r~subword(1,7),"MESSAGE sends the escape message CPF9801: Object"
h=.Host~new; r=run("ibm-cl",cl"CALL PGM(NOWHERE)"nl"ENDPGM"nl,h)
call is "a program that the host does not know",r,"OBJECT_NOT_FOUND calls the program NOWHERE, which is not here"
r=run("ibm-cl",cl"CALL PGM(QUSXYZ) PARM(&N &L &OUT)"nl"ENDPGM"nl,.nil)
call is "without a host",r,"OBJECT_NOT_FOUND calls the program QUSXYZ, which is not here"
h=.Host~new; r=run("ibm-cl",cl"CALL PGM(QUSLONG) PARM(&OUT)"nl"ENDPGM"nl,h)
call is "the host gives more bytes back than the caller passed",r,"DOES_NOT_FIT calls the program QUSLONG of the host, which gives 9 bytes back for parameter 1, and the caller passed 8"
h=.Host~new; r=run("ibm-cl",cl"CALL PGM(QUSNONE) PARM(&OUT)"nl"SNDPGMMSG MSG('back')"nl"ENDPGM"nl,h)
call is "the host answers nothing: nothing changes",r,"back"
h=.Host~new; r=run("ibm-cl","PGM"nl"DCL VAR(&OUT) TYPE(*CHAR) LEN(8)"nl"CALL PGM(INNER) PARM(&OUT)"nl"SNDPGMMSG MSG(&OUT)"nl"ENDPGM"nl"/* CRTCLPGM: INNER */"nl"PGM PARM(&P)"nl"DCL VAR(&P) TYPE(*CHAR) LEN(8)"nl"CHGVAR VAR(&P) VALUE('inner')"nl"ENDPGM"nl,h)
call is "a program of the source comes before the host",r h~got,"inner "
/* RPG */
rp="     D NAME            S             10A   INZ('MYSPACE')"nl"     D LEN             S              5P 0 INZ(7)"nl"     D OUT             S              8A"nl
h=.Host~new; r=run("ibm-rpgle",rp"     C                   CALL      'QUSXYZ'"nl"     C                   PARM                    NAME"nl"     C                   PARM                    LEN"nl"     C                   PARM                    OUT"nl"     C     OUT           DSPLY"nl"     C                   EVAL      *INLR = *ON"nl,h)
call is "ILE RPG: CALL and PARM",r,"DSPLY  ABCDEFGH"
h=.Host~new; r=run("ibm-rpgle","**free"nl"dcl-pr userSpace extpgm('QUSXYZ');"nl"  name char(10) const;"nl"  len packed(5) const;"nl"  out char(8);"nl"end-pr;"nl"dcl-s out char(8);"nl"userSpace('MYSPACE' : 7 : out);"nl"dsply out;"nl"*inlr = *on;"nl,h)
call is "free form: a prototype with EXTPGM",r,"DSPLY  ABCDEFGH"
call is "and the host got the values",h~got~strip,"QUSXYZ 3: 10/D4E8E2D7C1C3C5404040 3/00007F 8/4040404040404040"
h=.Host~new; r=run("ibm-rpg","     C                     CALL 'QUSXYZ'"nl"     C                     PARM           A      10"nl"     C                     PARM           B       50"nl"     C                     PARM           C       8"nl"     C           C         DSPLY"nl"     C                     SETON                     LR"nl,h)
call is "RPG III",r,"DSPLY  ABCDEFGH"
/* a machine that is frozen and thawed goes on with the host it is given */
h=.Host~new; m=.AsmMachines~build("ibm-cl",cl"CALL PGM(QUSXYZ) PARM(&N &L &OUT)"nl"SNDPGMMSG MSG(&OUT)"nl"ENDPGM"nl); m~environment~programs=h; m~run(3); k=m~steps; do while m~back; end; m~run(90000)
call is "back to the start and again: the host is called again, and the run ends the same",lines(m),"ABCDEFGH"
say .passed "passed," .failed "failed"
exit .failed>0
is: procedure; use arg what,got,want; if got==want then do; .local~passed=.passed+1; return; end; .local~failed=.failed+1; say "FAILED" what; say "   got " got; say "   want" want; return
lines: procedure; use arg m; t=""; do l over m~environment~output~makearray; t=t"|"l~strip("T"); end; return t~substr(2)
run: procedure; use arg chip,text,host; signal on syntax name refused; m=.AsmMachines~build(chip,text); if host\==.nil then m~environment~programs=host; m~run(90000); if m~fault\==.nil then return m~fault~code m~fault~message; return lines(m)
refused: f=faultFrom(condition("O")); return f~code f~message
::requires "AsmMachines.cls"
::class Host
::attribute got
::method init
  expose got
  got=""
::method knows
  use arg n
  return wordpos(n,"QUSXYZ QUSBAD QUSLONG QUSNONE INNER")>0
::method call
  expose got
  use arg name,p
  if got=="" then do; got=name p~items":"; do x over p; got=got x~length"/"c2x(x); end; end
  a=.directory~new
  if name=="QUSNONE" then return .nil
  if name=="QUSBAD" then do; a["ID"]="CPF9801"; a["TEXT"]="Object not found."; return a; end
  if name=="QUSLONG" then do; a["PARAMETERS"]=.array~of("C1C2C3C4C5C6C7C8C9"x); return a; end
  a["PARAMETERS"]=.array~of(.nil,.nil,"C1C2C3C4C5C6C7C8"x); return a
