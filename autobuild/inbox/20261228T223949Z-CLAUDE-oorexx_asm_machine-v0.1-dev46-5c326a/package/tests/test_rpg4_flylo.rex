/* test_rpg4_flylo.rex - ILE RPG in free form: what stopped the Flylo programs of the two Muses on dev45.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).  Asked for by Tom Dyer through the AS/400 platform chat (REQ-00016375, 28 December 2026):
 * SETLL *START and *END, LEAVESR, expressions in a key list, %PARMS and OPTIONS(*NOPASS), %LOOKUP with a start and a number of elements,
 * long names, CTL-OPT NOMAIN, and fields and programs of more bytes.  The programs here are mine, of the same shape; I do not have the Flylo sources. */
.local~passed=0; .local~failed=0; nl="0A"x
head="PGM"nl"CALL FILL"nl"CALL LIST"nl"ENDPGM"nl"/* CRTPF: STOCK */"nl"     A          R STOCKR"nl"     A            WH             3A"nl"     A            ITEM           8A"nl"     A            ONHAND         5P 0"nl"     A          K WH"nl"     A          K ITEM"nl||,
 "/* CRTBNDRPG: FILL */"nl"**free"nl"dcl-f STOCK usage(*output);"nl"WH = 'GLA';"nl"ITEM = 'BOLT';"nl"ONHAND = 12;"nl"write STOCKR;"nl"WH = 'GLA';"nl"ITEM = 'WIDGET';"nl"ONHAND = 4;"nl"write STOCKR;"nl"WH = 'EDI';"nl"ITEM = 'NUT';"nl"ONHAND = 7;"nl"write STOCKR;"nl"*inlr = *on;"nl||,
 "/* CRTBNDRPG: LIST */"nl"**free"nl
