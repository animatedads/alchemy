/* Since dev99: data queues from CL: CRTDTAQ, DLTDTAQ, QSNDDTAQ, QRCVDTAQ, QCLRDTAQ.  From RPG: tests/test_rpg_dev99.rex. */
passed=0; failed=0
signal on syntax; nl="0A"x
cl="PGM"nl"DCL &L *DEC (5 0)"nl"DCL &D *CHAR 20"nl"DCL &K *CHAR 2 'B'"nl"CRTDTAQ DTAQ(QTEMP/Q1) MAXLEN(20) SEQ(*LIFO)"nl"CALL QSNDDTAQ PARM('Q1        ' 'QTEMP     ' X'00003F' 'one')"nl"CALL QSNDDTAQ PARM('Q1        ' '*LIBL     ' X'00003F' 'two')"nl"CALL QRCVDTAQ PARM('Q1        ' 'QTEMP     ' &L &D X'00000F')"nl"SNDPGMMSG MSG(&D)"nl,
 ||"CRTDTAQ DTAQ(Q2) MAXLEN(20) SEQ(*KEYED) KEYLEN(2)"nl"CALL QSNDDTAQ PARM('Q2        ' 'QGPL      ' X'00003F' 'ccc' X'002F' 'C ')"nl"CALL QSNDDTAQ PARM('Q2        ' 'QGPL      ' X'00003F' 'aaa' X'002F' 'A ')"nl"CALL QSNDDTAQ PARM('Q2        ' 'QGPL      ' X'00003F' 'bbb' X'002F' 'BB')"nl,
 ||"CALL QRCVDTAQ PARM('Q2        ' 'QGPL      ' &L &D X'00005F' 'GE' X'002F' &K X'000F' ' ')"nl"SNDPGMMSG MSG(&D *CAT &K)"nl"CALL QRCVDTAQ PARM('Q2        ' 'QGPL      ' &L &D X'00005F' 'EQ' X'002F' &K X'000F' ' ')"nl"IF (&L *EQ 0) THEN(SNDPGMMSG MSG('empty'))"nl,
 ||"CALL QSNDDTAQ PARM('Q1        ' 'QTEMP     ' X'00021F' 'long')"nl"MONMSG CPF2498 EXEC(SNDPGMMSG MSG('too long'))"nl"DLTDTAQ Q1"nl"CALL QSNDDTAQ PARM('Q1        ' 'QTEMP     ' X'00003F' 'one')"nl"MONMSG CPF9801 EXEC(SNDPGMMSG MSG('no queue'))"nl"DLTDTAQ Q1"nl"MONMSG CPF2105 EXEC(SNDPGMMSG MSG('gone'))"nl"CALL QCLRDTAQ PARM('Q2        ' 'QGPL      ')"nl"CALL QRCVDTAQ PARM('Q2        ' 'QGPL      ' &L &D X'00001D' 'EQ' X'002F' &K X'000F' ' ')"nl"ENDPGM"nl
m=.AsmMachines~build("ibm-cl",cl); m~run(90000)
call is "LIFO, a key with GE, an empty queue, too long an entry, no queue, a wait without an end",m~environment~output~translate(" ",nl)~space,"two bbb BB empty too long no queue gone"
call is "the wait is refused",m~fault~code,"NOT_MODELLED"
m=.AsmMachines~build("ibm-cl","PGM"nl"CALL QSNDDTAQ PARM('Q1        ' 'QTEMP     ' X'00003F' 'one')"nl"ENDPGM"nl); mine=.Mine~new; m~environment~programs=mine; m~run(90000)
call is "a host that has the program comes first",mine~seen,"QSNDDTAQ 4"
say passed "passed," failed "failed"; exit failed>0
is: if arg(2)==arg(3) then passed=passed+1; else do; failed=failed+1; say "FAILED" arg(1); say "   got " arg(2); say "   want" arg(3); end; return
syntax: f=faultFrom(condition("O")); if f==.nil then say condition("O")~message; else say f~code f~message f~line; say "0 passed, 1 failed"; exit 1
::class Mine
::attribute seen
::method knows; return arg(1)=="QSNDDTAQ"
::method call; use arg n,v; self~seen=n v~items; return .nil
::requires "AsmMachines.cls"
