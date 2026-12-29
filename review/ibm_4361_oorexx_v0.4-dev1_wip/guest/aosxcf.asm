AOSXCF   TITLE 'AOSXCF: MEMBERSHIP IN A SYSPLEX, AND TAKEOVER'
***********************************************************************
* RUNS ON EVERY SYSTEM AS A STARTED TASK. EVERY SECOND IT PUTS ITS TIME
* INTO A LIST OF THE COUPLING FACILITY AND LOOKS AT THE OTHERS.
* WHO IS SILENT TOO LONG IS CUT OFF BY THE HARDWARE; THEN, AND ONLY
* THEN, JES2 HERE IS TOLD TO TAKE HIS WORK. A SYSTEM THAT FINDS ITSELF
* CUT OFF STOPS IN WAIT STATE 0A2.
* IT ALSO MAKES THE LOCKS OF MVS (ENQ) HOLD FOR ALL SYSTEMS, WHEN IT IS
* TOLD TO:   S AOSXCF,LOCKS=GLOBAL     F AOSXCF,GLOBAL
* AND BACK:  F AOSXCF,LOCAL            (LOCAL,FORCE WITH OTHERS THERE)
* HOW IT IS: F AOSXCF,STATUS           GOODBYE: P AOSXCF
* DD RULES SAYS WHICH NAMES COUNT:  GLOBAL|LOCAL QNAME RNAME  (THE
* RNAME MAY END IN *). THE FIRST LINE THAT FITS IS TAKEN. WITHOUT ONE
* A NAME WITH SCOPE SYSTEMS IS GLOBAL, ANY OTHER LOCAL. GLOBAL RULES
* MAY NAME FOUR DIFFERENT QNAMES.
* ON A MACHINE WITHOUT A SYSPLEX IT SAYS SO AND ENDS.
* THE ORDERS ARE THOSE OF DOCS/SYSPLEX.MD.
* ARCHITECTURE: TOM DYER. CODE: CLAUDE (OPUS 5.6), 29 DECEMBER 2026.
***********************************************************************
GNSLOTS  EQU   32
GNSUS    EQU   32
MAXRULES EQU   16
RULE     DSECT
RACT     DS    C                   G OR L
RLEN     DS    X
RGEN     DS    X
         DS    X
RQ       DS    CL8
RN       DS    CL44
RULELEN  EQU   *-RULE
WS       DSECT
WBLK     DS    0XL48
WSTRUC   DS    CL8
WNAMEA   DS    A
WNAMEL   DS    H
WMODE    DS    X
WREASON  DS    X
         DS    2F
WNUMBER  DS    F
WANSWER  DS    F
         DS    F
WOWNER   DS    F
         DS    D
WSAVE    DS    XL20                13, 14, 15, 0, 1 ON ENTRY
WJUDGE   DS    4F
WLINK    DS    F
WSLOT    DS    F
WHO      DS    F
WWANT    DS    F
WFIRST   DS    X
         DS    X
WRLEN    DS    X
         DS    X
WTEXT    DS    CL44
WWTO     DS    0F,XL96
WNAME    DS    CL264
WNEW     DS    XL256
WNEW2    DS    XL256
         DS    0D
WSIZE    EQU   *-WS
VNSLOTS  EQU   40
VNFILES  EQU   16
SLOT     DSECT
SCODE    DS    XL26
SCODEL   EQU   *-SCODE
SBASE    DS    A
SACB     DS    A
SASCB    DS    A
SAMBL    DS    A
SFILE    DS    A
SWORK    DS    A
SGEN     DS    F
SLOTL    EQU   *-SLOT
VFILE    DSECT
VFNAME   DS    CL44
VFBIT    DS    F
VFBYTE   DS    A
VFGEN    DS    F
VFMASK   DS    X
         DS    XL7
VFILEL   EQU   *-VFILE
VWORK    DSECT
VWNAME   DS    CL44
VWSAVE   DS    18F
VWLINK   DS    A
VWRPLS   DS    8A
VWENQ    DS    3F
VWORKL   EQU   *-VWORK
VB       DSECT
VBSTRUC  DS    CL8
VBNAMEA  DS    A
VBNAMEL  DS    H
VBMODE   DS    X
VBREASON DS    X
VBDATA   DS    A
VBROOM   DS    F
VBNUMBER DS    F
         DS    5F
AOSXCF   CSECT
         STM   14,12,12(13)
         BALR  12,0
         USING *,12
         ST    13,SAVE+4
         LA    13,SAVE
         L     2,0(1)              PARM
         LH    3,0(2)
         LTR   3,3
         BZ    NOPARM
         CLI   2(2),C'G'
         BNE   NOPARM
         MVI   WANTED,1
NOPARM   BAL   10,RULES
         EXTRACT COMMAD,'S',FIELDS=(COMM)
         MODESET KEY=ZERO,MODE=SUP
         SYSEVENT DONTSWAP
         L     1,16                CVT
         L     1,196(1)            SMCA
         MVC   MYSID,16(1)
         L     7,COMMAD
         L     8,4(7)              CIB OF THE START
         LTR   8,8
         BZ    NOCIB
         QEDIT ORIGIN=4(7),BLOCK=(8)
NOCIB    QEDIT ORIGIN=4(7),CIBCTR=1
*  WHO AM I
         MVI   MODE,0
         BAL   10,IDENT
         MVC   MYNUM,NUMBER
         MVC   BLOCK(8),LISTNAME
         MVI   MODE,2
         MVC   NUMBER,=F'64'
         LA    1,BLOCK
         DC    X'8310',S(X'C02')   ALLOCATE, OR FIND IT THERE
         BC    3,FAILED
         MVC   BLOCK(8),LOCKNAME
         MVI   MODE,1
         MVC   NUMBER,=F'16384'
         LA    1,BLOCK
         DC    X'8310',S(X'C02')
         BC    3,FAILED
         MVC   NUMBER,MYNUM        WHAT I LEFT BEHIND IN A FORMER LIFE
         XC    BLOCK+12(2),BLOCK+12
         LA    1,BLOCK
         DC    X'8310',S(X'C12')
         BAL   10,BEAT             MY TIME FIRST,
         MVI   MODE,64
         BAL   10,IDENT            THEN I AM PRESENT
         MVC   W001+13(4),MYSID
         L     2,MYNUM
         BAL   10,DECIMAL
         MVC   W001+45(2),TWO
         WTO   MF=(E,W001)
         CLI   WANTED,1
         BNE   LOOP
         BAL   10,GOGLOBAL
*  EVERY SECOND
LOOP     BAL   10,BEAT
         MVI   MODE,0
         BAL   10,IDENT
         MVC   MASK,ANSWER
         MVC   NOW,TIME
         LA    2,1                 MEMBER
         LA    3,TABLE             HIS NAME, AND WHEN TO TAKE HIS WORK
         L     4,MASK
         XC    OTHERS,OTHERS
EACH     C     2,MYNUM
         BE    NEXT
         LR    5,4
         N     5,=F'1'
         BZ    ABSENT
         ST    2,OTHERS
         BAL   10,READ
         BNZ   NEXT                HE HAS NOT SAID ANYTHING YET
         CLC   0(4,3),DATA
         BE    KNOWN
         MVC   0(4,3),DATA
         MVC   W002+13(4),DATA
         BAL   10,DECIMAL
         MVC   W002+45(2),TWO
         WTO   MF=(E,W002)
KNOWN    L     5,NOW               UNITS OF 1.05 SECONDS
         S     5,DATA+8
         C     5,SILENT
         BL    NEXT
         MVC   BLOCK(8),LISTNAME
         ST    2,NUMBER
         LA    1,BLOCK
         DC    X'8310',S(X'C05')   FENCE
         BNZ   NEXT                SOMEBODY ELSE WAS FASTER
         MVC   BLOCK(8),LOCKNAME   WHAT HE HAD LOCKED IS FREE
         ST    2,NUMBER
         XC    BLOCK+12(2),BLOCK+12
         LA    1,BLOCK
         DC    X'8310',S(X'C12')
         L     5,DATA+8
         A     5,PATIENCE
         ST    5,4(3)
         MVC   W010+13(4),0(3)
         WTO   MF=(E,W010)
         B     NEXT
