//LANTALK  JOB (1),'3172 LAN',CLASS=A,MSGCLASS=A,MSGLEVEL=(1,1)
//* TWO SYSTEMS SAY HELLO OVER AN IBM 3172 AT 600 (READ) AND 601 (WRITE)
//* ARCHITECTURE: TOM DYER.  CODE: CLAUDE (OPUS 5.6)
//GO       EXEC ASMFCLG,PARM.GO='THE GREETING'
//ASM.SYSIN DD *
LANTALK  CSECT
         STM   14,12,12(13)
         BALR  12,0
         USING *,12
         ST    13,SAVE+4
         LA    13,SAVE
         L     2,0(1)              THE GREETING FROM PARM
         LH    3,0(2)
         LTR   3,3
         BZ    NOPARM
         BCTR  3,0
         EX    3,MOVEPARM
NOPARM   OPEN  (LANIN,(INPUT),LANOUT,(OUTPUT))
         LA    2,STARTUP
         BAL   10,COMMAND
         LA    2,STARTLAN
         BAL   10,COMMAND
         LA    2,LANSTAT
         BAL   10,COMMAND
         MVC   FSRC,BUFFER+22      OUR OWN ADDRESS ON THE LAN
         UNPK  HEX(13),FSRC(7)
         TR    HEX(12),HEXTAB-240
         MVC   TELL+8+20(12),HEX
TELL     WTO   'LANTALK  3172 UP AS ............'
         BAL   10,SEND             TO ALL: HELLO
LISTEN   BAL   10,READ
         LA    4,BUFFER
FRAME    LH    5,0(4)              WHERE THE NEXT FRAME BEGINS
         LTR   5,5
         BZ    LISTEN
         CLI   2(4),1              ETHERNET
         BNE   NEXT
         CLC   16(2,4),FTYPE       AND ONE OF OURS
         BNE   NEXT
         MVC   HEARD+8+15(36),19(4)
HEARD    WTO   'LANTALK  HEARD ....................................'
         CLI   18(4),C'A'
         BE    DONE
         MVC   FDEST,10(4)         ANSWER THE ONE WHO ASKED
         MVI   FKIND,C'A'
         BAL   10,SEND
         B     DONE
NEXT     LA    4,BUFFER(5)
         B     FRAME
DONE     LA    2,SHUTDOWN
         BAL   10,COMMAND
         SR    15,15
LEAVE    LR    2,15
         CLOSE (LANIN,,LANOUT)
         LR    15,2
         L     13,SAVE+4
         L     14,12(13)
         LM    0,12,20(13)
         BR    14
* A COMMAND TO THE 3172, AND ITS ANSWER.  R2: THE COMMAND
COMMAND  ST    10,BACK
         ST    2,WCCW
         MVI   WCCW,X'01'
         MVC   WCCW+6(2),=H'22'
         BAL   10,WRITE
         BAL   10,READ
         CLC   BUFFER+8(2),=H'0'   RETURN CODE
         BNE   REFUSED
         L     10,BACK
         BR    10
SEND     LA    0,FRAMEOUT
         ST    0,WCCW
         MVI   WCCW,X'01'
         MVC   WCCW+6(2),=H'66'
WRITE    XC    WECB,WECB
         EXCP  WIOB
         WAIT  ECB=WECB
         CLI   WECB,X'7F'
         BNE   BADIO
         BR    10
READ     XC    RECB,RECB
         EXCP  RIOB
         WAIT  ECB=RECB
         CLI   RECB,X'7F'
         BNE   BADIO
         BR    10
REFUSED  WTO   'LANTALK  THE 3172 REFUSED A COMMAND'
         LA    15,8
         B     LEAVE
BADIO    WTO   'LANTALK  INPUT-OUTPUT ERROR'
         LA    15,12
         B     LEAVE
MOVEPARM MVC   FTEXT(0),2(2)
SAVE     DC    18F'0'
BACK     DC    F'0'
RECB     DC    F'0'
WECB     DC    F'0'
RIOB     DC    X'42000000',A(RECB),2F'0',A(RCCW),A(LANIN),4F'0'
WIOB     DC    X'42000000',A(WECB),2F'0',A(WCCW),A(LANOUT),4F'0'
RCCW     CCW   X'02',BUFFER,X'20',4096
WCCW     CCW   X'01',FRAMEOUT,X'20',66
STARTUP  DC    X'0014000007000001000000001000000000000000',H'0'
STARTLAN DC    X'0014000001000002000001000000000000000000',H'0'
LANSTAT  DC    X'0014000004000003000001000000000000000000',H'0'
SHUTDOWN DC    X'0014000008000004000000000000000000000000',H'0'
FRAMEOUT DC    H'64',X'0100'
FDEST    DC    XL6'FFFFFFFFFFFF'
FSRC     DC    XL6'00'
FTYPE    DC    X'88B5'             A TYPE FOR LOCAL EXPERIMENTS
FKIND    DC    C'H'
FTEXT    DC    CL45' '
         DC    H'0'
HEX      DC    CL13' '
HEXTAB   DC    C'0123456789ABCDEF'
         PRINT NOGEN
LANIN    DCB   DDNAME=LANIN,DSORG=PS,MACRF=(E)
LANOUT   DCB   DDNAME=LANOUT,DSORG=PS,MACRF=(E)
         LTORG
BUFFER   DS    CL4096
         END   LANTALK
//GO.LANIN  DD UNIT=600
//GO.LANOUT DD UNIT=601
//
