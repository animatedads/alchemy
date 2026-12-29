MASD75   TITLE 'MASD75 OVER AN IBM 3172: TCP, WITHOUT X''75'''
***********************************************************************
* THE BYTE TRANSPORT OF MVS ALCHEMY SERVICES, WITH THE SAME ENTRY AND
* CONTROL BLOCK AS MASD75 FOR HERCULES. LINK THIS ONE IN ITS PLACE.
* IT IS A TCP CLIENT OF ITS OWN: ARP, IP, TCP, ONE CONNECTION, ONE
* SEGMENT AT A TIME. PLAIN EXCP, PROBLEM STATE, NO AUTHORIZATION.
* R1 -> MD75CB. FUNCTIONS: 1 INITIALIZE  2 CONNECT  3 SEND  4 RECEIVE
*                          5 CLOSE  6 TERMINATE
* DD LANIN IS THE EVEN UNIT OF THE 3172, DD LANOUT THE ODD ONE.
* A HOST ADDRESS 127.X.X.X IN THE BLOCK MEANS THE GATEWAY, GATEIP.
* MD75ERR: 1 LAN  2 TIME IS UP  3 REFUSED OR RESET  4 THE OTHER SIDE
*          HAS CLOSED
* ARCHITECTURE: TOM DYER. INTERFACE: CHATGPT (MASD75).
* CODE: CLAUDE (OPUS 5.6), 27 DECEMBER 2026.
***********************************************************************
MASD75   CSECT
         STM   14,12,12(13)
         LR    12,15
         LA    11,2048(12)
         LA    11,2048(11)
         USING MASD75,12,11
         LA    2,SAVE
         ST    13,SAVE+4
         ST    2,8(13)
         LR    13,2
         LR    10,1
         USING MD75CB,10
         XC    MD75ERR,MD75ERR
         LH    2,MD75FUNC
         C     2,=F'1'
         BL    BADFUNC
         C     2,=F'6'
         BH    BADFUNC
         SLL   2,2
         B     *(2)
         B     INIT
         B     CONNECT
         B     XMIT
         B     RECEIVE
         B     CLOSE
         B     TERM
BADFUNC  LA    9,8
         B     RETURN
*
OKAY     SR    9,9
         B     RETURN
LANERR   LA    6,1
         B     FAILED
TIMEOUT  LA    6,2
         B     FAILED
REFUSED  LA    6,3
         B     FAILED
CLOSED   LA    6,4
FAILED   ST    6,MD75ERR
         MVC   MD75RET,=F'-1'
         LA    9,12
RETURN   CLI   TICKON,1
         BNE   RETURN1
         TTIMER CANCEL
         MVI   TICKON,0
RETURN1  LR    15,9
         L     13,SAVE+4
         L     14,12(13)
         LM    0,12,20(13)
         BR    14
***********************************************************************
* 1 INITIALIZE: OPEN, AND START THE LAN
***********************************************************************
INIT     XC    MD75RET,MD75RET
         XC    MD75ACT,MD75ACT
         MVC   MD75SOCK,=F'-1'
         CLI   LANUP,1
         BE    INIT2
         OPEN  (LANIN,(INPUT),LANOUT,(OUTPUT))
         TM    LANIN+48,X'10'
         BZ    LANERR
         TM    LANOUT+48,X'10'
         BZ    LANERR
         LA    2,STARTUP
         BAL   14,COMMAND
         LA    2,STARTLAN
         BAL   14,COMMAND
         LA    2,LANSTAT
         BAL   14,COMMAND
         L     4,ABUFFER
         MVC   MYMAC,22(4)
         MVI   LANUP,1
         BAL   14,READ
INIT2    MVC   MD75SOCK,=F'1'
         B     OKAY
***********************************************************************
* 2 CONNECT
***********************************************************************
CONNECT  CLI   LANUP,1
         BNE   LANERR
         MVC   HISIP,MD75HOST
         CLI   HISIP,127
         BNE   CONN1
         MVC   HISIP,GATEIP
