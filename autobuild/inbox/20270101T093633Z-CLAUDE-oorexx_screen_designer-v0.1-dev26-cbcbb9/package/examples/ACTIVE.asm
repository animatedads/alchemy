         TITLE 'ACTIVE: WHO IS RUNNING ON THIS MVS'
***********************************************************************
* A FULL-SCREEN PROGRAM FOR TSO.  THE SCREEN IS ACTSET.BMS, DRAWN IN
* THE SCREEN DESIGNER; ITS MAP AND PANEL ARE PUT IN WHERE IT SAYS SO.
* IT ONLY READS: THE CVT, THE ASVT, AND EACH ASCB.  NO AUTHORIZATION.
*   OFFSETS ARE THOSE OF MVS 3.8:  CVT, IHAASVT AND IHAASCB IN AMODGEN
* ARCHITECTURE: TOM DYER.  CODE: CLAUDE (OPUS 5.6), 27 DECEMBER 2026
***********************************************************************
ACTIVE   CSECT
         STM   14,12,12(13)
         BALR  12,0
         USING *,12,11
         LA    11,2048(12)
         LA    11,2048(11)
         ST    13,SAVE+4
         LA    13,SAVE
         STFSMODE ON,INITIAL=YES
         L     10,16               CVT
         LR    2,10
         SH    2,=H'6'
         UNPK  WORK(5),0(3,2)      CVTMDL, FOUR DIGITS
         MVC   MODEL,WORK
         L     2,196(10)           CVTSMCA
         LA    2,0(2)
         MVC   SMFID,16(2)         SMCASID
         L     2,164(10)           CVTMZ00, THE LAST BYTE THERE IS
         LA    2,0(2)
         A     2,=F'1'             NOT LA: 16M IS 0 IN 24 BITS
         SRL   2,10
         CVD   2,DOUBLE
         MVC   REALK,=X'40402020202120'
         ED    REALK,DOUBLE+5
         L     2,556(10)           CVTASVT
         MVC   ASVTMAX,516(2)      ASVTMAXU
         LA    2,528(2)
         ST    2,ASVTENT           ASVTENTY
         XC    FIRST,FIRST
*
AGAIN    TIME  DEC
         ST    0,DOUBLE
         UNPK  WORK(9),DOUBLE(5)   HHMMSSTH
         MVC   CLOCK,=C'  :  :  '
         MVC   CLOCK(2),WORK
         MVC   CLOCK+3(2),WORK+2
         MVC   CLOCK+6(2),WORK+4
         ST    1,DOUBLE
         UNPK  WORK(7),DOUBLE(4)   00YYDDD
         MVC   DAY(2),WORK+2
         MVI   DAY+2,C'.'
         MVC   DAY+3(3),WORK+4
         OC    PREFIX,BLANKS       NULLS TO BLANKS, SMALL TO LARGE
*  CLEAR THE LINES
         LA    2,N01
         LA    3,LINES
CLEAR    MVC   0(8,2),BLANKS
         MVC   A01-N01(4,2),BLANKS
         MVC   K01-N01(8,2),BLANKS
         MVC   P01-N01(3,2),BLANKS
         MVC   C01-N01(11,2),BLANKS
         LA    2,STRIDE(2)
         BCT   3,CLEAR
*  R2 LINE, R3 LINES LEFT, R4 ENTRY, R5 ENTRIES LEFT, R6 ASCB,
*  R7 HOW MANY FIT THE PREFIX, R8 HOW MANY TO PASS OVER, R9 ALL
         LA    2,N01
         LA    3,LINES
         L     4,ASVTENT
         L     5,ASVTMAX
         SR    7,7
         L     8,FIRST
         SR    9,9
SPACE    TM    0(4),X'80'          NOBODY HAS THIS NUMBER
         BO    NEXTAS
         L     6,0(4)
         LA    9,1(9)
         MVC   NAME,BLANKS
         MVC   KIND,=CL8'STARTED'
         ICM   1,15,172(6)         ASCBJBNI: A JOB HAS IT
         BZ    STARTED
         MVC   KIND,=CL8'JOB'
         B     HAVENAME
