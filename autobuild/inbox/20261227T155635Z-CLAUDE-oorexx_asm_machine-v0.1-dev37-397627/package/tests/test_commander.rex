/* test_commander.rex - commands that the machine does not model go to the host: machine~environment~commander.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).  Asked for by the AS/400 platform: REQ-00015967 on Rasen Falcon. */
.local~passed=0; .local~failed=0; nl="0A"x
on="/* HOSTCMD */"nl
dcl="PGM"nl"DCL VAR(&NAME) TYPE(*CHAR) LEN(10) VALUE('ORDERS')"nl"DCL VAR(&TXT) TYPE(*CHAR) LEN(30) VALUE('Two words')"nl"DCL VAR(&N) TYPE(*DEC) LEN(5 0) VALUE(42)"nl"DCL VAR(&OUT) TYPE(*CHAR) LEN(20)"nl"DCL VAR(&CNT) TYPE(*DEC) LEN(7 2)"nl"DCL VAR(&OK) TYPE(*LGL)"nl
say1="SNDPGMMSG MSG(&OUT)"nl
endp="ENDPGM"nl

call is "CL: a command it does not know goes to the host, with the variables filled in",seen(on||dcl"CRTDTAARA DTAARA(QGPL/&NAME) TYPE(*DEC) LEN(&N) TEXT(&TXT)"nl||endp),"CRTDTAARA DTAARA(QGPL/ORDERS) TYPE(*DEC) LEN(42) TEXT('Two words')"
call is "CL: a command without parameters, and one with a value in its place",seen(on||dcl"SIGNOFF"nl"DLYJOB 5"nl||endp),"SIGNOFF|DLYJOB 5"
call is "CL: a value comes back into a character variable",out(on||dcl"RTVDTAARA DTAARA(&NAME) RTNVAR(&OUT)"nl||say1||endp),"RTVDTAARA DTAARA(ORDERS) RTNVAR('') / value of ORDERS"
call is "CL: a value comes back into a number and into a logical variable",out(on||dcl"RTVTHING COUNT(&CNT) FLAG(&OK)"nl"IF COND(&OK) THEN(CHGVAR VAR(&OUT) VALUE(&CNT))"nl||say1||endp)~right(5),"12.50"
call is "CL: a parameter that the host gives no value for keeps what it had",out(on||dcl"CHGVAR VAR(&OUT) VALUE('as it was')"nl"NOVALUE RTNVAR(&OUT)"nl||say1||endp),"NOVALUE RTNVAR('as it was') / as it was"
call is "CL: what the host refuses is an escape message, and MONMSG takes it",out(on||dcl"DLTDTAARA DTAARA(NONE)"nl"MONMSG MSGID(CPF2105) EXEC(CHGVAR VAR(&OUT) VALUE('monitored'))"nl||say1||endp),"DLTDTAARA DTAARA(NONE) / monitored"
call is "CL: the escape message without a monitor ends the run with its identifier and text",code(on||dcl"DLTDTAARA DTAARA(NONE)"nl||endp),"MESSAGE sends the escape message CPF2105: Object NONE not found."
call is "CL: without the line HOSTCMD an unknown command is refused when it is translated, as before",refusal(dcl"CRTDTAARA DTAARA(X)"nl||endp)~subword(1,4),"NOT_MODELLED the command CRTDTAARA"
call is "CL: with the line and without a commander the command is refused when it is reached",code(on||dcl"CRTDTAARA DTAARA(X)"nl||endp,.false)~subword(1,5),"NOT_MODELLED runs the command CRTDTAARA"
call is "CL: the commands that are modelled stay here",seen(on||dcl"CRTPF FILE(QTEMP/WORK) RCDLEN(20)"nl"CHKOBJ OBJ(QTEMP/WORK) OBJTYPE(*FILE)"nl||endp),""
call is "the host's answer must be a message identifier",code(on||dcl"BADID"nl||endp)~subword(1,9),"BAD_OPERAND the commander of the host answers with 'NOPE',"
call is "one step back takes the values back; what the host did is the host's",undone(on||dcl"RTVDTAARA DTAARA(&NAME) RTNVAR(&OUT)"nl||endp),"values there, then gone; the host was asked 1 time"
rpg="     D CMD             S             40"nl"     D LEN             S             15  5"nl"     C                   EVAL      CMD = 'CRTDTAARA DTAARA(FROMRPG)'"nl"     C                   EVAL      LEN = 40"nl"     C                   CALL      'QCMDEXC'"nl"     C                   PARM                    CMD"nl"     C                   PARM                    LEN"nl"     C                   SETON                                        LR"nl
call is "RPG: QCMDEXC with a command that is not modelled goes to the host too",seen(rpg,"ibm-rpgle"),"CRTDTAARA DTAARA(FROMRPG)"
say .passed "passed," .failed "failed"
exit .failed>0

is: procedure; use arg what,got,want; if got==want then do; .local~passed=.passed+1; return; end; .local~failed=.failed+1; say "FAILED" what; say "   got " got; say "   want" want; return
build: procedure; use arg text,chip="ibm-cl",host=.true; m=.AsmMachines~build(chip,text); if host then m~environment~commander=.Host~new; return m
seen: procedure; use arg text,chip="ibm-cl"; m=build(text,chip); m~run(90000); if m~fault\==.nil then return m~fault~code m~fault~message; return m~environment~commander~seen~substr(2)
out: procedure; use arg text; m=build(text); m~run(90000); if m~fault\==.nil then return m~fault~code m~fault~message; t=""; do l over m~environment~output~makearray; t=t l~strip; end; return m~environment~commander~seen~substr(2) "/"t
code: procedure; use arg text,host=.true; m=build(text,"ibm-cl",host); m~run(90000); if m~fault==.nil then return "no refusal"; return m~fault~code m~fault~message
refusal: procedure; use arg text; signal on syntax name norefusal; m=.AsmMachines~build("ibm-cl",text); return "accepted"
norefusal: f=faultFrom(condition("O")); return f~code f~message
undone: procedure; use arg text; m=build(text); m~run(90000); a=(m~cpu~at("CMDVALUES")\==.nil); do while m~back; end; b=(m~cpu~at("CMDVALUES")\==.nil)
  t="no values,"; if a then t="values there,"; u="then gone;"; if b then u="then still there;"
  return t u "the host was asked" m~environment~commander~asked "time"
::requires "AsmMachines.cls"
::options digits 45
::class Host                                /* what the host gives: it takes every command, and knows a few */
::attribute seen
::attribute asked
::method init
  expose seen asked
  seen=""; asked=0
::method command
  expose seen asked
  use arg text
  seen=seen"|"text; asked=asked+1; a=.directory~new; verb=text~word(1); v=.directory~new
  select
    when verb=="RTVDTAARA" then do; v["RTNVAR"]="value of ORDERS"; a["VALUES"]=v; end
    when verb=="RTVTHING" then do; v["COUNT"]="12.5"; v["FLAG"]="1"; a["VALUES"]=v; end
    when verb=="DLTDTAARA" then do; a["ID"]="CPF2105"; a["TEXT"]="Object NONE not found."; a["DATA"]="NONE"; end
    when verb=="BADID" then a["ID"]="NOPE"
    when verb=="SIGNOFF" then return .nil
    otherwise nop
  end
  return a