inp="dcl-f STOCK keyed;"nl"dcl-s w char(3) inz('GLA');"nl"dcl-s i char(10) inz('  WIDGET  ');"nl"dcl-s n packed(3) inz(1);"nl
lr="*inlr = *on;"nl; f="**free"nl
/* A1 */
call is "SETLL *START and SETLL *END",out(head||inp||s("read STOCK;read STOCK;setll *start STOCK;read STOCK;dsply ITEM;setll *end STOCK;readp STOCK;dsply ITEM;")lr),"DSPLY  NUT|DSPLY  WIDGET"
/* A2 */
call is "LEAVESR goes to the end of the subroutine",run(f||s("dcl-s k int(10);exsr work;dsply 'back';*inlr = *on;begsr work;  for k = 1 to 3;    if k = 2;      leavesr;    endif;    dsply %char(k);  endfor;  dsply 'not here';endsr;")),"DSPLY  1|DSPLY  back"
call is "two LEAVESR in one subroutine, and a subroutine without one behind it",run(f||s("dcl-s k int(10) inz(2);exsr one;exsr two;*inlr = *on;begsr one;  if k = 1;    leavesr;  endif;  if k = 2;    leavesr;  endif;  dsply 'not here';endsr;begsr two;  dsply 'two';endsr;")),"DSPLY  two"
call is "LEAVESR outside of a subroutine",refuse(f||s("leavesr;*inlr = *on;")),"BAD_DIRECTIVE LEAVESR stands outside of a subroutine"
call is "LEAVESR in fixed form",run("     C                   EXSR      WORK"nl"     C     'back'        DSPLY"nl"     C                   EVAL      *INLR = *ON"nl"     C     WORK          BEGSR"nl"     C                   LEAVESR"nl"     C     'no'          DSPLY"nl"     C                   ENDSR"nl),"DSPLY  back"
/* A3 */
call is "a key list with an expression, with literals, with both",out(head||inp||s("chain (w : %trim(i)) STOCK;dsply ONHAND;chain ('EDI' : 'NUT') STOCKR;dsply ONHAND;chain (%subst('XGLA':2:3) : 'BO' + 'LT') STOCK;dsply ONHAND;")lr),"DSPLY      4|DSPLY      7|DSPLY     12"
call is "a key that is an expression, without brackets",out(head||inp||s("setll 'G' + 'LA' STOCK;reade %subst('XGLA':2:3) STOCK;dsply ITEM;")lr),"DSPLY  BOLT"
call is "a number as a part of a key of characters",refusal(head||inp||s("chain (w : n + 1) STOCK;")lr),"BAD_OPERAND part 2 of the key, N + 1, is no characters, and the key field is characters"
call is "more parts than the file has",refusal(head||inp||s("chain (w : %trim(i) : 3) STOCK;")lr),"BAD_OPERAND the key has 3 fields, and the file STOCK has 2"
/* A4 */
sub="PGM"nl"DCL VAR(&A) TYPE(*CHAR) LEN(4) VALUE('ABCD')"nl"DCL VAR(&B) TYPE(*CHAR) LEN(4) VALUE('WXYZ')"nl"DCL VAR(&C) TYPE(*DEC) LEN(3 0) VALUE(7)"nl"CALL SUB PARM(&A)"nl"CALL SUB PARM(&A &B)"nl"CALL SUB PARM(&A &B &C)"nl"CALL SUB"nl"ENDPGM"nl"/* CRTBNDRPG: SUB */"nl"**free"nl
call is "%PARMS, and OPTIONS(*NOPASS) for the parameters of the program",out(sub||s("dcl-pi *n;  one char(4);  two char(4) options(*nopass);  three packed(3) options(*nopass);end-pi;dsply %char(%parms);if %parms >= 2;  dsply two;endif;if %parms() >= 3 and three = 7;  dsply 'three';endif;")lr),"DSPLY  1|DSPLY  2|DSPLY  WXYZ|DSPLY  3|DSPLY  WXYZ|DSPLY  three|DSPLY  0"
call is "a parameter without *NOPASS behind one with it",refusal(sub||s("dcl-pi *n;  one char(4) options(*nopass);  two char(4);end-pi;")lr),"BAD_OPERAND the parameter TWO stands behind one with OPTIONS(*NOPASS), and has it not"
call is "OPTIONS(*OMIT) is refused by name",refusal(sub||s("dcl-pi *n;  one char(4) options(*omit);end-pi;")lr),"NOT_MODELLED OPTIONS(*OMIT) for the parameter ONE of the program"
call is "%PARMS in a procedure",refuse(f||s("p();*inlr = *on;dcl-proc p;  dsply %char(%parms);end-proc;")),"NOT_MODELLED %PARMS in the procedure P"
/* A5 */
arr="dcl-s names char(5) dim(6);dcl-s nums packed(5:1) dim(4);dcl-s k int(10);dcl-s from int(10) inz(3);names(1) = 'A';names(2) = 'B';names(3) = 'C';names(4) = 'B';nums(3) = 2.5;"
call is "%LOOKUP: the first, from a place, in a number of elements, not found",run(f||s(arr"dsply %char(%lookup('B' : names));dsply %char(%lookup('B' : names : 3));dsply %char(%lookup('B' : names : from : 2));dsply %char(%lookup('C' : names : 4 : 3));dsply %char(%lookup('B' : names : 1 : 1));")lr),"DSPLY  2|DSPLY  4|DSPLY  4|DSPLY  0|DSPLY  0"
call is "%LOOKUP of a number, and of an expression",run(f||s(arr"dsply %char(%lookup(2.5 : nums));dsply %char(%lookup(5 / 2 : nums));dsply %char(%lookup(%trim(' C ') : names));if %lookup('Z' : names) = 0;  dsply 'none';endif;")lr),"DSPLY  3|DSPLY  3|DSPLY  3|DSPLY  none"
call is "%LOOKUP behind the end of the array is status 121",run(f||s(arr"from = 6;monitor;  k = %lookup('B' : names : from : 2);on-error 121;  dsply 'outside';endmon;")lr),"DSPLY  outside"
call is "%LOOKUP of characters in numbers",refuse(f||s(arr"k = %lookup('B' : nums);")lr),"BAD_OPERAND %LOOKUP looks for characters in NUMS, an array of numbers"
call is "%LOOKUP in something that is no array",refuse(f||s(arr"k = %lookup(1 : k);")lr),"BAD_OPERAND %LOOKUP: K is no array"
/* A6 */
pax="PGM"nl"CALL LIST"nl"ENDPGM"nl"/* CRTPF: PAXPF */"nl"     A          R PAXR"nl"     A            FLIGHT         6A"nl"     A            VOLUNTEER      1A"nl"     A            BOARDINGPS     5P 0"nl"     A          K FLIGHT"nl"/* CRTBNDRPG: LIST */"nl"**free"nl
long="dcl-s totalCandidatesFound int(10);dcl-s candidateNames char(8) dim(3);buildCandidates();dsply %char(totalCandidatesFound);dsply candidateNames(2);totalcandidatesfound = longestFunctionNameEver(4);dsply %char(TOTALCANDIDATESFOUND);*inlr = *on;"||,
 "dcl-proc buildCandidates;  dcl-s localCounterValue int(10);  for localCounterValue = 1 to 3;    totalCandidatesFound += localCounterValue;    candidateNames(localCounterValue) = 'N' + %char(localCounterValue);  endfor;end-proc;"||,
 "dcl-proc longestFunctionNameEver;  dcl-pi *n int(10);    multiplierOfTheValue int(10) const;  end-pi;  return multiplierOfTheValue * 2;end-proc;"