*  NOT PRESENT: HAS HE BEEN HERE, AND IS HIS WORK MINE
ABSENT   CLI   0(3),0
         BE    NEXT
         ICM   5,15,4(3)
         BNZ   TAKEOVER
         MVC   W003+13(4),0(3)
         WTO   MF=(E,W003)
         XC    0(8,3),0(3)
         B     NEXT
*  HE MAY HAVE DIED WITH THE LOCK OF THE JES2 CHECKPOINT. MY JES2 WAITS
*  FOR IT FOR EVER THEN, AND FORGETS EVERY $E SYS THAT IS GIVEN TO IT.
*  IT HEARS RESET ONLY WHILE IT WAITS: SO SAY IT SEVERAL TIMES
TAKEOVER C     5,NOW
         BNH   MINENOW
         S     5,NOW
         N     5,=F'3'
         C     5,=F'2'
         BNE   NEXT                JES2 WOULD NOT BELIEVE $E SYS YET
         MVC   UNLOCK+17(4),0(3)
         MVC   WORKCMD(24),UNLOCK
         SR    0,0
         LA    1,WORKCMD
         SVC   34
         B     NEXT
MINENOW  DS    0H
         MVC   COMMAND+11(4),0(3)
         MVC   W011+13(4),MYSID
         MVC   W011+42(4),0(3)
         WTO   MF=(E,W011)
         MVC   WORKCMD(20),COMMAND
         SR    0,0
         LA    1,WORKCMD
         SVC   34
         BAL   10,DELETE
         XC    0(8,3),0(3)
NEXT     SRL   4,1
         LA    3,8(3)
         LA    2,1(2)
         C     2,=F'32'
         BNH   EACH
*  THE OPERATOR
         L     7,COMMAD
         L     8,4(7)
         LTR   8,8
         BZ    SLEEP
         CLI   CIBVERB-CIB(8),CIBSTOP
         BE    LEAVE
         MVC   WORD,CIBDATA-CIB(8)
         LH    3,CIBDATLN-CIB(8)
         CLI   CIBVERB-CIB(8),CIBMODFY
         BNE   MODEND
         CLI   WORD,C'G'
         BNE   MODLOC
         BAL   10,GOGLOBAL
         B     MODEND
MODLOC   CLI   WORD,C'L'
         BNE   MODSTAT
         CH    3,=H'5'
         BH    MODFORCE            LOCAL,F
         L     1,OTHERS
         LTR   1,1
         BZ    MODFORCE
         WTO   MF=(E,W022)
         B     MODEND
MODFORCE BAL   10,GOLOCAL
         B     MODEND
MODSTAT  BAL   10,STATUS
MODEND   QEDIT ORIGIN=4(7),BLOCK=(8)
SLEEP    BAL   10,TEND
         LTR   1,1
         BNZ   NAP
         STIMER WAIT,BINTVL=ONE
         B     LOOP
NAP      STIMER WAIT,BINTVL=TENTH  SOMEBODY WAITS FOR A LOCK
         B     LOOP
LEAVE    QEDIT ORIGIN=4(7),BLOCK=(8)
         BAL   10,GOLOCAL
         MVI   MODE,32
         BAL   10,IDENT
         L     2,MYNUM
         BAL   10,DELETE
         WTO   'AOSX004I THIS SYSTEM HAS LEFT THE SYSPLEX'
RETURN   MODESET KEY=NZERO,MODE=PROB
         L     13,SAVE+4
         LM    14,12,12(13)
         SR    15,15
         BR    14
FAILED   WTO   'AOSX009E THE COUPLING FACILITY REFUSES'
         BAL   10,GOLOCAL
         B     RETURN
NOPLEX   WTO   'AOSX008I THIS MACHINE IS NOT IN A SYSPLEX'
         B     RETURN
*  LOCKS FOR ALL SYSTEMS. THE CODE IS IN FIXED COMMON STORAGE: FIRST
*  THE DOORS OF SVC 56 AND 48 ARE CHANGED, THEN WHAT IS HELD IS TAKEN
GOGLOBAL ST    10,BACK
         ICM   9,15,AREA
         BNZ   HAVEAREA
         L     5,=A(GRSEND-GRS)
         GETMAIN RU,LV=(5),SP=245
         LR    9,1
         ST    9,AREA
         LR    2,1
         LR    3,5
         L     4,=A(GRS)
         MVCL  2,4
         USING GRS,9
         LA    2,GRULES
         LA    3,MAXRULES*RULELEN
         L     4,=A(MYRULES)
         LR    5,3
         MVCL  2,4
         MVC   GNRULES,NRULES
         MVC   GQTAB,QTAB
         L     1,X'224'            MY ASCB
         ST    1,GOWNASCB
HAVEAREA CLI   GMODE,1
         BE    ISGLOBAL
         L     1,16
         L     1,200(1)            SCVT
         L     2,132(1)            SVC TABLE
         ST    2,SVCTAB
         MVC   GORIG56,56*8(2)
         MVC   GORIG48,48*8(2)
         MVI   GMODE,1
         LA    1,ENQFE
         ST    1,56*8(2)
         LA    1,DEQFE
         ST    1,48*8(2)
         LA    15,SCAN
         BALR  14,15
         LTR   15,15
         BZ    VSMON
         MVC   W023+13(44),GNAME+8
         WTO   MF=(E,W023)
         BAL   10,GOLOCAL
         L     10,BACK
         BR    10
*  AND THE DOOR OF VSAM: THE ENTRY OF IDA019L1 IN THE DIRECTORY OF
*  MODULES IN USE. FILES OPENED FROM NOW ON COME THROUGH VSM
VSMON    ICM   8,15,VAREA
         BNZ   VSMHAVE
         L     5,=A(VSMEND-VSM)
         GETMAIN RU,LV=(5),SP=245
         LR    8,1
         ST    8,VAREA
         LR    2,1
         LR    3,5
         L     4,=A(VSM)
         MVCL  2,4
         USING VSM,8
         LOAD  EP=IDA019L1         SO THAT ITS ENTRY STAYS
         L     2,16
         L     1,188(2)            CVTQLPAQ
         L     1,0(1)
VSMFIND  LA    1,0(1)
         LTR   1,1
         BZ    VSMNONE
         CLC   8(8,1),=CL8'IDA019L1'
         BE    VSMCDE
         L     1,0(1)
         B     VSMFIND
VSMCDE   ST    1,VCDE
         MVC   VORIG,16(1)
         L     1,560(2)            GDA
         L     3,16(1)             PRIVATE STORAGE BEGINS
         AL    3,20(1)             AND SO LONG IT IS
         ST    3,VLIMIT
         LA    1,GRULES
         ST    1,VRULES
         MVC   VNRULES,GNRULES
         LA    1,VSLOTS
         ST    1,VNEXT
         LRA   1,VBITS
         ST    1,BLOCK+16
         MVC   NUMBER,=F'64'
         LA    1,BLOCK
         DC    X'8310',S(X'C03')   MY VALIDITY BITS
         MVC   BLOCK(8),VCACHE
         MVI   MODE,3
         MVC   NUMBER,=F'1024'
         XC    BLOCK+12(2),BLOCK+12
         LA    1,BLOCK
         DC    X'8310',S(X'C02')
VSMHAVE  ICM   1,15,VCDE
         BZ    VSMNONE
         L     2,SVCTAB
         MVC   VOLD249,249*8(2)
         LA    3,VSMSVC
         ST    3,249*8(2)
         MVC   249*8+4(4,2),56*8+4(2)   TYPE 2, AS ENQ
         MVI   VON,1
         LA    3,VSMFE
         ST    3,16(1)
         DROP  8
