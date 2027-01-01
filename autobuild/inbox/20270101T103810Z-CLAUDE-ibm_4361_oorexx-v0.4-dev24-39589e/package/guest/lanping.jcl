//LANPING  JOB (1),'PING 3172',CLASS=A,MSGCLASS=A,MSGLEVEL=(1,1)
//* ANSWERS ARP AND PING OVER AN IBM 3172 AT 600 (READ) AND 601 (WRITE)
//* UNTIL  P LANPING.   PARM: OWN ADDRESS, AND ONE TO PING FOUR TIMES
//* ARCHITECTURE: TOM DYER.  CODE: CLAUDE (OPUS 5.6)
//* ARP: RFC 826   IP: RFC 791   ICMP ECHO: RFC 792
//GO       EXEC ASMFCLG,PARM.GO='10.43.61.2,10.43.61.1'
//ASM.SYSIN DD *
LANPING  CSECT
         STM   14,12,12(13)
         BALR  12,0
         USING *,12
         ST    13,SAVE+4
         LA    13,SAVE
         L     2,0(1)
         LH    3,0(2)              R3: WHAT IS LEFT OF PARM
         LA    2,2(2)              R2: WHERE
         LA    6,MYIP
         BAL   11,GETIP
         LTR   3,3
         BZ    NOTARGET
         LA    2,1(2)
         BCTR  3,0
         LA    6,HISIP
         BAL   11,GETIP
         MVI   ASKING,1
NOTARGET EXTRACT COMMAD,'S',FIELDS=(COMM)
         L     1,COMMAD
         L     1,0(1)              THE ECB THAT STOP POSTS
         ST    1,STOPECB
         MVI   STOPECB,X'80'       LAST OF THE LIST
         OPEN  (LANIN,(INPUT),LANOUT,(OUTPUT))
         LA    2,STARTUP
         BAL   11,COMMAND
         LA    2,STARTLAN
         BAL   11,COMMAND
         LA    2,LANSTAT
         BAL   11,COMMAND
         L     4,ABUFFER
         MVC   MYMAC,22(4)
         LA    2,MYIP
         LA    6,TELL+8+12
         BAL   11,EDIP
         UNPK  HEX(13),MYMAC(7)
         TR    HEX(12),HEXTAB-240
         MVC   TELL+8+33(12),HEX
TELL     WTO   'LANPING  IS ...............  LAN ............'
         BAL   10,READ
         CLI   ASKING,1
         BNE   LISTEN
         BAL   11,ASKARP
*  MVS SWAPS OUT WHO WAITS LONG, AND THEN WAITS FOR THE END OF THE
*  OPEN READ, WHICH IS THE NEXT PACKET. UNTIL THEN STOP IS NOT HEARD.
*  A TICK EVERY 0.4 SECONDS KEEPS THIS PROGRAM IN STORAGE.
LISTEN   CLI   TICKING,1
         BE    LISTEN1
         MVI   TICKING,1
         STIMER REAL,TICK,BINTVL=TICKTIME
LISTEN1  WAIT  1,ECBLIST=LIST
         L     1,STOPECB
         TM    0(1),X'40'
         BO    STOP
         TM    RECB,X'40'
         BZ    LISTEN
         CLI   RECB,X'7F'
         BNE   BADIO
         L     4,ABUFFER
FRAME    LH    5,0(4)              WHERE THE NEXT ONE BEGINS
         LTR   5,5
         BZ    AGAIN
         LR    8,5
         A     8,ABUFFER
         SR    8,4
         S     8,=F'4'             R8: LENGTH OF THE ETHERNET FRAME
         CLI   2(4),1
         BNE   NEXT
         CLC   16(2,4),ARPTYPE
         BE    ARP
         CLC   16(2,4),IPTYPE
         BE    IP
NEXT     LR    4,5
         A     4,ABUFFER
         B     FRAME
AGAIN    BAL   10,READ
         B     LISTEN