call is "names of more than 14 characters: fields, arrays, procedures, parameters; in any case of letters",run(f||s(long)),"DSPLY  6|DSPLY  N2|DSPLY  8"
call is "a field of a file is longer than 10 characters with its prefix",out(pax||s("dcl-f PAXPF usage(*input:*output) keyed prefix(P_);P_FLIGHT = 'FL0001';P_VOLUNTEER = 'Y';P_BOARDINGPS = 42;write PAXR;chain 'FL0001' PAXPF;dsply P_VOLUNTEER;dsply P_BOARDINGPS;")lr),"DSPLY  Y|DSPLY     42"
call is "and longer than 14",out(pax||s("dcl-f PAXPF usage(*input:*output) keyed prefix(PASSENGER_);PASSENGER_FLIGHT = 'FL0001';PASSENGER_VOLUNTEER = 'Y';write PAXR;chain 'FL0001' PAXPF;dsply passenger_volunteer;")lr),"DSPLY  Y"
call is "a refusal says a long name as the source wrote it",refuse(f||s("dcl-s totalCandidatesFound int(10);totalCandidatesFound = 'A';")lr)~subword(1,2) refuse(f||s("dcl-s x int(10);notDefinedAnywhere = 1;")lr),"BAD_OPERAND the UNDEFINED_LABEL notDefinedAnywhere is not defined"
call is "two long names with the same first 10 characters are two fields",run(f||s("dcl-s customerNumberOne int(10) inz(1);dcl-s customerNumberTwo int(10) inz(2);dsply %char(customerNumberOne + 10 * customerNumberTwo);")lr),"DSPLY  21"
call is "a long name between apostrophes is left as it is",run(f||s("dsply 'totalCandidatesFound';")lr),"DSPLY  totalCandidatesFound"
/* A7 */
mod="ctl-opt nomain;dcl-pr flAuthority ind extproc('FLAUTHORITY');  role char(10) const;end-pr;dcl-proc flAuthority export;  dcl-pi *n ind;    role char(10) const;  end-pi;  return role = 'ADMIN';end-proc;"
call is "CTL-OPT NOMAIN: a source of procedures is made, and as a program it ends at once",run(f||s(mod)),""
call is "NOMAIN with a calculation outside of a procedure",refuse(f||s(mod"dsply 'x';")),"BAD_DIRECTIVE the source has NOMAIN, and the operation DSPLY stands outside of a procedure"
call is "NOMAIN without a procedure",refuse(f||s("ctl-opt nomain;dcl-s a char(1);")),"NO_CODE the source has NOMAIN and no procedure"
/* B: sizes */
call is "a field of 8192 characters",run(f||s("dcl-s buf char(8192);buf = 'ABC';dsply %subst(buf:1:3);if %subst(buf:8190) = *blanks;  dsply 'blank';endif;dsply %char(%len(buf));dsply %char(%size(buf));")lr),"DSPLY  ABC|DSPLY  blank|DSPLY  8192|DSPLY  8192"
call is "characters of varying length, up to 8192",run(f||s("dcl-s v varchar(8192);dcl-s k int(10);for k = 1 to 100;  v += '0123456789';endfor;dsply %char(%len(v));dsply %subst(v : 991 : 10);")lr),"DSPLY  1000|DSPLY  0123456789"
call is "a field of more than 32,767 characters is refused by name",refuse(f||s("dcl-s buf char(40000);")lr),"BAD_OPERAND the length of BUF is 40000; it can be 1 to 32767"
call is "an array of more than 32,767 bytes: its elements",run(f||s("dcl-s rows char(80) dim(999);dcl-s k int(10);rows(1) = 'FIRST';rows(999) = 'LAST';dsply %trim(rows(1));dsply %trim(rows(999));if rows(500) = *blanks;  dsply 'blank';endif;for k = 1 to 999;  rows(k) = %char(k);endfor;dsply %trim(rows(998));dsply %char(%lookup('777' : rows));dsply %char(%elem(rows));")lr),"DSPLY  FIRST|DSPLY  LAST|DSPLY  blank|DSPLY  998|DSPLY  777|DSPLY  999"
call is "an array of numbers of more than 32,767 bytes begins with zeros",run(f||s("dcl-s big packed(15:2) dim(5000);dcl-s k int(10);dcl-s t packed(15:2);for k = 1 to 5000;  t += big(k);  big(k) = 1.5;endfor;dsply %char(t);for k = 1 to 5000;  t += big(k);endfor;dsply %char(t);")lr),"DSPLY  .00|DSPLY  7500.00"
call is "a program with more than 65,536 bytes of storage",run(f||s("dcl-s a char(100) dim(300);dcl-s b char(100) dim(300);dcl-s c char(100) dim(300);dcl-s d char(200) dim(1000);a(1) = 'x';b(300) = 'y';c(300) = 'z';d(1000) = 'd';dsply c(300);dsply d(1000);")lr),"DSPLY  z|DSPLY  d"
call is "a whole array of more than 32,767 bytes in an operation",refuse(f||s("dcl-s rows char(80) dim(999);clear rows;")lr)~subword(1,9),"NOT_MODELLED an operation on the whole array ROWS, which"
call is "first values for such an array",refuse(f||s("dcl-s rows char(80) dim(999) inz('x');rows(1) = 'a';")lr)~subword(1,4),"NOT_MODELLED INZ for the"
say .passed "passed," .failed "failed"
exit .failed>0
is: procedure; use arg what,got,want; if got==want then do; .local~passed=.passed+1; return; end; .local~failed=.failed+1; say "FAILED" what; say "   got " got; say "   want" want; return
s: procedure; use arg t; return t~changestr(";",";"||"0A"x)                      /* one statement on a line */
out: procedure; use arg text; signal on syntax name refusedOut; m=.AsmMachines~build("ibm-cl",text); m~run(3000000); if m~fault\==.nil then return m~fault~code m~fault~message; t=""; do l over m~environment~output~makearray; t=t"|"l~strip("T"); end; return t~substr(2)
refusedOut: f=faultFrom(condition("O")); return f~code f~message "(line" f~line")"
run: procedure; use arg text; signal on syntax name refusedRun; m=.AsmMachines~build("ibm-rpgle",text); m~run(3000000); if m~fault\==.nil then return m~fault~code m~fault~message; t=""; do l over m~environment~output~makearray; t=t"|"l~strip("T"); end; return t~substr(2)
refusedRun: f=faultFrom(condition("O")); return f~code f~message "(line" f~line")"
refusal: procedure; use arg text; signal on syntax name norefusal; m=.AsmMachines~build("ibm-cl",text); return "accepted"
norefusal: f=faultFrom(condition("O")); return f~code f~message
refuse: procedure; use arg text; signal on syntax name norefuse; m=.AsmMachines~build("ibm-rpgle",text); return "accepted"
norefuse: f=faultFrom(condition("O")); return f~code f~message
refusal3: procedure; use arg text; signal on syntax name norefusal3; m=.AsmMachines~build("ibm-rpg",text); return "accepted"
norefusal3: f=faultFrom(condition("O")); return f~code f~message
::requires "AsmMachines.cls"
