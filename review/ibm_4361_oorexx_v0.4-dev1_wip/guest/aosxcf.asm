AOSXCF   TITLE 'AOSXCF: MEMBERSHIP IN A SYSPLEX, AND TAKEOVER'
***********************************************************************
* RUNS ON EVERY SYSTEM AS A STARTED TASK. EVERY SECOND IT PUTS ITS TIME
* INTO A LIST OF THE COUPLING FACILITY AND LOOKS AT THE OTHERS.
* WHO IS SILENT TOO LONG IS CUT OFF BY THE HARDWARE; THEN, AND ONLY
* THEN, JES2 HERE IS TOLD TO TAKE HIS WORK. A SYSTEM THAT FINDS ITSELF
* CUT OFF STOPS IN WAIT STATE 0A2.
* THE ORDERS ARE THOSE OF DOCS/SYSPLEX.MD.  STOP IT WITH  P AOSXCF
* ARCHITECTURE: TOM DYER. CODE: CLAUDE (OPUS 5.6), 29 DECEMBER 2026.
***********************************************************************
AOSXCF   CSECT
         STM   14,12,12(13)
         BALR  12,0
         USING *,12
         ST    13,SAVE+4
         LA    13,SAVE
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
         BAL   10,BEAT             MY TIME FIRST,
         MVI   MODE,64
         BAL   10,IDENT            THEN I AM PRESENT
         MVC   W001+13(4),MYSID
         L     2,MYNUM
         BAL   10,DECIMAL
         MVC   W001+45(2),TWO
         WTO   MF=(E,W001)
*  EVERY SECOND
LOOP     BAL   10,BEAT
         MVI   MODE,0
         BAL   10,IDENT
         MVC   MASK,ANSWER
         MVC   NOW,TIME
         LA    2,1                 MEMBER
         LA    3,TABLE             HIS NAME, AND WHEN TO TAKE HIS WORK
         L     4,MASK
EACH     C     2,MYNUM
         BE    NEXT
         LR    5,4
         N     5,=F'1'
         BZ    ABSENT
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
TAKEOVER C     5,NOW
         BH    NEXT                JES2 WOULD NOT BELIEVE IT YET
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
         CLI   4(8),X'40'          STOP
         BE    LEAVE
         QEDIT ORIGIN=4(7),BLOCK=(8)
SLEEP    STIMER WAIT,BINTVL=ONE
         B     LOOP
LEAVE    QEDIT ORIGIN=4(7),BLOCK=(8)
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
         B     RETURN
*  CUT OFF: NOTHING MORE FROM THIS SYSTEM
CUT      CLI   REASON,1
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
SILENT   DC    F'6'                SO LONG NOTHING: CUT OFF
PATIENCE DC    F'24'               AFTER HIS LAST WORD: TAKE HIS WORK
LISTNAME DC    CL8'SYSPLEX'
COMMAND  DC    H'15',H'0',CL16'$E SYS,....'
WORKCMD  DS    CL20
TWO      DS    CL2
W001     WTO   'AOSX001I ....  IS IN THE SYSPLEX, MEMBER ..',MF=L
W002     WTO   'AOSX002I ....  IS IN THE SYSPLEX, MEMBER ..',MF=L
W010     WTO   'AOSX010E ....  IS SILENT AND HAS BEEN CUT OFF',MF=L
W003     WTO   'AOSX003I ....  HAS LEFT THE SYSPLEX',MF=L
W011     WTO   'AOSX011I ....  TAKES OVER THE WORK OF .... ',MF=L
TABLE    DC    32XL8'00'
         LTORG
         END