*  ARP: WHO HAS AN ADDRESS
ARP      C     8,=F'42'
         BL    NEXT
         CLC   18(6,4),ARPHEAD     ETHERNET, IP
         BNE   NEXT
         CLC   24(2,4),=H'2'
         BE    ARPANS
         CLC   24(2,4),=H'1'
         BNE   NEXT
         CLC   42(4,4),MYIP
         BNE   NEXT
         BAL   11,COPY
         MVC   OUT+4(6),10(4)      TO THE ONE WHO ASKED
         MVC   OUT+10(6),MYMAC
         MVC   OUT+24(2),=H'2'
         MVC   OUT+26(6),MYMAC
         MVC   OUT+32(4),MYIP
         MVC   OUT+36(10),26(4)
         BAL   11,SEND
         B     NEXT
ARPANS   CLI   ASKING,1
         BNE   NEXT
         CLC   32(4,4),HISIP
         BNE   NEXT
         MVC   HISMAC,26(4)
         MVI   ASKING,2
         BAL   11,ECHO
         B     NEXT
*  IP: ONLY WHOLE ICMP PACKETS FOR US, WITHOUT OPTIONS
IP       C     8,=F'42'
         BL    NEXT
         CLI   18(4),X'45'
         BNE   NEXT
         CLC   34(4,4),MYIP
         BNE   NEXT
         CLI   27(4),1
         BNE   NEXT
         TM    24(4),X'3F'         A PART OF A LARGER ONE
         BNZ   NEXT
         CLI   25(4),0
         BNE   NEXT
         SR    7,7
         ICM   7,3,20(4)           R7: LENGTH OF THE PACKET
         C     7,=F'28'
         BL    NEXT
         LA    1,14(7)
         CR    1,8
         BH    NEXT
         LA    2,18(4)
         LA    3,20
         BAL   9,CHECKSUM
         C     1,=X'0000FFFF'
         BNE   BADSUM
         LA    2,38(4)
         LR    3,7
         S     3,=F'20'
         BAL   9,CHECKSUM
         C     1,=X'0000FFFF'
         BNE   BADSUM
         CLI   38(4),8
         BE    PINGED
         CLI   38(4),0
         BNE   NEXT
         CLC   42(2,4),ECHOID
         BNE   NEXT
         CLC   30(4,4),HISIP
         BNE   NEXT
         LA    2,30(4)
         LA    6,REPLY+8+22
         BAL   11,EDIP
         IC    1,45(4)
         STC   1,REPLY+8+15
         OI    REPLY+8+15,X'F0'
REPLY    WTO   'LANPING  REPLY . FROM ...............'
         CLI   45(4),4
         BNL   NEXT
         BAL   11,ECHO
         B     NEXT
PINGED   LA    8,14(7)             WITHOUT THE PADDING
         BAL   11,COPY
         MVC   OUT+4(6),10(4)
         MVC   OUT+10(6),MYMAC
         MVC   OUT+30(4),34(4)
         MVC   OUT+34(4),30(4)
         MVI   OUT+26,64           TIME TO LIVE
         MVI   OUT+38,0            ECHO REPLY
         BAL   11,SUMS
         BAL   11,SEND
         AP    COUNT,=P'1'
         CP    COUNT,=P'1'
         BNE   NEXT
         LA    2,30(4)
         LA    6,FIRST+8+19
         BAL   11,EDIP
FIRST    WTO   'LANPING  PINGED BY ...............'
         B     NEXT
BADSUM   WTO   'LANPING  WRONG CHECKSUM, PACKET DROPPED'
         B     NEXT
*
STOP     TTIMER CANCEL
         LA    2,SHUTDOWN          ITS ANSWER ENDS THE READ
         BAL   10,WRITECMD
         WAIT  ECB=RECB
         UNPK  STOPPED+8+19(7),COUNT
         OI    STOPPED+8+25,X'F0'
STOPPED  WTO   'LANPING  ANSWERED  0000000 PINGS'
         SR    15,15
LEAVE    LR    2,15
         CLOSE (LANIN,,LANOUT)
         LR    15,2
         L     13,SAVE+4
         L     14,12(13)
         LM    0,12,20(13)
         BR    14