CONN1    MVC   HISPORT,MD75PORT
         STCK  CLOCK
         L     1,CLOCK+4           A START THAT IS NOT GUESSED TWICE
         ST    1,UNA
         ST    1,NXT
         SRL   1,12
         N     1,=X'00003FFF'
         O     1,=X'0000C000'
         STH   1,MYPORT
         XC    RBOFF(8),RBOFF
         MVI   STATE,0
         MVI   HISEOF,0
         MVC   PEERWIN,=F'1460'
         MVI   HAVEMAC,0
*  WHO HAS HISIP
         LA    7,20
CONN2    BAL   14,ASKARP
CONN3    BAL   14,PUMP
         CLI   HAVEMAC,1
         BE    CONN4
         LTR   15,15
         BZ    CONN3
         BCT   7,CONN2
         B     TIMEOUT
*  SYN
CONN4    MVI   STATE,1
         LA    7,8
CONN5    LA    0,1
         A     0,UNA
         ST    0,NXT
         MVI   FLAGS,X'02'
         SR    3,3
         BAL   14,SEGMENT
         LA    5,3                 SECONDS UNTIL THE NEXT TRY
CONN6    BAL   14,PUMP
         CLI   STATE,2
         BE    OKAY
         CLI   STATE,9
         BE    REFUSED
         LTR   15,15
         BZ    CONN6
         BCT   5,CONN6
         BCT   7,CONN5
         B     TIMEOUT
***********************************************************************
* 3 SEND: BACK WHEN THE OTHER SIDE HAS ACKNOWLEDGED EVERY BYTE
***********************************************************************
XMIT     MVC   TXPTR,MD75BUFA
         MVC   TXLEFT,MD75BUFL
         XC    MD75ACT,MD75ACT
         LA    7,12
XMIT1    L     3,TXLEFT
         LTR   3,3
         BNP   OKAY
         CLI   STATE,2
         BNE   REFUSED
         C     3,PEERWIN
         BNH   XMIT2
         L     3,PEERWIN
XMIT2    C     3,=F'1460'
         BNH   XMIT3
         L     3,=F'1460'
XMIT3    LTR   3,3
         BP    XMIT4
         LA    3,1                 A CLOSED WINDOW IS ASKED WITH ONE
XMIT4    L     0,UNA
         ST    0,SEGSTART
         AR    0,3
         ST    0,NXT
         L     2,TXPTR
         MVI   FLAGS,X'18'
         BAL   14,SEGMENT
         LA    5,2
XMIT5    BAL   14,PUMP
         LR    6,15
         CLI   STATE,2
         BNE   REFUSED
         CLC   UNA,NXT
         BE    XMIT6
         LTR   6,6
         BZ    XMIT5
         BCT   5,XMIT5
XMIT6    L     3,UNA               WHAT HAS ARRIVED THERE
         S     3,SEGSTART
         BP    XMIT7
         BCT   7,XMIT1
         B     TIMEOUT
XMIT7    LA    7,12
         L     0,TXPTR
         AR    0,3
         ST    0,TXPTR
         L     0,TXLEFT
         SR    0,3
         ST    0,TXLEFT
         L     0,MD75ACT
         AR    0,3
         ST    0,MD75ACT
         B     XMIT1
***********************************************************************
* 4 RECEIVE: BACK WHEN ALL BYTES ASKED FOR ARE HERE
***********************************************************************
RECEIVE  MVC   RXPTR,MD75BUFA
         MVC   RXLEFT,MD75BUFL
         XC    MD75ACT,MD75ACT
         LA    7,60
