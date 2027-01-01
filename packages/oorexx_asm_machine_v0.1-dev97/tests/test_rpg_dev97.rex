/* Since dev97: arrays that come from a file and go into one (FROMFILE, TOFILE, the E line of RPG III), and ALT. */
nl="0A"x; passed=0; failed=0; h="**FREE"nl; on="*inlr=*on;"nl"return;"nl
call is "ALT of an array with CTDATA (taken and ignored in dev92 to dev96)",run(h"dcl-s a char(2) dim(3) ctdata perrcd(2);"nl"dcl-s b packed(3:0) dim(3) alt(a);"nl"dsply (a(1)+a(2)+a(3)+' '+%char(b(1))+' '+%char(b(2))+' '+%char(b(3)));"nl||on"**"nl"AA001BB002"nl"CC003"nl),"AABBCC 1 2 3"
call is "ALT of an array that has neither",run(h"dcl-s a char(2) dim(3);"nl"dcl-s b packed(3:0) dim(3) alt(a);"nl||on),"BAD_OPERAND"
fill="dcl-f tabs disk(20) usage(*output);"nl"dcl-ds r len(20) end-ds;"nl
d="     DARR              S              2A   DIM(5) PERRCD(3) FROMFILE(TABS)"nl
show="     C                   FOR       I = 1 TO 5"nl"     C                   EVAL      T = T + ARR(I) + '.'"nl"     C                   ENDFOR"nl"     C     T             DSPLY"nl"     C                   SETON                                        LR"nl; v="     DI                S             10I 0"nl"     DT                S             50A   VARYING"nl
call is "FROMFILE: three in a record",two(out("aabbcc","ddee"),"     FTABS      IT   F   20        DISK"nl||d||v||show),"aa.bb.cc.dd.ee."
call is "FROMFILE: fewer than the array has",two(out("aabb"),"     FTABS      IT   F   20        DISK"nl||d||v||show),"aa.bb.  .  .  ."
call is "FROMFILE: a full procedural file too",two(out("aabbcc","ddee"),"     FTABS      IF   F   20        DISK"nl||d||v||show),"aa.bb.cc.dd.ee."
n="     DNUM              S              5P 2 DIM(4) PERRCD(2) FROMFILE(TABS)"nl"     DALF              S              1A   DIM(4) ALT(NUM)"nl
sn="     C                   FOR       I = 1 TO 4"nl"     C                   EVAL      T = T + %CHAR(NUM(I)) + ALF(I) + '.'"nl"     C                   ENDFOR"nl"     C     T             DSPLY"nl"     C                   SETON                                        LR"nl
call is "numbers stand zoned, and ALT gives pairs",two(out("00150A0125}B","00001C00002D"),"     FTABS      IT   F   20        DISK"nl||n||v||sn),"1.50A.-12.50B..01C..02D."
call is "TOFILE into a combined file: the elements replace what was read",three(out("aabbcc","ddee"),"     FTABS      CT   F   20        DISK"nl||d~changestr("FROMFILE(TABS)","FROMFILE(TABS)"nl"     D                                     TOFILE(TABS)")||v"     C                   EVAL      ARR(2) = 'XX'"nl"     C                   EVAL      ARR(5) = 'YY'"nl||show),"aa.XX.cc.dd.YY./[aaXXcc]/[ddYY]"
call is "TOFILE into an output file, packed",three("**FREE"nl||on,"     FTABS      O    F   20        DISK"nl"     DN                S              3P 0 DIM(3) PERRCD(2) TOFILE(TABS)"nl"     D                                     EXTFMT(S)"nl"     C                   Z-ADD     7             N"nl"     C                   SETON                                        LR"nl),"[007007]/[007]"
call is "without LR nothing is written",three("**FREE"nl||on,"     FTABS      O    F   20        DISK"nl"     DN                S              3P 0 DIM(3) PERRCD(2) TOFILE(TABS)"nl"     C                   RETURN"nl),""
call is "a sequence that is not kept: status 120",two(out("aaccbb"),"     FTABS      IT   F   20        DISK"nl||d~changestr("FROMFILE(TABS)","FROMFILE(TABS)"nl"     D                                     ASCEND")||v||show),"MESSAGE"
call is "entries that do not fit into the record",two(out("aa"),"     FTABS      IT   F    5        DISK"nl||d||v||show),"DOES_NOT_FIT"
call is "a file that is not there",run("     DARR              S              2A   DIM(5) FROMFILE(NONE)"nl"     C                   SETON                                        LR"nl),"UNDEFINED_LABEL"
e3="     FTABS    IT  F      20            DISK"nl"     E    TABS            ARR     3   5  2"nl"     C           1         DO   5         I       20"nl"     C           ARR,I     DSPLY"nl"     C                     END"nl"     C                     SETON                     LR"nl
call is "RPG III: the E line names the file in columns 11 to 18",two(out("aabbcc","ddee"),e3,"CRTRPGPGM"),"aa/bb/cc/dd/ee"
call is "RPG III: and the one it goes to in 19 to 26",three(out("aabbcc","ddee"),"     FTABS    CT  F      20            DISK"nl"     E    TABS    TABS    ARR     3   5  2"nl"     C                     MOVE 'ZZ'      ARR,4"nl"     C                     SETON                     LR"nl,"CRTRPGPGM"),"[aabbcc]/[ZZee]"
call is "ASCEND and data out of sequence",run(h"dcl-s a char(1) dim(3) ctdata perrcd(3) ascend;"nl||on"**"nl"ACB"nl),"BAD_DIRECTIVE"
call is "DESCEND with equal ones",run(h"dcl-s a packed(1:0) dim(4) ctdata perrcd(4) descend;"nl"dsply %char(a(4));"nl||on"**"nl"331}"nl),"0"
call is "RTNPARM: %PARMS and %PARMNUM are one higher",run(h"dsply f(1);"nl||on"dcl-proc f;"nl"dcl-pi *n char(3) rtnparm;"nl" a int(10) value;"nl" b int(10) value options(*nopass);"nl"end-pi;"nl"if %parms>=%parmnum(b);"nl"return 'b';"nl"endif;"nl"return %char(%parms())+%char(%parmnum(a))+%char(%parmnum(b));"nl"end-proc;"nl),"223"
call is "keywords on lines of their own",run("     D ARR             S              2A   DIM(5)"nl"     D                                     INZ('ab')"nl"      * a comment between them"nl"     D Q               DS                  QUALIFIED"nl"     D  X                             3A   INZ('x"||"+"nl"     D                                     yz')"nl"     DP                PR"nl"     D  A                             2A"nl"     D                                     CONST"nl"     C     ARR(5)        DSPLY"nl"     C     Q.X           DSPLY"nl"     C                   CALLP     P('zz')"nl"     C                   SETON                                        LR"nl"     PP                B"nl"     DP                PI"nl"     D  A                             2A   CONST"nl"     C     A             DSPLY"nl"     P                 E"nl),"ab/xyz/zz"
/* ---- CLEAR and RESET of a record format ---- */
v="cno=5;"nl"name='x';"nl"bal=3;"nl; sh="dsply (%char(cno)+name+%char(bal));"nl; w="write custr;"nl
call is "CLEAR of a format that is written",cust("dcl-f cust usage(*output) keyed;"nl||v||w"clear custr;"nl||sh),"0          .00"
call is "CLEAR *NOKEY",cust("dcl-f cust usage(*output) keyed;"nl||v||w"clear *nokey custr;"nl||sh),"5          .00"
call is "a format that the program does not output: nothing happens",cust("dcl-f cust keyed;"nl||v"clear custr;"nl||sh),"5x         3.00"
call is "and with *ALL",cust("dcl-f cust keyed;"nl||v"clear *all custr;"nl||sh),"0          .00"
call is "*NOKEY *ALL",cust("dcl-f cust keyed;"nl||v"clear *nokey *all custr;"nl||sh),"5          .00"
call is "RESET *ALL",cust("dcl-f cust keyed;"nl||v"reset *all custr;"nl||sh),"0          .00"
call is "fixed form",cust("     FCUST      O    E           K DISK"nl"     C                   EVAL      NAME = 'x'"nl"     C                   EVAL      CNO = 4"nl"     C                   WRITE     CUSTR"nl"     C     *NOKEY        CLEAR     *ALL          CUSTR"nl"     C                   EVAL      NAME = %TRIM(NAME) + %CHAR(CNO)"nl"     C     NAME          DSPLY"nl,""),"4"
call is "*NOKEY of something else",cust("dcl-s x char(2);"nl"clear *nokey x;"nl),"BAD_OPERAND"
scr="/* CRTDSPF: SCR */"nl"     A          R ASK"nl"     A  40        NAME          10A  B  3 12"nl"     A            IN             5S 0I  4 12"nl"     A            MSG           10A  O  5 12"nl
call is "a display format: the fields that go out, and the indicators of its fields",run("PGM"nl"CALL PROG"nl"ENDPGM"nl||scr"/* CRTBNDRPG: PROG */"nl||h"dcl-f scr workstn;"nl"name='n';"nl"in=4;"nl"msg='m';"nl"*in40=*on;"nl"*in41=*on;"nl"clear ask;"nl"dsply ('<'+%trim(name)+%trim(msg)+'>'+%char(in)+*in40+*in41);"nl"clear *all ask;"nl"dsply %char(in);"nl||on,"ibm-cl"),"<>401/0"
/* ---- everyday things that were refused or wrong ---- */
call is "CLOSE *ALL and %OPEN",cust("dcl-f cust usage(*input) usropn;"nl"open cust;"nl"close *all;"nl"dsply ('>'+%char(%open(cust)));"nl),">0"
call is "UNLOCK of a file",cust("dcl-f cust usage(*update:*output) keyed;"nl||v||w"chain 1 custr;"nl"unlock cust;"nl"dsply 'u';"nl),"u"
call is "RESET with *INZSR: the value behind it",run(h"dcl-s a char(3) inz('abc');"nl"dcl-s n packed(5:2) dim(2) inz(1);"nl"dcl-ds d;"nl" x char(2) inz('x');"nl"end-ds;"nl"dcl-s y varchar(5);"nl"a='q';"nl"n(2)=9;"nl"x='';"nl"y='';"nl"reset a;"nl"reset n;"nl"reset d;"nl"reset y;"nl"dsply (a+%char(n(2))+x+y+'.');"nl||on"begsr *inzsr;"nl"a='inz';"nl"n(2)=4;"nl"x='zz';"nl"y='why';"nl"endsr;"nl),"inz4.00zzwhy."
call is "RESET without *INZSR",run(h"dcl-s a char(3) inz('abc');"nl"a='q';"nl"reset a;"nl"dsply a;"nl||on),"abc"
call is "%SPLIT into DIM(*AUTO)",run(h"dcl-s a varchar(10) dim(*auto:10);"nl"a=%split('a,b,c':',');"nl"dsply (%char(%elem(a))+a(3));"nl"a=%split('z':',');"nl"dsply %char(%elem(a));"nl||on),"3c/1"
call is "memcpy, memset and sleep",run(h"dcl-pr memcpy pointer extproc('memcpy');"nl" a pointer value;"nl" b pointer value;"nl" n uns(10) value;"nl"end-pr;"nl"dcl-pr fill pointer extproc('memset');"nl" a pointer value;"nl" b int(10) value;"nl" n uns(10) value;"nl"end-pr;"nl"dcl-pr sleep uns(10) extproc('sleep');"nl" s uns(10) value;"nl"end-pr;"nl"dcl-s x char(5) inz('.....');"nl"dcl-s y char(5) inz('abcde');"nl"memcpy(%addr(x):%addr(y)+1:2);"nl"dsply x;"nl"fill(%addr(x):64:3);"nl"dsply ('<'+x+'>');"nl"sleep(60);"nl||on),"bc.../<   ..>"
print="ctl-opt;"nl"dcl-f qsysprt printer(20) oflind(full);"nl"dcl-s full ind;"nl"dcl-ds l len(20);"nl" t char(6) pos(1);"nl"end-ds;"nl"dcl-s i int(10);"nl"for i=1 to 61;"nl"t=%char(i);"nl"write qsysprt l;"nl"if full;"nl"dsply ('full at '+%char(i));"nl"leave;"nl"endif;"nl"endfor;"nl
call is "WRITE of a printer file with a structure, and OFLIND(name)",run(h||print||on),"full at 60"
say passed "passed," failed "failed"; exit failed>0
is: parse arg what,got,want; if got==want then passed=passed+1; else do; failed=failed+1; say "FAILED" what; say "   got " got; say "   want" want; end; return
out: t=h||fill; do i=1 to arg(); t=t"r='"arg(i)"';"nl"write tabs r;"nl; end; return t||on
pgm: return "PGM"nl"CALL P1"nl"CALL P2"nl||copies("CALL P3"nl,arg(1))"ENDPGM"nl"/* CRTPF: TABS */"nl"     A          R TABSR"nl"     A            DATA          20A"nl
two: cmd="CRTBNDRPG"; if arg(3,"E") then cmd=arg(3); return run(pgm(0)"/* CRTBNDRPG: P1 */"nl||arg(1)"/*" cmd": P2 */"nl||arg(2),"ibm-cl")
three: cmd="CRTBNDRPG"; if arg(3,"E") then cmd=arg(3); return run(pgm(1)"/* CRTBNDRPG: P1 */"nl||arg(1)"/*" cmd": P2 */"nl||arg(2)"/* CRTBNDRPG: P3 */"nl||h"dcl-f tabs keyed(*no);"nl,"ibm-cl")
cust: if arg(2,"E") then x="     C                   SETON                                        LR"nl; else x=on; p=arg(1); if \arg(2,"E") then p=h||p
  return run("PGM"nl"CALL PROG"nl"ENDPGM"nl"/* CRTPF: CUST */"nl"     A          R CUSTR"nl"     A            CNO            5S 0"nl"     A            NAME          10A"nl"     A            BAL            7P 2"nl"     A          K CNO"nl"/* CRTBNDRPG: PROG */"nl||p||x,"ibm-cl")
run: procedure
  parse arg source,chip
  nl="0A"x; signal on syntax name off; if chip=="" then chip="ibm-rpgle"
  source=source~changestr("dcl-f tabs keyed(*no);"nl,"dcl-f tabs disk(20);"nl"dcl-ds r len(20) end-ds;"nl"read tabs r;"nl"dow not %eof(tabs);"nl"dsply ('['+%trim(r)+']');"nl"read tabs r;"nl"enddo;"nl"*inlr=*on;"nl)
  m=.AsmMachines~build(chip,source); m~run(900000); o=""
  do l over m~environment~output~makearray(nl); if l~left(7)=="DSPLY  " then o=o"/"l~substr(8); end
  if m~fault\==.nil then o=o"/"m~fault~code; return o~substr(2)
off: f=faultFrom(condition("O")); if f==.nil then return "INTERNAL" condition("O")~message condition("O")~position; if wordpos(f~code,"BAD_DIRECTIVE BAD_OPERAND NOT_MODELLED DOES_NOT_FIT UNDEFINED_LABEL")>0 then return f~code; return f~code f~message f~line
::requires "AsmMachines.cls"