VSMNONE  DS    0H
ISGLOBAL WTO   MF=(E,W021)
         L     10,BACK
         BR    10
*  AND BACK. NOBODY IS LEFT WAITING; THE CODE STAYS FOR WHO IS IN IT
GOLOCAL  ST    10,BACK2
         ICM   9,15,AREA
         BZ    LOCDONE
         CLI   GMODE,1
         BNE   LOCDONE
         ICM   8,15,VAREA
         BZ    VSMOFF
         USING VSM,8
         ICM   1,15,VCDE
         BZ    VSMOFF
         MVC   16(4,1),VORIG
         MVI   VON,0
         L     2,SVCTAB
         MVC   249*8(8,2),VOLD249
         DROP  8
VSMOFF   MVI   GMODE,0
         L     2,SVCTAB
         MVC   56*8(4,2),GORIG56
         MVC   48*8(4,2),GORIG48
         BAL   10,TEND
         LA    15,DROPALL
         BALR  14,15
LOCDONE  WTO   MF=(E,W024)
         L     10,BACK2
         BR    10
STATUS   ST    10,BACK2
         ICM   9,15,AREA
         BZ    STATLOC
         CLI   GMODE,1
         BNE   STATLOC
         LM    2,4,GCOUNTS
         CVD   2,DOUBLE
         OI    DOUBLE+7,15
         UNPK  W025+34(8),DOUBLE
         CVD   3,DOUBLE
         OI    DOUBLE+7,15
         UNPK  W025+57(8),DOUBLE
         CVD   4,DOUBLE
         OI    DOUBLE+7,15
         UNPK  W025+76(8),DOUBLE
         WTO   MF=(E,W025)
         L     10,BACK2
         BR    10
STATLOC  WTO   MF=(E,W024)
         L     10,BACK2
         BR    10
*  ONCE A ROUND: WAKE WHO WAITS, AND EVERY SECOND ROUND LOOK FOR LOCKS
*  THAT NOBODY HAS ANY MORE. REGISTER 1: SOMEBODY WAITS
TEND     SR    1,1
         ICM   9,15,AREA
         BZR   10
         LA    3,GSLOTS
         LA    4,GNSLOTS
         SR    6,6
TEND1    ICM   5,15,4(3)           HIS ASCB
         BZ    TEND2
         LA    6,1
         LR    11,3
         LA    2,GERRET
         POST  (11),0,ASCB=(5),ERRET=(2),MF=(E,POSTL)
TEND2    LA    3,8(3)
         BCT   4,TEND1
         CLI   GMODE,1
         BNE   TEND3
         LM    0,1,NOW
         SL    0,SWEPT             THE CLOCK HAS NO SIGN
         CL    0,=F'2'
         BL    TEND3
         MVC   SWEPT,NOW
         LA    15,SWEEP
         BALR  14,15
TEND3    LR    1,6
         BR    10
         DROP  9
*  THE RULES:  GLOBAL|LOCAL QNAME RNAME
RULES    ST    10,BACK
         L     3,=A(MYRULES)
         SR    4,4
         OPEN  (RULEDD,(INPUT))
         TM    RULEDD+48,X'10'
         BZ    RULEND2
RULEGET  GET   RULEDD,CARD
         CLI   CARD,C'*'
         BE    RULEGET
         CLI   CARD,C' '
         BE    RULEGET
         USING RULE,3
         XC    RULE(RULELEN),RULE
         MVC   RACT,CARD
         LA    1,CARD
         BAL   11,SKIPWORD
         MVC   RQ,BLANKS
         LA    2,RQ
RULEQ    CLI   0(1),C' '
         BE    RULEQ2
         MVC   0(1,2),0(1)
         LA    1,1(1)
         LA    2,1(2)
         B     RULEQ
RULEQ2   LA    1,1(1)
         CLI   0(1),C' '
         BE    RULEQ2
         MVC   RN,BLANKS
         LA    2,RN
         SR    5,5
RULER    CLI   0(1),C' '
         BE    RULEDONE
         CLI   0(1),C'*'
         BE    RULEGEN
         MVC   0(1,2),0(1)
         LA    1,1(1)
         LA    2,1(2)
         LA    5,1(5)
         B     RULER
RULEGEN  MVI   RGEN,1
RULEDONE STC   5,RLEN
*  ENQ ASKS THE FACILITY ONLY FOR SCOPE SYSTEMS, AND FOR QNAMES THAT
*  STAND IN THIS TABLE
         CLI   RACT,C'G'
         BNE   RULEQT9
         LA    1,QTAB
RULEQT1  CLC   0(8,1),RQ
         BE    RULEQT9
         CLI   0(1),0
         BE    RULEQT2
         LA    1,8(1)
         C     1,=A(QTAB+32)
         BL    RULEQT1
         MVC   W026+40(8),RQ
         WTO   MF=(E,W026)
         B     RULEQT9
RULEQT2  MVC   0(8,1),RQ
RULEQT9  DS    0H
         LA    3,RULELEN(3)
         LA    4,1(4)
         C     4,=A(MAXRULES)
         BL    RULEGET
         DROP  3
RULEND   CLOSE (RULEDD)
RULEND2  ST    4,NRULES
         L     10,BACK
         BR    10
SKIPWORD CLI   0(1),C' '
         BE    SKIPBL
         LA    1,1(1)
         B     SKIPWORD
SKIPBL   LA    1,1(1)
         CLI   0(1),C' '
         BE    SKIPBL
         BR    11
*  CUT OFF: NOTHING MORE FROM THIS SYSTEM
CUT      CLI   REASON,4
         BE    NOPLEX
         CLI   REASON,1
         BNE   FAILED              THE STRUCTURE IS LOST, I AM NOT
         LPSW  DEAD
         CNOP  0,8
DEAD     DC    X'000A0000000000A2'
*  THE ORDERS. REGISTER 10 RETURNS, 2 IS A MEMBER
IDENT    MVC   BLOCK(8),LISTNAME
         LA    1,BLOCK
         DC    X'8310',S(X'C01')
         BC    1,CUT
         BR    10
BEAT     MVC   DATA(4),MYSID
         STCK  DATA+8
         MVC   KEY,MYNUM
         BAL   11,ENTRY
         MVI   MODE,64             IN PLACE OF MY LAST ONE
         DC    X'8310',S(X'C20')
         BC    1,CUT
         BR    10
READ     ST    2,KEY
         BAL   11,ENTRY
         DC    X'8310',S(X'C22')
         BC    1,CUT
         BR    10
DELETE   ST    2,KEY
         BAL   11,ENTRY
         DC    X'8310',S(X'C23')
         BC    1,CUT
         BR    10
ENTRY    MVC   BLOCK(8),LISTNAME
         LA    1,KEY
         ST    1,BLOCK+8
         MVC   BLOCK+12(2),=H'4'
         MVI   MODE,0
         LA    1,DATA
         ST    1,BLOCK+16
         MVC   BLOCK+20(4),=F'16'
         XC    NUMBER,NUMBER       LIST 0
         LA    1,BLOCK
         BR    11
DECIMAL  CVD   2,DOUBLE
         OI    DOUBLE+7,15
         UNPK  TWO,DOUBLE
         BR    10