RECV1    L     3,RXLEFT
         LTR   3,3
         BNP   OKAY
         L     5,RBEND
         S     5,RBOFF
         BP    RECV3
         CLI   STATE,9
         BE    REFUSED
         CLI   HISEOF,1
         BE    CLOSED
         CLI   STATE,2
         BNE   REFUSED
         BAL   14,PUMP
         LTR   15,15
         BZ    RECV1
         BCT   7,RECV1
         B     TIMEOUT
RECV3    CR    3,5
         BNH   RECV4
         LR    3,5
RECV4    LR    5,3
         ST    7,TRIES
         L     2,RXPTR
         L     6,ARB
         A     6,RBOFF
         LR    7,3
         MVCL  2,6
         L     7,TRIES
         L     0,RXPTR
         AR    0,5
         ST    0,RXPTR
         L     0,RXLEFT
         SR    0,5
         ST    0,RXLEFT
         L     0,MD75ACT
         AR    0,5
         ST    0,MD75ACT
         L     0,RBOFF
         AR    0,5
         ST    0,RBOFF
         C     0,RBEND
         BL    RECV1
*  EMPTY: BEGIN AGAIN IN FRONT, AND SAY SO IF THE WINDOW WAS SMALL
         L     5,RBEND
         XC    RBOFF(8),RBOFF
         C     5,=F'8192'
         BL    RECV1
         BAL   14,ACK
         B     RECV1
***********************************************************************
* 5 CLOSE   6 TERMINATE
***********************************************************************
CLOSE    CLI   STATE,2
         BNE   CLOSE9
         LA    7,3
CLOSE1   LA    0,1
         A     0,UNA
         ST    0,NXT
         MVI   FLAGS,X'11'
         SR    3,3
         BAL   14,SEGMENT
         LA    5,2
CLOSE2   BAL   14,PUMP
         CLI   STATE,9
         BE    CLOSE9
         CLC   UNA,NXT
         BNE   CLOSE3
         CLI   HISEOF,1
         BE    CLOSE9
CLOSE3   LTR   15,15
         BZ    CLOSE2
         BCT   5,CLOSE2
         CLC   UNA,NXT
         BE    CLOSE9              HE HAS OUR FIN, THAT IS ENOUGH
         BCT   7,CLOSE1
CLOSE9   MVI   STATE,0
         MVC   MD75SOCK,=F'-1'
         B     OKAY
TERM     CLI   LANUP,1
         BNE   OKAY
         LA    2,SHUTDOWN          ITS ANSWER ENDS THE READ
         BAL   14,WRITECMD
         WAIT  ECB=RECB
         CLOSE (LANIN,,LANOUT)
         MVI   LANUP,0
         B     OKAY
***********************************************************************
* PUMP: WAIT FOR FRAMES OR FOR A SECOND.  R15: 0 FRAMES, 4 A SECOND
***********************************************************************
PUMP     ST    14,RPUMP
         STM   2,8,SPUMP
         CLI   TICKON,1
         BE    PUMP1
         MVI   TICKON,1
         XC    TECB,TECB
         STIMER REAL,TICK,BINTVL=SECOND
PUMP1    WAIT  1,ECBLIST=LIST
         TM    RECB,X'40'
         BO    PUMP2
         MVI   TICKON,0
         LA    15,4
         B     PUMP9
PUMP2    CLI   RECB,X'7F'
         BNE   LANERR
         L     4,ABUFFER
PUMP3    LH    5,0(4)              WHERE THE NEXT ONE BEGINS
         LTR   5,5
         BNP   PUMP8
         LR    8,5
         A     8,ABUFFER
         SR    8,4
         S     8,=F'4'             R8: LENGTH OF THE ETHERNET FRAME
         ST    5,NEXTONE
         CLI   2(4),1
         BNE   PUMP5
         C     8,=F'42'
         BL    PUMP5
         CLC   16(2,4),=X'0806'
         BNE   PUMP4
         BAL   14,ARP
         B     PUMP5
PUMP4    CLC   16(2,4),=X'0800'
         BNE   PUMP5
         BAL   14,INPUT
