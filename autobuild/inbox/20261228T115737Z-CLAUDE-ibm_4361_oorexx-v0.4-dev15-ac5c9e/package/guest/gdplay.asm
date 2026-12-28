GDPLAY   TITLE 'GDPLAY: RECORDS OF GDDM370 TO A 3270'
***********************************************************************
* DD PIC: THE HEXADECIMAL RECORDS OF GDDM370. DD SCREEN: A 3270 THAT
* VTAM DOES NOT USE. PLAIN EXCP. F3 IS WRITE STRUCTURED FIELD, CCW 11;
* F5 IS ERASE/WRITE, CCW 05.
* ARCHITECTURE: TOM DYER. CODE: CLAUDE (OPUS 5.6), 27 DECEMBER 2026.
***********************************************************************
GDPLAY   CSECT
         STM   14,12,12(13)
         BALR  12,0
         USING *,12
         ST    13,SAVE+4
         LA    13,SAVE
         OPEN  (PIC,(INPUT),SCREEN,(OUTPUT))
         TM    SCREEN+48,X'10'
         BZ    NOTOPEN
RECORD   L     6,=A(BUFFER)
CARD     GET   PIC,LINE
         LA    2,LINE+1
         LA    3,60
BYTE     CLI   0(2),C' '
         BE    SENDIT
         MVC   PAIR,0(2)
         TR    PAIR,HEX-193
         PACK  PACKED(2),PAIR(3)
         MVC   0(1,6),PACKED
         LA    6,1(6)
         LA    2,2(2)
         BCT   3,BYTE
         B     CARD                A FULL LINE GOES ON
SENDIT   L     5,=A(BUFFER)
         SR    6,5
         BNP   RECORD
         BCTR  6,0
         STH   6,CCW+6
         MVI   CCW,X'11'
         CLI   0(5),X'F3'
         BE    SEND1
         MVI   CCW,X'05'
SEND1    XC    ECB,ECB
         EXCP  IOB
         WAIT  ECB=ECB
         CLI   ECB,X'7F'
         BNE   BADIO
         AP    COUNT,=P'1'
         B     RECORD
ENDPIC   UNPK  SAID+8+9(5),COUNT
         OI    SAID+8+13,X'F0'
SAID     WTO   'GDPLAY   00000 RECORDS ARE ON THE SCREEN'
         SR    2,2
LEAVE    CLOSE (PIC,,SCREEN)
         LR    15,2
         L     13,SAVE+4
         L     14,12(13)
         LM    0,12,20(13)
         BR    14
NOTOPEN  WTO   'GDPLAY   THE SCREEN CANNOT BE OPENED'
         LA    2,8
         B     LEAVE
BADIO    UNPK  WRONG+8+30(9),ECB(5)
         UNPK  WRONG+8+39(5),IOB+2(3)
         TR    WRONG+8+30(13),HEXTAB-240
WRONG    WTO   'GDPLAY   INPUT-OUTPUT ERROR   ..............'
         LA    2,12
         B     LEAVE
SAVE     DC    18F'0'
ECB      DC    F'0'
IOB      DC    X'42000000',A(ECB),2F'0',A(CCW),A(SCREEN),4F'0'
CCW      CCW   X'11',BUFFER+1,X'20',1
COUNT    DC    PL3'0'
PACKED   DC    XL2'0'
PAIR     DC    CL2' '
         DC    X'F0'               THE THIRD DIGIT OF THE PACK
HEXTAB   DC    C'0123456789ABCDEF'
LINE     DC    CL133' '
HEX      DC    X'FAFBFCFDFEFF'
         DC    41X'00'
         DC    X'F0F1F2F3F4F5F6F7F8F9'
         PRINT NOGEN
PIC      DCB   DDNAME=PIC,DSORG=PS,MACRF=(GM),EODAD=ENDPIC
SCREEN   DCB   DDNAME=SCREEN,DSORG=PS,MACRF=(E)
         LTORG
BUFFER   DS    0D,CL4400
         END   GDPLAY