*
SAVE     DC    18F'0'
DOUBLE   DS    D
BLOCK    DC    XL48'00'
MODE     EQU   BLOCK+14
REASON   EQU   BLOCK+15
NUMBER   EQU   BLOCK+24,4
ANSWER   EQU   BLOCK+28,4
TIME     EQU   BLOCK+40,8
DATA     DC    XL16'00'
NOW      DS    D
KEY      DS    F
MASK     DS    F
MYNUM    DS    F
MYSID    DS    CL4
COMMAD   DS    F
ONE      DC    F'100'              ONE SECOND
TENTH    DC    F'10'
WANTED   DC    X'00'
WORD     DS    CL8
OTHERS   DC    F'0'                SOMEBODY ELSE IS PRESENT
AREA     DC    A(0)                THE COPY OF GRS IN COMMON STORAGE
VAREA    DC    A(0)                AND THAT OF VSM
SVCTAB   DS    A
SWEPT    DC    2F'0'
BACK     DS    A
BACK2    DS    A
LOCKNAME DC    CL8'SYSLOCKS'
BLANKS   DC    CL44' '
CARD     DS    CL80
NRULES   DC    F'0'
QTAB     DC    XL32'0'
W026     WTO   'AOSX026E TOO MANY QNAMES, NOT KEPT: ........',MF=L
POSTL    DS    0F
         POST  0,ASCB=0,ERRET=0,MF=L
W021     WTO   'AOSX021I LOCKS HOLD FOR ALL SYSTEMS NOW',MF=L
W022     WTO   'AOSX022E OTHERS ARE THERE: F AOSXCF,LOCAL,FORCE',MF=L
W023     WTO   'AOSX023E ............................................  X
               IS HELD HERE AND ELSEWHERE',MF=L
W024     WTO   'AOSX024I LOCKS HOLD FOR THIS SYSTEM ONLY',MF=L
W025     WTO   'AOSX025I GLOBAL. LOCKS ASKED: ........ TOLD TO WAIT: ..X
               ...... SWEPT UP: ........',MF=L
SILENT   DC    F'6'                SO LONG NOTHING: CUT OFF
PATIENCE DC    F'24'               AFTER HIS LAST WORD: TAKE HIS WORK
LISTNAME DC    CL8'SYSPLEX'
COMMAND  DC    H'15',H'0',CL16'$E SYS,....'
UNLOCK   DC    H'21',H'0',CL20'$E SYS,RESET=....'
WORKCMD  DS    CL24
TWO      DS    CL2
W001     WTO   'AOSX001I ....  IS IN THE SYSPLEX, MEMBER ..',MF=L
W002     WTO   'AOSX002I ....  IS IN THE SYSPLEX, MEMBER ..',MF=L
W010     WTO   'AOSX010E ....  IS SILENT AND HAS BEEN CUT OFF',MF=L
W003     WTO   'AOSX003I ....  HAS LEFT THE SYSPLEX',MF=L
W011     WTO   'AOSX011I ....  TAKES OVER THE WORK OF .... ',MF=L
TABLE    DC    32XL8'00'
RULEDD   DCB   DDNAME=RULES,DSORG=PS,MACRF=GM,EODAD=RULEND
         LTORG
MYRULES  DC    (MAXRULES)XL(RULELEN)'00'
         EJECT
***********************************************************************
* GRS: COPIED INTO FIXED COMMON STORAGE. THE DOORS OF ENQ AND DEQ, AND
* WHAT LOOKS AT THE QUEUES OF MVS. ON ENTRY AS FOR ANY SVC ROUTINE OF
* TYPE 2:  1 LIST, 4 TCB, 5 SVRB, 6 HERE, 7 ASCB, 14 WAY BACK. NO LOCKS
* THE LOCK IN THE FACILITY COMES FIRST, THEN ENQ OF MVS AS EVER
***********************************************************************
GRS      CSECT
         USING GRS,12
ENQFE    B     12(6)
         DC    CL8'AOSPLEX'        BY THIS THE LOGON SCREEN KNOWS IT
         LR    12,6
         CLI   GMODE,1
         BNE   ENQLOC
         C     7,GOWNASCB
         BE    ENQLOC
         LR    8,1
ENQ1     BAL   11,QUICK
         BNZ   ENQSLOW
         TM    0(8),X'80'
         LA    8,12(8)
         BZ    ENQ1
ENQLOC   L     6,GORIG56
         BR    6
DEQFE    LR    12,6
         SH    12,DEQDISP-DEQFE(12)
         CLI   GMODE,1
         BNE   DEQLOC
         LR    8,1
DEQ1     BAL   11,QUICK
         BNZ   DEQSLOW
         TM    0(8),X'80'
         LA    8,12(8)
         BZ    DEQ1
DEQLOC   L     6,GORIG48
         BR    6
DEQDISP  DC    AL2(DEQFE-GRS)
*  COULD THIS ELEMENT BE GLOBAL. ONLY REGISTER 2 IS USED
QUICK    TM    2(8),X'40'          SCOPE STEP, OR A RESERVE: NO
         BZR   11
         TM    2(8),X'08'          SCOPE SYSTEMS: YES
         BNZR  11
         L     2,4(8)
         CLC   0(8,2),GQTAB+0
         BE    QUICKY
         CLC   0(8,2),GQTAB+8
         BE    QUICKY
         CLC   0(8,2),GQTAB+16
         BE    QUICKY
         CLC   0(8,2),GQTAB+24
         BE    QUICKY
         SR    2,2
         LTR   2,2
         BR    11
QUICKY   LTR   12,12
         BR    11
*  A WORKSPACE, REGISTER 9
WORK     STM   13,1,96(5)          RBEXSAVE
         GETMAIN RU,LV=WSIZE,SP=245
         LR    9,1
         USING WS,9
         XC    WBLK,WBLK
         XC    WFIRST(4),WFIRST
         MVC   WSAVE,96(5)
         BR    11
UNWORK   MVC   96(20,5),WSAVE
         LR    1,9
         FREEMAIN RU,LV=WSIZE,SP=245,A=(1)
         LM    13,1,96(5)
         BR    11
*  ENQ WITH SOMETHING GLOBAL IN IT
ENQSLOW  BAL   11,WORK
ENQTRY   L     8,WSAVE+16
         XC    WNEW,WNEW
         XC    WNEW2,WNEW2
         SR    10,10
ENQ2     BAL   11,QUICK
         BZ    ENQ4
         BAL   11,BUILD
         BAL   11,JUDGE
         BZ    ENQ4
         L     1,GCOUNTS
         LA    1,1(1)
         ST    1,GCOUNTS
         MVI   WMODE,0
         TM    2(8),X'80'
         BO    ENQ3
         MVI   WMODE,X'80'
         IC    1,2(8)
         N     1,GSEVEN
         C     1,GTWO              RET=CHNG
         BNE   ENQ3
         MVI   WMODE,X'A0'
ENQ3     LA    1,WBLK
         DC    X'8310',S(X'C10')
         BC    1,ENQBAD
         BC    6,BLOCKED
         CLI   WREASON,5           HE HAD IT BEFORE
         BE    ENQ4
         CLI   WMODE,X'A0'
         BE    ENQ4
         LA    1,WNEW(10)
         MVI   0(1),1
ENQ4     TM    0(8),X'80'
         BO    ENQ5
         LA    8,12(8)
         LA    10,1(10)
         C     10,GMAXNEW
         BL    ENQ2
         BCTR  10,0                SO MANY: THE SWEEP CARES FOR THEM
         B     ENQ2
ENQBAD   CLI   WREASON,1
         BNE   ENQ4                THE FACILITY IS LOST: MVS ALONE
         LPSW  GDEAD-GRS(12)
*  ALL ARE MINE. NOW ENQ OF MVS. WHAT IT REFUSES TO RET=USE LOSES ITS
*  LOCK IN THE NEXT SWEEPS
ENQ5     L     8,WSAVE+16
         IC    1,2(8)
         N     1,GSEVEN
         C     1,GSEVEN            RET=TEST: IT WAS ONLY A QUESTION
         BNE   ENQ6
         BAL   11,UNDO
ENQ6     BAL   11,UNWORK
         B     ENQLOC