PUMP5    L     4,NEXTONE
         A     4,ABUFFER
         B     PUMP3
PUMP8    BAL   14,READ
         SR    15,15
PUMP9    LM    2,8,SPUMP
         L     14,RPUMP
         BR    14
*  THE TICK
TICK     STM   14,12,12(13)
         LR    3,15
         DROP  12,11
         USING TICK,3
         L     1,ATECB
         POST  (1)
         LM    14,12,12(13)
         BR    14
ATECB    DC    A(TECB)
         DROP  3
         USING MASD75,12,11
***********************************************************************
* ARP
***********************************************************************
ARP      ST    14,RARP
         CLC   18(6,4),ARPHEAD
         BNE   ARP9
         CLC   24(2,4),=H'2'
         BE    ARP5
         CLC   24(2,4),=H'1'
         BNE   ARP9
         CLC   42(4,4),MYIP
         BNE   ARP9
         XC    OUT(64),OUT
         MVC   OUT+4(6),10(4)
         MVC   OUT+10(6),MYMAC
         MVC   OUT+16(2),=X'0806'
         MVC   OUT+18(6),ARPHEAD
         MVC   OUT+24(2),=H'2'
         MVC   OUT+26(6),MYMAC
         MVC   OUT+32(4),MYIP
         MVC   OUT+36(10),26(4)
         LA    8,60
         BAL   14,SEND
         B     ARP9
ARP5     CLC   32(4,4),HISIP
         BNE   ARP9
         MVC   HISMAC,26(4)
         MVI   HAVEMAC,1
ARP9     L     14,RARP
         BR    14
ASKARP   ST    14,RARP
         XC    OUT(64),OUT
         MVC   OUT+4(6),=X'FFFFFFFFFFFF'
         MVC   OUT+10(6),MYMAC
         MVC   OUT+16(2),=X'0806'
         MVC   OUT+18(6),ARPHEAD
         MVC   OUT+24(2),=H'1'
         MVC   OUT+26(6),MYMAC
         MVC   OUT+32(4),MYIP
         MVC   OUT+42(4),HISIP
         LA    8,60
         BAL   14,SEND
         L     14,RARP
         BR    14
***********************************************************************
* INPUT: ONE IP PACKET AT R4+18
***********************************************************************
INPUT    ST    14,RINPUT
         CLI   STATE,0
         BE    INP9
         CLI   18(4),X'45'
         BNE   INP9
         CLC   34(4,4),MYIP
         BNE   INP9
         CLC   30(4,4),HISIP
         BNE   INP9
         CLI   27(4),6
         BNE   INP9
         TM    24(4),X'3F'
         BNZ   INP9
         CLI   25(4),0
         BNE   INP9
         SR    7,7
         ICM   7,3,20(4)           R7: LENGTH OF THE PACKET
         C     7,=F'40'
         BL    INP9
         LA    1,14(7)
         CR    1,8
         BH    INP9
         CLC   38(2,4),HISPORT
         BNE   INP9
         CLC   40(2,4),MYPORT
         BNE   INP9
         LA    2,18(4)
         LA    3,20
         SR    1,1
         BAL   14,SUM
         C     1,=X'0000FFFF'
         BNE   INP9
         LA    2,30(4)             ADDRESSES, PROTOCOL, LENGTH, TCP
         LR    3,7
         S     3,=F'12'
         LR    1,7
         S     1,=F'14'            PROTOCOL 6, LENGTH OF TCP
         BAL   14,SUM
         C     1,=X'0000FFFF'
         BNE   INP9
         MVC   SEQ,42(4)
         MVC   ACKNO,46(4)
         IC    0,51(4)
         STC   0,INFLAGS
         SR    5,5
         IC    5,50(4)
         SRL   5,4
         SLL   5,2                 R5: LENGTH OF THE TCP HEAD
         S     7,=F'20'
         SR    7,5                 R7: DATA
         BM    INP9
         LA    6,38(4)
         AR    6,5                 R6: WHERE THEY ARE
         TM    INFLAGS,X'04'
         BZ    INP2
         CLI   STATE,1             A RESET MUST FIT
         BNE   INP1
         CLC   ACKNO,NXT
         BNE   INP9
         B     INP1A