STARTED  ICM   1,15,176(6)         ASCBJBNS: START, MOUNT, LOGON
         BZ    NONAME
         ICM   15,15,60(6)         ASCBTSB: A TERMINAL
         BZ    HAVENAME
         MVC   KIND,=CL8'TSO'
HAVENAME MVC   NAME,0(1)
NONAME   LA    1,PREFIX            COMPARE UP TO THE FIRST BLANK
         LA    14,NAME
         LA    15,8
PREF     CLI   0(1),C' '
         BE    FITS
         CLI   0(1),0
         BE    FITS
         CLC   0(1,1),0(14)
         BNE   NEXTAS
         LA    1,1(1)
         LA    14,1(14)
         BCT   15,PREF
FITS     LA    7,1(7)
         LTR   8,8                 STILL PASSING OVER
         BZ    SHOWN
         BCTR  8,0
         B     NEXTAS
SHOWN    LTR   3,3                 THE SCREEN IS FULL
         BZ    NEXTAS
         MVC   0(8,2),NAME
         UNPK  WORK(5),36(3,6)     ASCBASID
         TR    WORK(4),HEX-240
         MVC   A01-N01(4,2),WORK
         MVC   K01-N01(8,2),KIND
         SR    0,0
         IC    0,43(6)             ASCBDP
         CVD   0,DOUBLE
         UNPK  P01-N01(3,2),DOUBLE+6(2)
         OI    P01-N01+2(2),X'F0'
         MVC   DOUBLE(8),64(6)     ASCBEJST, BIT 51 IS A MICROSECOND
         LM    0,1,DOUBLE
         SRDL  0,12
         C     0,=F'10000'         MORE THAN A YEAR: LEAVE IT EMPTY
         BNL   NOTIME
         D     0,=F'10000'         HUNDREDTHS
         CVD   1,DOUBLE
         MVC   C01-N01(11,2),=X'40202020202021204B2020'
         ED    C01-N01(11,2),DOUBLE+3
NOTIME   LA    2,STRIDE(2)
         BCTR  3,0
NEXTAS   LA    4,4(4)
         BCT   5,SPACE
         CVD   9,DOUBLE
         MVC   WORK(4),=X'40202120'
         ED    WORK(4),DOUBLE+6
         MVC   COUNT,WORK+1
         ST    7,FOUND
         MVC   MSG,BLANKS
         LTR   7,7
         BNZ   SHOW
         MVC   MSG(L'NOBODY),NOBODY
SHOW     LA    1,ACTMAP
         BAL   14,PANEL
         LTR   15,15
         BNZ   OUT
         CLI   PANELAID,X'F3'      PF3
         BE    OUT
         CLI   PANELAID,X'C3'      PF15
         BE    OUT
         CLI   PANELAID,X'F8'      PF8
         BNE   TOP
         L     1,FIRST
         LA    1,LINES(1)
         C     1,FOUND             IS THERE MORE
         BNL   TOP
         ST    1,FIRST
         B     AGAIN
TOP      XC    FIRST,FIRST
         B     AGAIN
OUT      STLINENO LINE=1,MODE=OFF
         L     13,SAVE+4
         LM    14,12,12(13)
         SR    15,15
         BR    14
*
SAVE     DC    18F'0'
DOUBLE   DS    D
ASVTENT  DS    F
ASVTMAX  DS    F
FIRST    DS    F
FOUND    DS    F
NAME     DS    CL8
KIND     DS    CL8
WORK     DS    CL12
BLANKS   DC    CL60' '
NOBODY   DC    C'NO ADDRESS SPACE HAS SUCH A NAME'
HEX      DC    C'0123456789ABCDEF'
LINES    EQU   14
*INCLUDE MAP ACTMAP
STRIDE   EQU   N02-N01             FROM LINE TO LINE
*INCLUDE PANEL
         LTORG
         END   ACTIVE