*  ANOTHER SYSTEM HAS ONE OF THEM. GIVE BACK WHAT I JUST TOOK
BLOCKED  L     1,GCOUNTS+4
         LA    1,1(1)
         ST    1,GCOUNTS+4
         MVC   WHO,WANSWER
         MVC   WTEXT,WNAME+8
         IC    1,WNAMEL+1
         N     1,GFF
         LA    2,WTEXT-8(1)        BLANKS BEHIND THE NAME
         LA    1,WTEXT+44
BLKPAD   CR    2,1
         BNL   BLK2
         MVI   0(2),C' '
         LA    2,1(2)
         B     BLKPAD
BLK2     BAL   11,UNDO
         L     8,WSAVE+16
         TM    2(8),X'02'
         BZ    BLOCKW
BLK3     MVI   3(8),4              NOT AVAILABLE AT ONCE
         TM    0(8),X'80'
         LA    8,12(8)
         BZ    BLK3
         MVC   WSAVE+8(4),WSAVE+16
         BAL   11,UNWORK           15 IS THE LIST
         BR    14
*  WAIT UNTIL AOSXCF SAYS TRY AGAIN
BLOCKW   CLI   WFIRST,0
         BNE   BLK4
         MVI   WFIRST,1
         BAL   11,TELL
BLK4     LA    3,GSLOTS
         LA    1,GNSLOTS
BLK5     SR    0,0
         LR    2,7
         CS    0,2,4(3)
         BZ    BLK6
         LA    3,8(3)
         BCT   1,BLK5
         B     BLK4                VERY MANY WAIT
BLK6     ST    3,WSLOT
         WAIT  ECB=(3)
         L     3,WSLOT
         XC    0(8,3),0(3)
         L     3,16                AS IT WAS ON ENTRY
         CLI   GMODE,1
         BE    ENQTRY
         BAL   11,UNWORK           THE SWITCH IS OFF NOW
         B     ENQLOC
*  RELEASE WHAT WNEW SAYS
UNDO     ST    11,WLINK
         L     8,WSAVE+16
         SR    10,10
UNDO1    LA    1,WNEW(10)
         CLI   0(1),1
         BNE   UNDO2
         MVI   0(1),0
         BAL   11,BUILD
         LA    1,WBLK
         DC    X'8310',S(X'C11')
UNDO2    TM    0(8),X'80'
         BO    UNDO3
         LA    8,12(8)
         LA    10,1(10)
         C     10,GMAXNEW
         BL    UNDO1
UNDO3    L     11,WLINK
         BR    11
*  DEQ: THE TASK SAYS IT IS DONE. ITS LOCK GOES BACK AT ONCE, THEN DEQ
*  OF MVS. (THAT ONE LEAVES BY ITS OWN EXIT, NOT BY REGISTER 14)
*  WHEN A PROGRAM WITHOUT RIGHTS NAMES SYS..., MVS MAY REFUSE: SWEEP
DEQSLOW  BAL   11,WORK
         L     8,WSAVE+16
DEQ2     BAL   11,QUICK
         BZ    DEQ5
         L     2,28(5)             THE CALLER'S RB
         TM    17(2),X'01'         PROBLEM STATE
         BZ    DEQ3
         L     2,4(8)
         CLC   0(3,2),GSYSDSN
         BE    DEQ5
DEQ3     TM    0(8),X'42'
         BC    4,DEQ4
         B     DEQN
DEQ4     TM    0(8),X'40'
         BO    DEQN
*  GENERIC: ALL WITH THIS FIRST NAME THAT THE TASK HAS
         BAL   11,OWNER
         MVC   WWANT,WOWNER
         XC    WOWNER,WOWNER
         MVC   WSTRUC,GLOCKS
         L     2,4(8)
         MVC   WNAME(8),0(2)
         MVC   WNAMEL,GH8
         LA    0,WNAME
         ST    0,WNAMEA
         ST    0,WBLK+16
         LA    0,264
         ST    0,WBLK+20
DEQG     LA    1,WBLK
         DC    X'8310',S(X'C13')
         BNZ   DEQ5
         MVC   WNAMEL,WBLK+34
         CLC   WNAME(8),0(2)
         BNE   DEQ5
         CLC   WWANT,WOWNER
         BNE   DEQG
         LA    1,WBLK
         DC    X'8310',S(X'C11')
         B     DEQG
DEQN     BAL   11,BUILD
         LA    1,WBLK
         DC    X'8310',S(X'C11')
DEQ5     TM    0(8),X'80'
         LA    8,12(8)
         BZ    DEQ2
         BAL   11,UNWORK
         B     DEQLOC
*  NAME AND OWNER OF AN ELEMENT INTO THE BLOCK
BUILD    MVC   WSTRUC,GLOCKS
         L     2,4(8)
         MVC   WNAME(8),0(2)
         L     2,8(8)
         SR    1,1
         ICM   1,1,1(8)
         BNZ   BUILD1
         IC    1,0(2)              THE LENGTH STANDS BEFORE THE NAME
         LA    2,1(2)
BUILD1   LA    0,8(1)
         STH   0,WNAMEL
         LTR   1,1
         BZ    BUILD2
         BCTR  1,0
         EX    1,GMOVE
BUILD2   LA    0,WNAME
         ST    0,WNAMEA
OWNER    LR    1,4                 WHOSE: THIS TASK
         TM    0(8),X'41'
         BZ    BUILD3
         TM    0(8),X'40'
         BO    BUILD3
         L     2,WSAVE+16          OR THE ONE BEFORE THE LIST
         SH    2,GFOUR
         TM    2(8),X'04'
         BZ    BUILD4
         TM    2(8),X'03'
         BO    BUILD4
         SH    2,GFOUR
BUILD4   L     1,0(2)
BUILD3   LA    1,0(1)
         LH    0,36(7)             ASCBASID
         SLL   0,24
         OR    1,0
         ST    1,WOWNER
         BR    11
*  THE RULES. NOT ZERO: GLOBAL
JUDGE    LA    2,WNAME
         LH    0,WNAMEL
         IC    1,2(8)
         N     1,GEIGHT            SCOPE SYSTEMS
JUDGE0   STM   8,11,WJUDGE         2 NAME, 0 LENGTH, 1 IF NO RULE
         LR    8,2
         LR    2,0
         SH    2,GH8
         STC   2,WRLEN
         LA    10,GRULES
         USING RULE,10
         L     11,GNRULES
         LTR   11,11
         BZ    JUDGE9
JUDGE1   CLC   RQ,0(8)
         BNE   JUDGE3
         CLC   RLEN,WRLEN
         BH    JUDGE3
         BE    JUDGE2
         CLI   RGEN,1
         BNE   JUDGE3
JUDGE2   SR    2,2
         IC    2,RLEN
         LTR   2,2
         BZ    JUDGE4
         BCTR  2,0
         EX    2,GCOMP
         BNE   JUDGE3
JUDGE4   SR    1,1
         CLI   RACT,C'G'
         BNE   JUDGE9
         LA    1,1
         B     JUDGE9
JUDGE3   LA    10,RULELEN(10)
         BCT   11,JUDGE1
JUDGE9   LM    8,11,WJUDGE
         LTR   1,1
         BR    11
         DROP  10
GMOVE    MVC   WNAME+8(0),0(2)
GCOMP    CLC   RN-RULE(0,10),8(8)
*  TELL THE OPERATOR WHO WAITS
TELL     ST    11,WLINK
         MVC   WWTO(GW020L),GW020
         L     1,172(7)            JOB
         LTR   1,1
         BNZ   TELL1
         L     1,176(7)            OR STARTED TASK, OR USER
         LTR   1,1
         BZ    TELL2
TELL1    MVC   WWTO+13(8),0(1)
TELL2    MVC   WWTO+37(44),WTEXT
         WTO   MF=(E,WWTO)
         L     11,WLINK
         BR    11
         DROP  9