*  ASK WHO HAS HISIP
ASKARP   XC    OUT(64),OUT
         MVC   OUT+4(6),=6X'FF'
         MVC   OUT+10(6),MYMAC
         MVC   OUT+16(2),ARPTYPE
         MVC   OUT+18(6),ARPHEAD
         MVC   OUT+24(2),=H'1'
         MVC   OUT+26(6),MYMAC
         MVC   OUT+32(4),MYIP
         MVC   OUT+42(4),HISIP
         LA    8,60
         B     SEND
*  SEND THE NEXT ECHO REQUEST
ECHO     XC    OUT(104),OUT
         MVC   OUT+4(6),HISMAC
         MVC   OUT+10(6),MYMAC
         MVC   OUT+16(2),IPTYPE
         MVC   OUT+18(12),IPHEAD
         MVC   OUT+30(4),MYIP
         MVC   OUT+34(4),HISIP
         MVI   OUT+38,8
         MVC   OUT+42(2),ECHOID
         LH    1,SEQ
         LA    1,1(1)
         STH   1,SEQ
         STH   1,OUT+44
         MVC   OUT+46(L'TEXT),TEXT
         LA    7,84
         LA    8,98
         ST    11,BACK2
         BAL   11,SUMS
         BAL   11,SEND
         L     11,BACK2
         BR    11
*  BOTH CHECKSUMS OF OUT.   R7: LENGTH OF THE PACKET
SUMS     XC    OUT+28(2),OUT+28
         LA    2,OUT+18
         LA    3,20
         BAL   9,CHECKSUM
         X     1,=X'0000FFFF'
         STCM  1,3,OUT+28
         XC    OUT+40(2),OUT+40
         LA    2,OUT+38
         LR    3,7
         S     3,=F'20'
         BAL   9,CHECKSUM
         X     1,=X'0000FFFF'
         STCM  1,3,OUT+40
         BR    11
*  R1: ONES COMPLEMENT SUM OF R3 BYTES AT R2
CHECKSUM SR    1,1
SUM2     C     3,=F'2'
         BL    SUM1
         SR    0,0
         ICM   0,3,0(2)
         AR    1,0
         LA    2,2(2)
         S     3,=F'2'
         B     SUM2
SUM1     LTR   3,3
         BZ    FOLD
         SR    0,0
         ICM   0,2,0(2)
         AR    1,0
FOLD     LA    3,2
FOLD1    LR    0,1
         SRL   0,16
         N     1,=X'0000FFFF'
         AR    1,0
         BCT   3,FOLD1
         BR    9
*  THE FRAME AT R4 TO OUT
COPY     XC    OUT(70),OUT
         LA    0,OUT
         LA    1,4(8)
         LR    2,4
         LR    3,1
         MVCL  0,2
         BR    11
*  SEND OUT, R8 BYTES AND ITS HEAD
SEND     ST    11,BACK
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
         BAL   10,WRITE
         L     11,BACK
         BR    11
*  A COMMAND TO THE 3172 AND ITS ANSWER
COMMAND  BAL   10,WRITECMD
         BAL   10,READ
         WAIT  ECB=RECB
         CLI   RECB,X'7F'
         BNE   BADIO
         L     1,ABUFFER
         CLC   8(2,1),=H'0'
         BCR   8,11
         WTO   'LANPING  THE 3172 REFUSED A COMMAND'
         LA    15,8
         B     LEAVE
WRITECMD ST    2,WCCW
         MVI   WCCW,X'01'
         MVC   WCCW+6(2),=H'22'
WRITE    XC    WECB,WECB
         EXCP  WIOB
         WAIT  ECB=WECB
         CLI   WECB,X'7F'
         BCR   8,10
BADIO    WTO   'LANPING  INPUT-OUTPUT ERROR'
         LA    15,12
         B     LEAVE
READ     XC    RECB,RECB
         EXCP  RIOB
         BR    10
*  THE TICK
TICK     STM   14,12,12(13)
         LR    12,15
         DROP  12
         USING TICK,12
         STIMER REAL,TICK,BINTVL=TICKTIME
         LM    14,12,12(13)
         BR    14
TICKTIME DC    F'40'
         DROP  12
         USING LANPING+6,12
*  PARM TO AN ADDRESS AT R6
GETIP    LA    7,4
GETIP1   SR    1,1
GETIP2   LTR   3,3
         BZ    GETIP3
         CLI   0(2),C','
         BE    GETIP3
         CLI   0(2),C'.'
         BE    GETIP4
         SR    0,0
         IC    0,0(2)
         N     0,=F'15'
         MH    1,=H'10'
         AR    1,0
         LA    2,1(2)
         BCTR  3,0
         B     GETIP2
GETIP4   STC   1,0(6)
         LA    6,1(6)
         LA    2,1(2)
         BCTR  3,0
         BCT   7,GETIP1
         BR    11
GETIP3   STC   1,0(6)
         BR    11
*  THE ADDRESS AT R2 AS TEXT AT R6
EDIP     MVC   0(15,6),=CL15' '
         LA    7,4
EDIP1    SR    0,0
         IC    0,0(2)
         CVD   0,DWORD
         UNPK  NUM(3),DWORD+6(2)
         OI    NUM+2,X'F0'
         CLI   NUM,C'0'
         BNE   EDIP3
         CLI   NUM+1,C'0'
         BNE   EDIP2
         MVC   0(1,6),NUM+2
         LA    6,1(6)
         B     EDIP4
EDIP2    MVC   0(2,6),NUM+1
         LA    6,2(6)
         B     EDIP4
EDIP3    MVC   0(3,6),NUM
         LA    6,3(6)
EDIP4    BCT   7,EDIP5
         BR    11
EDIP5    MVI   0(6),C'.'
         LA    6,1(6)
         LA    2,1(2)
         B     EDIP1
*
DWORD    DC    D'0'
SAVE     DC    18F'0'
BACK     DC    F'0'
BACK2    DC    F'0'
COMMAD   DC    F'0'
ABUFFER  DC    A(BUFFER)
LIST     DC    A(RECB)
STOPECB  DC    F'0'
RECB     DC    F'0'
WECB     DC    F'0'
RIOB     DC    X'42000000',A(RECB),2F'0',A(RCCW),A(LANIN),4F'0'
WIOB     DC    X'42000000',A(WECB),2F'0',A(WCCW),A(LANOUT),4F'0'
RCCW     CCW   X'02',BUFFER,X'20',8192
WCCW     CCW   X'01',OUT,X'20',22
STARTUP  DC    X'0014000007000001000000002000000000000000',H'0'
STARTLAN DC    X'0014000001000002000001000000000000000000',H'0'
LANSTAT  DC    X'0014000004000003000001000000000000000000',H'0'
SHUTDOWN DC    X'0014000008000004000000000000000000000000',H'0'
SEQ      DC    H'0'
TICKING  DC    X'0'
         DS    0H
MYIP     DC    F'0'
HISIP    DC    F'0'
MYMAC    DC    XL6'00'
         DC    X'00'
HISMAC   DC    XL6'00'
ARPTYPE  DC    X'0806'
IPTYPE   DC    X'0800'
ARPHEAD  DC    X'000108000604'
IPHEAD   DC    X'450000540000000040010000'
ECHOID   DC    X'4361'
ASKING   DC    X'00'
COUNT    DC    PL4'0'
NUM      DC    CL3' '
HEX      DC    CL13' '
HEXTAB   DC    C'0123456789ABCDEF'
TEXT     DC    C'PING FROM MVS 3.8J ON A SYSTEM/370 IN OOREXX'
         PRINT NOGEN
LANIN    DCB   DDNAME=LANIN,DSORG=PS,MACRF=(E)
LANOUT   DCB   DDNAME=LANOUT,DSORG=PS,MACRF=(E)
         LTORG
OUT      DS    0D,CL1540
BUFFER   DS    0D,CL8192
         END   LANPING
//GO.LANIN  DD UNIT=600
//GO.LANOUT DD UNIT=601
//