INP1     CLC   SEQ,RCVNXT
         BNE   INP9
INP1A    MVI   STATE,9
         B     INP9
INP2     CLI   STATE,1
         BNE   INP3
         CLI   INFLAGS,X'12'
         BNE   INP9
         CLC   ACKNO,NXT
         BNE   INP9
         MVC   UNA,NXT
         SR    0,0
         ICM   0,3,52(4)
         ST    0,PEERWIN
         L     0,SEQ
         AL    0,=F'1'
         ST    0,RCVNXT
         MVI   STATE,2
         BAL   14,ACK
         B     INP9
INP3     CLI   STATE,2
         BNE   INP9
         TM    INFLAGS,X'10'
         BZ    INP9
         L     0,ACKNO             BETWEEN UNA AND NXT?
         SL    0,UNA
         L     1,NXT
         SL    1,UNA
         CLR   0,1
         BH    INP4
         MVC   UNA,ACKNO
         SR    0,0
         ICM   0,3,52(4)
         ST    0,PEERWIN
INP4     LTR   7,7
         BNZ   INP5
         TM    INFLAGS,X'01'
         BZ    INP9
*  DATA, OR THE END. WHAT IS HERE ALREADY IS CUT OFF IN FRONT
INP5     L     1,RCVNXT
         SL    1,SEQ
         CLR   1,7
         BH    INP8                A GAP, OR ALL OF IT OLD
         AR    6,1
         SR    7,1
         BZ    INP7
         L     0,=A(RBSIZE)
         S     0,RBEND
         CR    7,0
         BH    INP8                NO ROOM: HE SENDS IT AGAIN
         L     2,ARB
         A     2,RBEND
         LR    3,7
         ST    7,TAKEN
         MVCL  2,6
         L     7,TAKEN
         L     0,RBEND
         AR    0,7
         ST    0,RBEND
         L     0,RCVNXT
         ALR   0,7
         ST    0,RCVNXT
INP7     TM    INFLAGS,X'01'
         BZ    INP8
         CLI   HISEOF,1
         BE    INP8
         MVI   HISEOF,1
         L     0,RCVNXT
         AL    0,=F'1'
         ST    0,RCVNXT
INP8     BAL   14,ACK
INP9     L     14,RINPUT
         BR    14
***********************************************************************
* ACK. SEGMENT: FLAGS, R3 BYTES AT R2, SEQUENCE NUMBER UNA
***********************************************************************
ACK      ST    14,RACK
         MVI   FLAGS,X'10'
         SR    3,3
         MVC   OUTSEQ,NXT
         BAL   14,SEGM1
         L     14,RACK
         BR    14
SEGMENT  MVC   OUTSEQ,UNA
SEGM1    ST    14,RSEG
         STM   2,8,SSEG
         LR    7,3
         XC    OUT(64),OUT
         MVC   OUT+4(6),HISMAC
         MVC   OUT+10(6),MYMAC
         MVC   OUT+16(2),=X'0800'
         MVC   OUT+18(12),IPHEAD
         LH    0,IPID
         A     0,=F'1'
         STH   0,IPID
         MVC   OUT+22(2),IPID
         MVC   OUT+30(4),MYIP
         MVC   OUT+34(4),HISIP
         MVC   OUT+38(2),MYPORT
         MVC   OUT+40(2),HISPORT
         MVC   OUT+42(4),OUTSEQ
         MVI   OUT+50,X'50'
         MVC   OUT+51(1),FLAGS
         L     0,=A(RBSIZE)
         S     0,RBEND
         STH   0,OUT+52
         LA    5,20                R5: LENGTH OF THE TCP HEAD
         CLI   FLAGS,X'02'
         BE    SEGM2
         MVC   OUT+46(4),RCVNXT
         LTR   7,7
         BZ    SEGM3
         L     0,=A(OUT+58)
         LR    1,7
         LR    3,7
         MVCL  0,2
         LR    1,0                 A ZERO BEHIND FOR AN ODD LENGTH
         MVI   0(1),0
         B     SEGM3