*  WHAT IS HELD WHEN THE SWITCH IS TURNED ON. 15: 0, OR GNAME IS HELD
*  ELSEWHERE. DISABLED: WITH ONE PROCESSOR THE QUEUES STAND STILL
SCAN     STM   14,12,GSAVE-SCAN(15)
         LR    12,15
         SH    12,SCAND-SCAN(12)
         L     9,GWSD              THE WORKSPACE HERE
         AR    9,12
         USING WS,9
         STNSM GSMASK,X'FC'
         L     1,16
         L     3,640(1)            FIRST MAJOR
SCAN1    LTR   3,3
         BZ    SCANOK
         L     4,8(3)              FIRST MINOR
SCAN2    LTR   4,4
         BZ    SCAN8
         BAL   11,MINOR
         BZ    SCAN7
         L     5,8(4)              FIRST QEL
         LR    6,5
SCAN3    LTR   5,5
         BZ    SCAN7
         TM    12(5),X'80'         SHARED
         BO    SCAN4
         CR    5,6                 ALONE: ONLY THE FIRST ONE HAS IT
         BNE   SCAN7
SCAN4    TM    12(5),X'10'         A RESERVE
         BO    SCAN6
         BAL   11,QOWNER
         MVI   WMODE,0
         TM    12(5),X'80'
         BO    SCAN5
         MVI   WMODE,X'80'
SCAN5    LA    1,WBLK
         DC    X'8310',S(X'C10')
         BNZ   SCANBAD
         TM    12(5),X'80'
         BZ    SCAN7
SCAN6    L     5,0(5)
         B     SCAN3
SCAN7    L     4,0(4)
         B     SCAN2
SCAN8    L     3,0(3)
         B     SCAN1
SCANBAD  MVI   GNAME,C' '
         MVC   GNAME+1(51),GNAME
         LH    1,WNAMEL
         LA    0,52
         CR    1,0
         BNH   *+6
         LR    1,0
         BCTR  1,0
         EX    1,GMOVE2
         LA    15,4
         B     SCANX
SCANOK   SR    15,15
SCANX    SSM   GSMASK
         L     14,GSAVE
         LM    0,12,GSAVE+8
         BR    14
GMOVE2   MVC   GNAME(0),WNAME
SCAND    DC    AL2(SCAN-GRS)
*  MINOR 4 OF MAJOR 3: ITS NAME INTO THE WORKSPACE. ZERO: NOT GLOBAL
MINOR    ST    11,WLINK
         SR    1,1
         IC    1,17(4)
         N     1,GX40              SCOPE SYSTEMS
         BNZ   MINOR1
         CLC   16(8,3),GQTAB+0
         BE    MINOR1
         CLC   16(8,3),GQTAB+8
         BE    MINOR1
         CLC   16(8,3),GQTAB+16
         BE    MINOR1
         CLC   16(8,3),GQTAB+24
         BE    MINOR1
         B     MINORN
MINOR1   MVC   WSTRUC,GLOCKS
         MVC   WNAME(8),16(3)
         SR    2,2
         IC    2,16(4)
         LA    0,8(2)
         STH   0,WNAMEL
         LTR   2,2
         BZ    MINOR2
         BCTR  2,0
         EX    2,GMOVE3
MINOR2   LA    2,WNAME
         ST    2,WNAMEA
         BAL   11,JUDGE0
         L     11,WLINK
         BR    11
MINORN   SR    1,1
         LTR   1,1
         L     11,WLINK
         BR    11
GMOVE3   MVC   WNAME+8(0),20(4)
*  THE OWNER OF QEL 5
QOWNER   L     1,8(5)
         LTR   1,1                 BIT 0: THE TASK IS IN THE LIST QEL
         BNM   QOWN1
         L     1,8(1)
QOWN1    LA    1,0(1)
         LH    0,14(5)
         SLL   0,24
         OR    1,0
         ST    1,WOWNER
         BR    11
*  EVERY LOCK OF THIS SYSTEM IN THE FACILITY MUST HAVE ITS QEL IN MVS.
*  WHAT HAS NONE TWICE IN A ROW IS GIVEN BACK
SWEEP    STM   14,12,GSAVE-SWEEP(15)
         LR    12,15
         SH    12,SWEEPD-SWEEP(12)
         L     9,GWSD
         AR    9,12
         STNSM GSMASK,X'FC'
         XC    GSUSNEW,GSUSNEW
         BAL   11,FIRSTL
SWEEP1   BAL   11,NEXTL
         BNZ   SWEEP9
         L     1,16                IS IT IN THE QUEUES
         L     3,640(1)
SWEEP2   LTR   3,3
         BZ    SUSPECT
         CLC   16(8,3),WNAME
         BE    SWEEP3
         L     3,0(3)
         B     SWEEP2
SWEEP3   L     4,8(3)
SWEEP4   LTR   4,4
         BZ    SUSPECT
         SR    2,2
         IC    2,16(4)
         LA    0,8(2)
         CH    0,WNAMEL
         BNE   SWEEP5
         LTR   2,2
         BZ    SWEEP6
         BCTR  2,0
         EX    2,GCOMP3
         BE    SWEEP6
SWEEP5   L     4,0(4)
         B     SWEEP4
SWEEP6   MVC   GWANT,WOWNER
         L     5,8(4)
SWEEP7   LTR   5,5
         BZ    SWEEP8
         BAL   11,QOWNER
         CLC   GWANT,WOWNER
         BE    SWEEP1              THERE IT IS
         L     5,0(5)
         B     SWEEP7
SWEEP8   MVC   WOWNER,GWANT
         B     SWEEP5              STEP AND SYSTEM MAY HAVE ONE NAME
SUSPECT  LH    2,WNAMEL            A SUM OF THE NAME
         LA    1,WNAME-1(2)
         SR    0,0
         SR    3,3
SUSP1    IC    3,0(1)
         SLL   0,1
         AR    0,3
         BCTR  1,0
         BCT   2,SUSP1
         ST    0,GSUM
         MVC   GSUM+4(4),WOWNER
         LA    1,GSUSOLD
         LA    2,GNSUS
SUSP2    CLC   GSUM,0(1)
         BE    SUSP4
         LA    1,8(1)
         BCT   2,SUSP2
         LA    1,GSUSNEW           NEW: NOTED FOR THE NEXT TIME
         LA    2,GNSUS
SUSP3    CLC   0(8,1),GZERO
         BNE   *+14
         MVC   0(8,1),GSUM
         B     SWEEP1
         LA    1,8(1)
         BCT   2,SUSP3
         B     SWEEP1
SUSP4    LA    1,WBLK
         DC    X'8310',S(X'C11')
         L     1,GCOUNTS+8
         LA    1,1(1)
         ST    1,GCOUNTS+8
         B     SWEEP1
SWEEP9   MVC   GSUSOLD,GSUSNEW
         B     SCANOK
SWEEPD   DC    AL2(SWEEP-GRS)
GCOMP3   CLC   WNAME+8(0),20(4)
*  GIVE BACK EVERYTHING
DROPALL  STM   14,12,GSAVE-DROPALL(15)
         LR    12,15
         SH    12,DROPD-DROPALL(12)
         L     9,GWSD
         AR    9,12
         STNSM GSMASK,X'FC'
DROP1    BAL   11,FIRSTL
         BAL   11,NEXTL
         BNZ   SCANOK
         LA    1,WBLK
         DC    X'8310',S(X'C11')
         B     DROP1
DROPD    DC    AL2(DROPALL-GRS)
FIRSTL   XC    WBLK,WBLK
         MVC   WSTRUC,GLOCKS
         LA    1,WNAME
         ST    1,WNAMEA
         ST    1,WBLK+16
         LA    1,264
         ST    1,WBLK+20
         BR    11
NEXTL    LA    1,WBLK
         DC    X'8310',S(X'C13')
         BNZR  11
         MVC   WNAMEL,WBLK+34
         SR    1,1
         LTR   1,1
         BR    11
         DROP  9
*  POST: THE ONE WHO WAITED IS GONE
GERRET   BR    14
         CNOP  0,8
