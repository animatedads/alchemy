         TITLE 'CUSTMNT: CUSTOMER MAINTENANCE ON MVS'
***********************************************************************
* THE AS/400'S CUSTOMER SCREEN (CUSTMNT.DSPF) UNDER TSO.  IT WENT OVER
* THE DESIGNER'S FORM TO BMS (CUSTSET.BMS): TOOLS/DDS2BMS.REX.
* THE CUSTOMERS ARE A VSAM FILE WITH KEYS, DD CUSTFILE (CUSTFILE.JCL).
*   ENTER  ANOTHER NUMBER: SHOW HIM.  THE SAME NUMBER: KEEP WHAT WAS
*          TYPED.  PF6 ADDS, PF4 DELETES, PF8 IS THE NEXT, PF3 ENDS
* NO RECORD IS HELD WHILE SOMEBODY THINKS: BEFORE A CHANGE IT IS READ
* AGAIN AND COMPARED WITH WHAT WAS SHOWN.  THE FILE ITSELF LETS ONE
* PERSON IN AT A TIME, BY ITS SHAREOPTIONS(2 3).
* ARCHITECTURE: TOM DYER.  CODE: CLAUDE (OPUS 5.6), 27 DECEMBER 2026
***********************************************************************
CUSTMNT  CSECT
         STM   14,12,12(13)
         BALR  12,0
         USING *,12,11
         LA    11,2048(12)
         LA    11,2048(11)
         ST    13,SAVE+4
         LA    13,SAVE
         OPEN  (CUSTACB)
         LTR   15,15
         BNZ   NOFILE
         STFSMODE ON,INITIAL=YES
         MVC   MSG(L'HELLO),HELLO
LOOP     TIME  DEC
         ST    1,DOUBLE
         UNPK  WORK(7),DOUBLE(4)   00YYDDD
         MVC   DAY(2),WORK+2
         MVI   DAY+2,C'.'
         MVC   DAY+3(3),WORK+4
         LA    1,CUSTREC
         BAL   14,PANEL
         LTR   15,15
         BNZ   OUT
         MVC   MSG,BLANKS
         CLI   PANELAID,X'7D'      ENTER
         BE    ENTER
         CLI   PANELAID,X'F3'      PF3
         BE    OUT
         CLI   PANELAID,X'F6'      PF6
         BE    ADD
         CLI   PANELAID,X'F4'      PF4
         BE    DELETE
         CLI   PANELAID,X'F8'      PF8
         BE    NEXT
         CLI   PANELAID,X'6D'      CLEAR: JUST SHOW IT AGAIN
         BE    LOOP
         MVC   MSG(L'NOKEY),NOKEY
         B     LOOP
*
ENTER    BAL   10,GETKEY
         CLC   KEY,SHOWN
         BE    KEEP
         GET   RPL=READN
         LTR   15,15
         BZ    FOUND
         LA    2,READN
         CLI   READN+15,X'10'      NO SUCH RECORD
         BNE   VSAMBAD
         BAL   10,EMPTY
         MVC   MSG(L'NOBODY),NOBODY
         B     LOOP
FOUND    BAL   10,SHOWREC
         B     LOOP
*
NEXT     OC    CUST#,BLANKS
         CLC   CUST#,BLANKS
         BNE   NEXT1
         MVC   KEY,=C'000000'
         B     NEXT2
NEXT1    BAL   10,GETKEY
NEXT2    PACK  DOUBLE,KEY
         AP    DOUBLE,=P'1'
         UNPK  KEY,DOUBLE
         OI    KEY+5,X'F0'
         GET   RPL=READG
         LTR   15,15
         BZ    NEXT3
         LA    2,READG
         CLI   READG+15,X'10'
         BNE   VSAMBAD
         MVC   MSG(L'NOMORE),NOMORE
         B     LOOP
NEXT3    MVC   KEY,RECNO
         BAL   10,SHOWREC
         B     LOOP
*
KEEP     BAL   10,GETDATA
         GET   RPL=READU           NOW IT IS HELD
         LTR   15,15
         BNZ   GONE
         CLC   NOWREC,OLDREC
         BNE   CHANGED
         MVC   NOWREC+6(30),NAME
         MVC   NOWREC+45(7),NEWLIMIT
         MVC   NOWREC+52(6),DAY
         PUT   RPL=READU           AND FREE AGAIN
         LA    2,READU
         LTR   15,15
         BNZ   VSAMBAD
         MVC   RECORD,NOWREC
         BAL   10,SHOWREC
         MVC   MSG(L'KEPT),KEPT
         B     LOOP
CHANGED  ENDREQ RPL=READU
         MVC   RECORD,NOWREC
         BAL   10,SHOWREC
         MVC   MSG,BLANKS
         MVC   MSG(L'OTHER),OTHER
         B     LOOP
GONE     LA    2,READU
         CLI   READU+15,X'10'
         BNE   VSAMBAD
         BAL   10,EMPTY
         MVC   MSG(L'DELETED),DELETED
         B     LOOP
*
ADD      BAL   10,GETKEY
         BAL   10,GETDATA
         MVC   RECORD,BLANKS
         MVC   RECNO,KEY
         MVC   RECNAME,NAME
         MVC   RECBAL,=C'000000000'
         MVC   RECLIM,NEWLIMIT
         MVC   RECDAY,DAY
         PUT   RPL=WRITER
         LTR   15,15
         BZ    ADDED
         LA    2,WRITER
         CLI   WRITER+15,X'08'     THE KEY IS THERE
         BNE   VSAMBAD
         MVC   MSG(L'TAKEN),TAKEN
         B     LOOP
ADDED    BAL   10,SHOWREC
         MVC   MSG(L'NEW),NEW
         B     LOOP
*
DELETE   BAL   10,GETKEY
         CLC   KEY,SHOWN           ONLY WHO IS ON THE SCREEN
         BE    ASK
         MVC   MSG(L'FIRST),FIRST
         B     LOOP
ASK      MVI   ANSWER,C' '
         LA    1,CONFIRM
         BAL   14,PANEL
         LTR   15,15
         BNZ   OUT
         OI    ANSWER,C' '
         CLI   ANSWER,C'N'
         BE    LOOP
         CLI   PANELAID,X'F3'
         BE    LOOP
         CLI   ANSWER,C'Y'
         BNE   ASK
         GET   RPL=READU
         LTR   15,15
         BNZ   GONE
         CLC   NOWREC,OLDREC
         BNE   CHANGED
         ERASE RPL=READU
         LA    2,READU
         LTR   15,15
         BNZ   VSAMBAD
         BAL   10,EMPTY
         MVC   MSG(L'DELETED),DELETED
         B     LOOP
*
VSAMBAD  STC   15,WORK             R2 -> THE RPL
         MVC   WORK+1(1),15(2)
         UNPK  WORK+4(5),WORK(3)
         TR    WORK+4(4),HEX-240
         MVC   MSG(L'BAD),BAD
         MVC   MSG+L'BAD(4),WORK+4
         B     LOOP
*
*  THE NUMBER AS KEYED -> KEY
GETKEY   LA    1,CUST#
         LA    0,L'CUST#
         BAL   14,NUMBER
         LTR   15,15
         BNZ   BADKEY
         MVC   KEY,NUM+9
         CLC   KEY,=C'000000'
         BNER  10
BADKEY   MVC   MSG(L'WRONGKEY),WRONGKEY
         B     LOOP
*  NAME AND LIMIT AS KEYED
GETDATA  CLC   NAME,BLANKS
         BE    BADNAME
         LA    1,LIMIT
         LA    0,L'LIMIT
         BAL   14,NUMBER
         CH    15,=H'4'
         BE    BADLIMIT
         MVC   NEWLIMIT,NUM+8      EMPTY IS NOTHING
         BR    10
BADNAME  MVC   MSG(L'NONAME),NONAME
         B     LOOP
BADLIMIT MVC   MSG(L'WRONGLIM),WRONGLIM
         B     LOOP
*
*  RECORD -> THE SCREEN.  IT IS THE ONE SHOWN FROM NOW ON
SHOWREC  MVC   OLDREC,RECORD
         MVC   SHOWN,RECNO
         PACK  DOUBLE,RECNO
         MVC   WORK(8),=X'4020202020202120'
         ED    WORK(8),DOUBLE+4
         LA    2,CUST#
         LA    3,L'CUST#
         BAL   14,LEFT
         MVC   NAME,RECNAME
         PACK  DOUBLE,RECLIM
         MVC   WORK(8),=X'4020202020202120'
         ED    WORK(8),DOUBLE+4
         LA    2,LIMIT
         LA    3,L'LIMIT
         BAL   14,LEFT
         ZAP   TIMES,DOUBLE+4(4)
         MP    TIMES,=P'100'       POUNDS TO PENCE
         PACK  DOUBLE,RECBAL
         MVC   WORK(14),=X'40206B2020206B2020214B202060'
         ED    WORK(14),DOUBLE+3
         MVC   BALANCE,WORK+1
         MVI   BALANCE-1,X'F0'     ITS ATTRIBUTE BYTE: PLAIN
         CP    DOUBLE,TIMES
         BNHR  10
         MVI   BALANCE-1,X'F8'     BRIGHT: OVER THE LIMIT
         MVC   MSG+8(L'OVER),OVER  BEHIND  KEPT.  OR  ADDED.
         BR    10
*  WORK, EIGHT PLACES, FROM ITS FIRST DIGIT ON -> R2, LENGTH R3
*  ON A 3270 ONE TYPES OVER A NUMBER FROM THE LEFT
LEFT     LA    1,WORK
LEFT1    CLI   0(1),C' '
         BNE   LEFT2
         LA    1,1(1)
         B     LEFT1
LEFT2    MVC   WORK+8(8),BLANKS
         BCTR  3,0
         EX    3,LEFTM
         BR    14
LEFTM    MVC   0(*-*,2),0(1)
*  NOBODY IS SHOWN
EMPTY    MVC   SHOWN,BLANKS
         MVC   NAME,BLANKS
         MVC   BALANCE,BLANKS
         MVC   LIMIT,BLANKS
         BR    10
*
*  DIGITS AT R1, LENGTH R0 -> NUM.  R15: 0, 4 NOT A NUMBER, 8 EMPTY
NUMBER   MVC   NUM,=15C'0'
         LR    2,1
         LR    3,0
         LA    15,8
NUM1     CLI   0(2),C' '
         BE    NUM2
         CLI   0(2),0
         BE    NUM2
         CLI   0(2),C'0'
         BL    NUM3
         CLI   0(2),C'9'
         BH    NUM3
         MVC   NUM(14),NUM+1
         MVC   NUM+14(1),0(2)
         SR    15,15
NUM2     LA    2,1(2)
         BCT   3,NUM1
         BR    14
NUM3     LA    15,4
         BR    14
*
NOFILE   TPUT  NOFILEM,L'NOFILEM
         B     BACK
OUT      STLINENO LINE=1,MODE=OFF
         CLOSE (CUSTACB)
BACK     L     13,SAVE+4
         LM    14,12,12(13)
         SR    15,15
         BR    14
*
SAVE     DC    18F'0'
DOUBLE   DS    D
TIMES    DS    PL6
WORK     DS    CL16
NUM      DS    CL15
KEY      DS    CL6
SHOWN    DC    CL6' '
NEWLIMIT DS    CL7
BLANKS   DC    CL80' '
HEX      DC    C'0123456789ABCDEF'
RECORD   DS    0CL80               THE RECORD: ALL OF IT CAN BE READ
RECNO    DS    CL6
RECNAME  DS    CL30
RECBAL   DS    CL9                 PENCE, THE SIGN IN THE LAST ZONE
RECLIM   DS    CL7                 POUNDS
RECDAY   DS    CL6                 LAST CHANGED
         DS    CL22
OLDREC   DS    CL80                AS IT WAS SHOWN
NOWREC   DS    CL80                AS IT IS NOW
HELLO    DC    C'KEY A NUMBER, OR PRESS PF8.'
NOKEY    DC    C'THAT KEY DOES NOTHING HERE.'
NOBODY   DC    C'NO SUCH CUSTOMER. KEY NAME AND LIMIT; PF6 ADDS IT.'
NOMORE   DC    C'NO CUSTOMER COMES BEHIND THIS ONE.'
KEPT     DC    C'KEPT.'
NEW      DC    C'ADDED.'
DELETED  DC    C'DELETED.'
TAKEN    DC    C'THAT NUMBER IS TAKEN.'
FIRST    DC    C'SHOW THE CUSTOMER FIRST.'
OVER     DC    C'THE BALANCE IS OVER THE LIMIT.'
OTHER    DC    C'SOMEBODY CHANGED IT MEANWHILE. LOOK, AND KEY AGAIN.'
WRONGKEY DC    C'A CUSTOMER NUMBER HAS DIGITS ONLY, AND IS NOT NOUGHT.'
WRONGLIM DC    C'THE LIMIT IS WHOLE POUNDS: DIGITS ONLY.'
NONAME   DC    C'A CUSTOMER NEEDS A NAME.'
BAD      DC    C'VSAM REFUSED IT, RETURN CODE AND REASON '
NOFILEM  DC    C'CUSTFILE DOES NOT OPEN: NOT ALLOCATED, OR IN USE'
CUSTACB  ACB   AM=VSAM,DDNAME=CUSTFILE,MACRF=(KEY,DIR,OUT)
READN    RPL   AM=VSAM,ACB=CUSTACB,AREA=RECORD,AREALEN=80,RECLEN=80,   X
               ARG=KEY,OPTCD=(KEY,DIR,SYN,NUP,KEQ,FKS,MVE)
READG    RPL   AM=VSAM,ACB=CUSTACB,AREA=RECORD,AREALEN=80,RECLEN=80,   X
               ARG=KEY,OPTCD=(KEY,DIR,SYN,NUP,KGE,FKS,MVE)
READU    RPL   AM=VSAM,ACB=CUSTACB,AREA=NOWREC,AREALEN=80,RECLEN=80,   X
               ARG=KEY,OPTCD=(KEY,DIR,SYN,UPD,KEQ,FKS,MVE)
WRITER   RPL   AM=VSAM,ACB=CUSTACB,AREA=RECORD,AREALEN=80,RECLEN=80,   X
               ARG=KEY,OPTCD=(KEY,DIR,SYN,NUP,KEQ,FKS,MVE)
*INCLUDE MAP CUSTREC
*INCLUDE MAP CONFIRM
*INCLUDE PANEL
         LTORG
         END   CUSTMNT