SEGM2    MVI   OUT+50,X'60'
         MVC   OUT+58(4),=X'020405B4'
         LA    5,24
SEGM3    AR    5,7                 R5: HEAD AND DATA
         LA    1,20(5)
         STCM  1,3,OUT+20
         LA    2,OUT+18
         LA    3,20
         SR    1,1
         BAL   14,SUM
         X     1,=X'0000FFFF'
         STCM  1,3,OUT+28
         LA    2,OUT+30
         LA    3,8(5)
         LA    1,6(5)
         BAL   14,SUM
         X     1,=X'0000FFFF'
         STCM  1,3,OUT+54
         LA    8,34(5)
         BAL   14,SEND
         LM    2,8,SSEG
         L     14,RSEG
         BR    14
*  R1: ONES COMPLEMENT SUM OF R3 BYTES AT R2, BEGUN WITH R1. USES R0
SUM      ST    14,RSUM
         LR    0,3
         SRL   0,2
         LTR   0,0
         BZ    SUM3
SUM1     AL    1,0(2)
         BC    12,SUM2
         AL    1,=F'1'
SUM2     LA    2,4(2)
         BCT   0,SUM1
SUM3     LR    0,1
         SRL   0,16
         N     1,=X'0000FFFF'
         AR    1,0
         N     3,=F'3'
         BZ    SUM5
         C     3,=F'2'
         BL    SUM4
         SR    0,0
         ICM   0,3,0(2)
         AR    1,0
         LA    2,2(2)
         S     3,=F'2'
         BZ    SUM5
SUM4     SR    0,0
         ICM   0,2,0(2)
         AR    1,0
SUM5     LA    3,2
SUM6     LR    0,1
         SRL   0,16
         N     1,=X'0000FFFF'
         AR    1,0
         BCT   3,SUM6
         L     14,RSUM
         BR    14
***********************************************************************
* THE 3172.  SEND: OUT, R8 BYTES AND THE HEAD
***********************************************************************
SEND     ST    14,RSEND
         C     8,=F'60'
         BNL   SEND1
         LA    8,60
SEND1    LA    1,4(8)
         STH   1,OUT
         MVC   OUT+2(2),=X'0100'
         LA    2,OUT(1)
         XC    0(2,2),0(2)
         LA    1,2(1)
         STH   1,WCCW+6
         LA    0,OUT
         ST    0,WCCW
         MVI   WCCW,X'01'
         BAL   14,WRITE
         L     14,RSEND
         BR    14
COMMAND  ST    14,RCOMMAND
         BAL   14,WRITECMD
COMMAND1 BAL   14,READ
         WAIT  ECB=RECB
         CLI   RECB,X'7F'
         BNE   LANERR
         L     1,ABUFFER
         CLI   2(1),0              A FRAME, NOT THE ANSWER
         BNE   COMMAND1
         CLC   8(2,1),=H'0'
         BNE   LANERR
         L     14,RCOMMAND
         BR    14
WRITECMD ST    2,WCCW
         MVI   WCCW,X'01'
         MVC   WCCW+6(2),=H'22'
WRITE    ST    14,RWRITE
         XC    WECB,WECB
         EXCP  WIOB
         WAIT  ECB=WECB
         CLI   WECB,X'7F'
         BNE   LANERR
         L     14,RWRITE
         BR    14
READ     ST    14,RWRITE
         XC    RECB,RECB
         EXCP  RIOB
         L     14,RWRITE
         BR    14