GDEAD    DC    X'000A0000000000A2'
GZERO    DC    XL8'00'
GMODE    DC    X'00'
GSMASK   DC    X'00'
GH8      DC    H'8'
GWSD     DC    A(GWS-GRS)
GFOUR    DC    H'4'
GSEVEN   DC    F'7'
GEIGHT   DC    F'8'
GTWO     DC    F'2'
GFF      DC    F'255'
GX40     DC    X'00000040'
GMAXNEW  DC    A(L'WNEW+L'WNEW2)
GSYSDSN  DC    CL8'SYSDSN'
GQTAB    DC    XL32'0'             QNAMES THAT THE RULES MAKE GLOBAL
GLOCKS   DC    CL8'SYSLOCKS'
GORIG56  DC    A(0)
GORIG48  DC    A(0)
GOWNASCB DC    A(0)
GCOUNTS  DC    3F'0'               ASKED, TOLD TO WAIT, SWEPT UP
GWANT    DS    F
GSUM     DS    2F
GSAVE    DS    18F
GNAME    DS    CL52
GNRULES  DC    F'0'
GRULES   DC    (MAXRULES)XL(RULELEN)'00'
GSLOTS   DC    (GNSLOTS)XL8'00'
GSUSOLD  DC    (GNSUS)XL8'00'
GSUSNEW  DC    (GNSUS)XL8'00'
GW020    WTO   'AOSX020I ........ IS WAITING FOR ......................X
               ...................... ',MF=L
GW020L   EQU   *-GW020
         LTORG
         DS    0D
GWS      DC    (WSIZE)X'00'
GRSEND   EQU   *
         EJECT
***********************************************************************
* VSM: COPIED INTO FIXED COMMON STORAGE. EVERY VSAM REQUEST COMES HERE
* WHILE THE SWITCH IS ON. FILES WITH A GLOBAL NAME ARE KEPT RIGHT FOR
* ALL SYSTEMS, AND THE PROGRAMS KNOW NOTHING OF IT:
*  READING    ONE BIT SAYS WHETHER ANOTHER SYSTEM HAS WRITTEN. IF SO
*             THE BUFFERS ARE MARKED EMPTY AND VSAM READS THE DISK
*  UPDATING   THE LOCK OF THE FILE FROM GET FOR UPDATE UNTIL PUT
*  WRITTEN    THE BITS OF THE OTHERS GO OUT
* 0 WHAT, 1 RPL, 13 SAVE AREA, 14 BACK, 15 HERE. IN THE STATE OF THE
* PROGRAM; WHAT NEEDS RIGHTS IS DONE BY SVC 249
***********************************************************************
VSM      CSECT
         USING VSM,12
*  FIRST REQUEST OF AN OPENED FILE
VSMFE    B     12(15)
         DC    CL8'AOSVSAM'
         STM   14,12,12(13)
         LR    12,15
         BAL   14,VREGS
         B     VNEW
*  ALL OTHERS, FROM THE ENTRY THAT THE FILE HAS IN ITS SLOT, REGISTER 6
VSLOTE   BAL   14,VREGS
         USING SLOT,6
         C     8,SACB
         BNE   VNEW
         C     7,SASCB
         BNE   VNEW
         CLC   SAMBL,4(8)
         BE    VGOT
         B     VNEW
VREGS    LR    10,0
         LR    9,1
         LA    10,0(10)
         L     8,24(9)             ACB
         LA    8,0(8)
         L     7,X'224'            ASCB
         CLI   VON,1
         BNE   VPASS
         CH    10,VH5
         BH    VPASS
         TM    40(9),X'08'         ASYNCHRONOUS: NOT DONE HERE
         BO    VPASS
         C     8,VLIMIT            A CATALOG, NOT OF A PROGRAM
         BNL   VPASS
         BR    14
*  A FILE NOT SEEN BEFORE: ITS NAME, BY TIOT AND JFCB
VNEW     L     2,X'21C'
         LTR   2,2
         BZ    VPASS
         L     2,12(2)
         LH    3,40(8)
         N     3,VFFFF
         BZ    VPASS
         AR    2,3
         L     2,12(2)
         SRL   2,8
         LA    2,16(2)             THE NAME IN THE JFCB
         L     3,VRULES
         L     4,VNRULES
         LTR   4,4
         BZ    VLOCAL
         USING RULE,3
VRULE1   CLC   RQ,VSYSDSN
         BNE   VRULE3
         SR    5,5
         IC    5,RLEN
         LTR   5,5
         BZ    VRULE2
         BCTR  5,0
         EX    5,VCOMP
         BNE   VRULE3
VRULE2   CLI   RGEN,1
         BE    VRULE4
         LA    11,1(5,2)           NOT GENERIC: THE NAME ENDS HERE
         CLI   0(11),C' '
         BE    VRULE4
VRULE3   LA    3,RULELEN(3)
         BCT   4,VRULE1
VLOCAL   MVC   8(4,8),VORIG        LOCAL: FROM NOW ON STRAIGHT TO VSAM
         B     VPASS
VRULE4   CLI   RACT,C'G'
         BNE   VLOCAL
         DROP  3
         GETMAIN R,LV=VWORKL
         LR    11,1
         USING VWORK,11
         XC    0(VWORKL,11),0(11)
         MVC   VWNAME,0(2)
         LR    0,8
         LR    1,11
         LA    15,1                A SLOT FOR IT
         SVC   249
         LTR   6,1
         BZ    VPASS
         ST    6,8(8)              ITS OWN ENTRY FROM NOW ON
VGOT     L     11,SWORK
         LR    2,10
         SLL   2,2
         B     *+4(2)
         B     VGET
         B     VWRITE              PUT
         B     VPASS               CHECK
         B     VLET                POINT
         B     VLET                ENDREQ
*                                  ERASE FALLS THROUGH
VWRITE   BAL   14,VLOCK
         BAL   14,VFRESH
         BAL   14,VCALL
         LR    0,6
         LA    15,3                WRITTEN: THE OTHERS' BITS GO OUT
         SVC   249
         BAL   14,VFREE
         B     VBACK
VGET     TM    41(9),X'02'
         BO    VGETUPD
VLET     BAL   14,VFREE            ANOTHER REQUEST ENDS THE UPDATE
         BAL   14,VFRESH
         B     VPASS
VGETUPD  BAL   14,VLOCK
         BAL   14,VFRESH
         BAL   14,VCALL
         LTR   15,15
         BZ    VBACK
         BAL   14,VFREE            NOTHING THERE TO UPDATE
VBACK    LM    14,12,12(13)
         BR    14
VPASS    L     15,VORIG
         ST    15,16(13)
         LM    14,12,12(13)
         BR    15
*  VSAM ITSELF, WITH A SAVE AREA OF OURS
VCALL    ST    14,VWLINK
         LA    2,VWSAVE
         ST    13,4(2)
         ST    2,8(13)
         LR    13,2
         LR    1,9
         LR    0,10
         L     15,VORIG
         BALR  14,15
         L     13,VWSAVE+4
         STM   15,1,16(13)         ITS ANSWER FOR THE PROGRAM
         L     14,VWLINK
         BR    14
*  THE LOCK OF THE FILE, FOR THIS RPL
VLOCK    ST    14,VWLINK
         LA    3,VWRPLS
         LA    4,8
         SR    5,5
VLOCK1   C     9,0(3)
         BE    VLOCK4
         C     5,0(3)
         BE    VLOCK2
         LA    3,4(3)
         BCT   4,VLOCK1
         B     VLOCK3
VLOCK2   ST    9,0(3)
VLOCK3   BAL   14,VPARM
         SVC   56
VLOCK4   L     14,VWLINK
         BR    14
VFREE    ST    14,VWLINK
         LA    3,VWRPLS
         LA    4,8
         SR    5,5
         SR    2,2
VFREE1   C     9,0(3)
         BNE   VFREE2
         ST    5,0(3)
         LA    2,1
VFREE2   LA    3,4(3)
         BCT   4,VFREE1
         LTR   2,2                 IT HAD NONE
         BZ    VFREE4
         XC    VWSAVE(4),VWSAVE
         CLC   VWRPLS(32),VZERO    ANOTHER ONE STILL NEEDS IT
         BNE   VFREE4
         BAL   14,VPARM
         SVC   48
VFREE4   L     14,VWLINK
         BR    14
VPARM    MVC   VWENQ(4),VENQ
         LA    1,VQNAME
         ST    1,VWENQ+4
         LA    1,VWNAME
         ST    1,VWENQ+8
         LA    1,VWENQ
         BR    14
*  ARE MY BUFFERS STILL GOOD
VFRESH   L     4,SFILE
         USING VFILE,4
         L     3,VFBYTE
         SR    1,1
         IC    1,VFMASK
         EX    1,VTEST
         BZ    VSTALE
         CLC   SGEN,VFGEN
         BER   14                  NOBODY HAS WRITTEN
VSTALE   LR    0,6
         LA    15,2
         SVC   249                 FIRST THE BIT,
         L     1,SAMBL
         L     2,52(1)             THEN DATA AND INDEX EMPTY
         BAL   7,VEMPTY
         L     1,SAMBL
         L     2,56(1)
VEMPTY2  LTR   2,2
         BZR   14
         BAL   7,VEMPTY
         BR    14
VEMPTY   LTR   2,2
         BZR   7
         ICM   3,15,8(2)           BUFC HEADER
         BZR   7
         SR    5,5
         IC    5,1(3)              HOW MANY
         LTR   5,5
         BZR   7
         CLI   0(3),X'70'          AS I KNOW IT, OR HANDS OFF
         BNER  7
         L     3,12(3)             THE FIRST ONE
VEMPTY1  L     1,24(3)             EACH POINTS INTO A RING OF THEM
         LA    1,0(1)
         LTR   1,1
         BZR   7
         ICM   1,15,20(3)          IT HAS A BUFFER
         BZ    *+8
         NI    1(3),X'FF'-X'04'    NOT GOOD ANY MORE
         LA    3,64(3)
         BCT   5,VEMPTY1
         BR    7
         DROP  4
VTEST    TM    0(3),0
VTEST2   TM    0(2),0
VCOMP    CLC   RN-RULE(0,3),0(2)
*  SVC 249, AS A TYPE 2: 15 WHAT, 5 SVRB
*   1  0 ACB, 1 WORK AREA WITH THE NAME -> 1 SLOT
*   2  0 SLOT: BIT ON, AND ITS BUFFERS COUNT AS NEW
*   3  0 SLOT: WRITTEN
VSMSVC   LR    12,6
         SH    12,VSVCD-VSMSVC(12)
         LA    10,96(5)            RBEXSAVE IS THE BLOCK
         USING VB,10
         XC    VB(48),VB
         MVC   VBSTRUC,VCACHE
         CH    15,VH1
         BNE   VSVC20
         CLI   VON,1
         BNE   VSVCNO
         LR    8,0
         LR    11,1
         L     4,VFILESD           KNOWN FILE
         AR    4,12
         LA    2,VNFILES
         USING VFILE,4
VSVC1    CLI   VFNAME,0
         BE    VSVC2
         CLC   VFNAME,VWNAME
         BE    VSVC3
         LA    4,VFILEL(4)
         BCT   2,VSVC1
VSVCNO   SR    1,1                 TOO MANY FILES: LIKE BEFORE
         BR    14
VSVC2    MVC   VFNAME,VWNAME
         LA    3,VNFILES           ITS BIT
         SR    3,2
         ST    3,VFBIT
         LR    1,3
         SRL   1,3
         LA    1,VBITS(1)
         ST    1,VFBYTE
         N     3,VF7
         LA    1,128
         SRL   1,0(3)
         STC   1,VFMASK
VSVC3    LA    6,VSLOTS            A SLOT: THE SAME, OR A FREE ONE
         LA    2,VNSLOTS
         SR    3,3
VSVC4    C     8,SACB
         BNE   VSVC5
         C     7,SASCB
         BE    VSVC7
VSVC5    ICM   1,15,SACB
         BNZ   VSVC6
         LTR   3,3
         BNZ   VSVC6
         LR    3,6
VSVC6    LA    6,SLOTL(6)
         BCT   2,VSVC4
         LTR   6,3
         BNZ   VSVC7
         L     6,VNEXT             ALL TAKEN: THE NEXT IN TURN
         LA    1,SLOTL(6)
         LA    2,VSLOTEND
         CR    1,2
         BL    *+8
         LA    1,VSLOTS
         ST    1,VNEXT
VSVC7    MVC   SCODE(SCODEL),VSTUB
         ST    12,SBASE
         ST    8,SACB
         ST    7,SASCB
         MVC   SAMBL,4(8)
         ST    4,SFILE
         ST    11,SWORK
         XC    SGEN,SGEN
         LR    1,6
         SR    15,15
         BR    14
VSVC20   LR    6,0
         LA    1,VSLOTS            IS IT A SLOT
         CR    6,1
         BLR   14
         LA    1,VSLOTEND
         CR    6,1
         BNLR  14
         ICM   4,15,SFILE
         BZR   14
         LA    1,VFNAME
         ST    1,VBNAMEA
         MVC   VBNAMEL,VH44
         MVC   VBNUMBER,VFBIT
         LR    1,10
         CH    15,VH3
         BE    VSVC30
         L     2,VFBYTE
         SR    3,3
         IC    3,VFMASK
         EX    3,VTEST2
         BNZ   VSVC42              ONLY THIS FILE BLOCK WAS BEHIND
         DC    X'8310',S(X'C30')   READ AND REGISTER
         B     VSVC40
VSVC30   DC    X'8310',S(X'C31')   WRITE AND INVALIDATE
VSVC40   BC    14,VSVC41
         CLI   VBREASON,1
         BNE   VSVC41
         LPSW  VDEAD
VSVC41   L     1,VFGEN             OTHER PROGRAMS HERE LOOK AT THIS
         LA    1,1(1)
         ST    1,VFGEN
VSVC42   MVC   SGEN,VFGEN
         SR    15,15
         BR    14
         DROP  4,6,10,11
VSVCD    DC    AL2(VSMSVC-VSM)
VH1      DC    H'1'
VH3      DC    H'3'
VH5      DC    H'5'
VH44     DC    H'44'
         CNOP  0,8
VDEAD    DC    X'000A0000000000A2'
VBITS    DC    XL8'00'
VZERO    DC    XL32'00'
VF7      DC    F'7'
VFFFF    DC    X'0000FFFF'
VENQ     DC    X'C02C4900'         LAST, 44, E SYSTEMS RET=HAVE
VQNAME   DC    CL8'AOSVSAM'
VSYSDSN  DC    CL8'SYSDSN'
VCACHE   DC    CL8'SYSVSAM'
VON      DC    X'00'
VORIG    DC    A(0)
VCDE     DC    A(0)
VLIMIT   DC    A(0)
VRULES   DC    A(0)
VNRULES  DC    F'0'
VNEXT    DC    A(0)
VFILESD  DC    A(VFILES-VSM)
*  THE CODE AT THE BEGINNING OF EACH SLOT
VSTUB    B     12(15)
         DC    CL8'AOSVSAM'
         STM   14,12,12(13)
         LR    6,15
         L     12,SBASE-SLOT(15)
         B     VSLOTE
VOLD249  DC    XL8'00'
         DS    0F
VSLOTS   DC    (VNSLOTS)XL(SLOTL)'00'
VSLOTEND EQU   *
VFILES   DC    (VNFILES)XL(VFILEL)'00'
VSMEND   EQU   *
CIB      DSECT
         IEZCIB
         END