*
CLOCK    DC    D'0'
SAVE     DC    18F'0'
SPUMP    DC    7F'0'
SSEG     DC    7F'0'
RPUMP    DC    F'0'
RARP     DC    F'0'
RINPUT   DC    F'0'
RACK     DC    F'0'
RSEG     DC    F'0'
RSUM     DC    F'0'
RSEND    DC    F'0'
RCOMMAND DC    F'0'
RWRITE   DC    F'0'
NEXTONE  DC    F'0'
TAKEN    DC    F'0'
TRIES    DC    F'0'
TXPTR    DC    F'0'
TXLEFT   DC    F'0'
RXPTR    DC    F'0'
RXLEFT   DC    F'0'
SEGSTART DC    F'0'
UNA      DC    F'0'                SENT AND ACKNOWLEDGED UP TO HERE
NXT      DC    F'0'                SENT UP TO HERE
RCVNXT   DC    F'0'                RECEIVED UP TO HERE
OUTSEQ   DC    F'0'
SEQ      DC    F'0'
ACKNO    DC    F'0'
PEERWIN  DC    F'0'
RBOFF    DC    F'0'                GIVEN TO THE CALLER UP TO HERE
RBEND    DC    F'0'                FILLED UP TO HERE
ARB      DC    A(RB)
ABUFFER  DC    A(BUFFER)
LIST     DC    A(RECB)
         DC    X'80',AL3(TECB)
RECB     DC    F'0'
WECB     DC    F'0'
TECB     DC    F'0'
SECOND   DC    F'100'
RIOB     DC    X'42000000',A(RECB),2F'0',A(RCCW),A(LANIN),4F'0'
WIOB     DC    X'42000000',A(WECB),2F'0',A(WCCW),A(LANOUT),4F'0'
RCCW     CCW   X'02',BUFFER,X'20',8192
WCCW     CCW   X'01',OUT,X'20',22
STARTUP  DC    X'0014000007000001000000002000000000000000',H'0'
STARTLAN DC    X'0014000001000002000001000000000000000000',H'0'
LANSTAT  DC    X'0014000004000003000001000000000000000000',H'0'
SHUTDOWN DC    X'0014000008000004000000000000000000000000',H'0'
MYIP     DC    AL1(10,43,61,2)     THIS MVS
GATEIP   DC    AL1(10,43,61,1)     THE GATEWAY
HISIP    DC    F'0'
IPID     DC    H'0'
MYPORT   DC    H'0'
HISPORT  DC    H'0'
MYMAC    DC    XL6'00'
HISMAC   DC    XL6'00'
ARPHEAD  DC    X'000108000604'
IPHEAD   DC    X'450000000000400040060000'
STATE    DC    X'00'               1 CALLING  2 CONNECTED  9 RESET
HISEOF   DC    X'00'
HAVEMAC  DC    X'00'
LANUP    DC    X'00'
TICKON   DC    X'00'
FLAGS    DC    X'00'
INFLAGS  DC    X'00'
         PRINT NOGEN
LANIN    DCB   DDNAME=LANIN,DSORG=PS,MACRF=(E)
LANOUT   DCB   DDNAME=LANOUT,DSORG=PS,MACRF=(E)
         LTORG
OUT      DS    0D,CL1540
BUFFER   DS    0D,CL8192
RBSIZE   EQU   16384
RB       DS    0D,CL16384
*
MD75CB   DSECT
MD75EYE  DS    CL4
MD75LEN  DS    H
MD75VER  DS    H
MD75FUNC DS    H
MD75FLAG DS    H
MD75SOCK DS    F
MD75ERR  DS    F
MD75RET  DS    F
MD75ACT  DS    F
MD75HOST DS    XL4
MD75PORT DS    H
MD75RSV  DS    H
MD75BUFA DS    A
MD75BUFL DS    F
MD75MAX  DS    F
         END   MASD75
