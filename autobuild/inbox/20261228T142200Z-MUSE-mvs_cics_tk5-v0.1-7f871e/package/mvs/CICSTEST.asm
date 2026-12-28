CICSTEST TITLE 'CICS370 TEST - FILE BROWSE TSQ TDQ SYNC'
***********************************************************************
* CICSTEST - sample transaction in batch dress. Connects to the     *
* offworld region, defines CUSTFILE, then direct file ops (no       *
* INQ1 transaction is assumed to exist host-side): write, read,     *
* rewrite, not-found, browse to ENDFILE, TSQ write/read/delete/     *
* QZERO, TDQ write/read, rollback discards a write, delete,         *
* SYNCPOINT through the generic DFHEI1 entry, RETURN, disconnect.   *
* Each step prints to SYSPRINT; final WTO is CICSTEST ALL PASS, or  *
* CICSTEST FAIL with the RESP that failed on SYSPRINT, RC 8.        *
* Expected RESP codes are DFHRESP: 13 NOTFND, 20 ENDFILE, 44 QIDERR. *
* DEFINE text carries REPLACE so a rerun is not DUPREC/INVREQ; the  *
* host must honour that or make DEFINE idempotent. Link with        *
* CICS370 and MASD75. Architecture: Tom Dyer. Code: Muse.           *
***********************************************************************
CICSTEST CSECT
         STM   14,12,12(13)
         LR    12,15
         USING CICSTEST,12,11
         LA    11,1(,12)
         LA    11,4095(,11)
         ST    13,SAVE+4
         LA    2,SAVE
         ST    2,8(13)
         LR    13,2
         OPEN  (SYSPRINT,(OUTPUT))
         CALL  CICCONN,(REGION,RESP)
         BAL   14,CHECK
         LA    2,MSGCONN
         BAL   14,PRINT
         CALL  CICDEFN,(FILE,DEFNTXT,DEFLEN,RESP)
         BAL   14,CHECK
         CALL  CICDEFN,(TDQ,DEFTD,DEFTDLEN,RESP)
         BAL   14,CHECK
         LA    2,MSGDEFN
         BAL   14,PRINT
         MVC   DATALEN,=F'11'
         CALL  CICWRITE,(FILE,KEY1,KEYLEN,DATA1,DATALEN,RESP)
         BAL   14,CHECK
         MVC   DATALEN,=F'11'
         CALL  CICWRITE,(FILE,KEY2,KEYLEN,DATA2,DATALEN,RESP)
         BAL   14,CHECK
         LA    2,MSGWRITE
         BAL   14,PRINT
         CALL  CICSYNC,(RESP)
         BAL   14,CHECK
         MVC   DATALEN,=F'256'
         CALL  CICREAD,(FILE,KEY1,KEYLEN,BUF,DATALEN,RESP)
         BAL   14,CHECK
         CLC   BUF(11),DATA1
         BNE   FAIL
         CLC   DATALEN,=F'11'
         BNE   FAIL
         LA    2,MSGREAD
         BAL   14,PRINT
         MVC   DATALEN,=F'11'
         CALL  CICREWR,(FILE,KEY1,KEYLEN,DATA1B,DATALEN,RESP)
         BAL   14,CHECK
         MVC   DATALEN,=F'256'
         CALL  CICREAD,(FILE,KEY1,KEYLEN,BUF,DATALEN,RESP)
         BAL   14,CHECK
         CLC   BUF(11),DATA1B
         BNE   FAIL
         LA    2,MSGREWR
         BAL   14,PRINT
         MVC   DATALEN,=F'256'
         CALL  CICREAD,(FILE,KEY9,KEYLEN,BUF,DATALEN,RESP)
         MVC   EXPVAL,=F'13'
         BAL   14,CHECKEXP
         LA    2,MSGNOTF
         BAL   14,PRINT
         MVC   BRKEY,KEY1
         MVC   BRKLEN,=F'4'
         CALL  CICSTBR,(FILE,BRKEY,BRKLEN,RESP)
         BAL   14,CHECK
         MVC   DATALEN,=F'256'
         CALL  CICREADN,(FILE,BRKEY,BRKLEN,BUF,DATALEN,RESP)
         BAL   14,CHECK
         CLC   BRKEY,KEY1
         BNE   FAIL
         CLC   BUF(11),DATA1B
         BNE   FAIL
         MVC   DATALEN,=F'256'
         CALL  CICREADN,(FILE,BRKEY,BRKLEN,BUF,DATALEN,RESP)
         BAL   14,CHECK
         CLC   BRKEY,KEY2
         BNE   FAIL
         CLC   BUF(11),DATA2
         BNE   FAIL
         MVC   DATALEN,=F'256'
         CALL  CICREADN,(FILE,BRKEY,BRKLEN,BUF,DATALEN,RESP)
         MVC   EXPVAL,=F'20'
         BAL   14,CHECKEXP
         CALL  CICENDBR,(FILE,RESP)
         BAL   14,CHECK
         LA    2,MSGBRWS
         BAL   14,PRINT
         MVC   DATALEN,=F'8'
         CALL  CICWQTS,(TSQ,TSQDATA,DATALEN,RESP)
         BAL   14,CHECK
         MVC   DATALEN,=F'256'
         CALL  CICRQTS,(TSQ,BUF,DATALEN,RESP)
         BAL   14,CHECK
         CLC   BUF(8),TSQDATA
         BNE   FAIL
         CALL  CICDQTS,(TSQ,RESP)
         BAL   14,CHECK
         MVC   DATALEN,=F'256'
         CALL  CICRQTS,(TSQ,BUF,DATALEN,RESP)
         MVC   EXPVAL,=F'44'
         BAL   14,CHECKEXP
         LA    2,MSGTSQ
         BAL   14,PRINT
         MVC   DATALEN,=F'8'
         CALL  CICWQTD,(TDQ,TDDATA,DATALEN,RESP)
         BAL   14,CHECK
         MVC   DATALEN,=F'256'
         CALL  CICRQTD,(TDQ,BUF,DATALEN,RESP)
         BAL   14,CHECK
         CLC   BUF(8),TDDATA
         BNE   FAIL
         LA    2,MSGTDQ
         BAL   14,PRINT
         MVC   DATALEN,=F'11'
         CALL  CICWRITE,(FILE,KEY3,KEYLEN,DATA2,DATALEN,RESP)
         BAL   14,CHECK
         CALL  CICROLL,(RESP)
         BAL   14,CHECK
         MVC   DATALEN,=F'256'
         CALL  CICREAD,(FILE,KEY3,KEYLEN,BUF,DATALEN,RESP)
         MVC   EXPVAL,=F'13'
         BAL   14,CHECKEXP
         LA    2,MSGROLL
         BAL   14,PRINT
         CALL  CICDEL,(FILE,KEY2,KEYLEN,RESP)
         BAL   14,CHECK
* SYNCPOINT through the generic DFHEI1 entry, FUNC = wire op
         CALL  DFHEI1,(FUNC4625,NAME8,KEY0,KLEN0,DATA0,DLEN0,RESP)
         BAL   14,CHECK
         MVC   DATALEN,=F'256'
         CALL  CICREAD,(FILE,KEY2,KEYLEN,BUF,DATALEN,RESP)
         MVC   EXPVAL,=F'13'
         BAL   14,CHECKEXP
         LA    2,MSGDEL
         BAL   14,PRINT
         CALL  CICRETN,(DATA0,DLEN0,RESP)
         BAL   14,CHECK
         CALL  CICDISC,(RESP)
         BAL   14,CHECK
         LA    2,MSGALL
         BAL   14,PRINT
         WTO   'CICSTEST ALL PASS'
         SR    15,15
         B     EXIT
FAIL     MVC   OUTBUF,MSGFAIL
         L     2,RESP
         BAL   14,NUMOUT
         LA    2,OUTBUF
         BAL   14,PRINT
         WTO   'CICSTEST FAIL'
         LA    15,8
EXIT     ST    15,FINALRC
         CLOSE (SYSPRINT)
         L     15,FINALRC
         L     13,4(13)
         L     14,12(13)
         LM    0,12,20(13)
         BR    14
* CHECK: RESP must be 0. CHECKEXP: RESP must equal EXPVAL.
CHECK    L     2,RESP
         LTR   2,2
         BNZ   FAIL
         BR    14
CHECKEXP CLC   RESP,EXPVAL
         BNE   FAIL
         BR    14
* NUMOUT: R2=value, decimal at OUTBUF+24 (as MQSC370)
NUMOUT   ST    14,NRET
         CVD   2,DBL
         UNPK  NUMBUF(9),DBL+3(5)
         OI    NUMBUF+8,X'F0'
         MVC   OUTBUF+24(9),NUMBUF
         L     14,NRET
         BR    14
* PRINT: R2=80-byte line
PRINT    ST    14,PRRET
         MVC   PRBUF(80),0(2)
         PUT   SYSPRINT,PRBUF
         L     14,PRRET
         BR    14
*
SYSPRINT DCB DSORG=PS,MACRF=(PM),DDNAME=SYSPRINT,RECFM=FB,LRECL=80
SAVE     DS    18F
FINALRC  DC    F'8'
PRRET    DS    F
NRET     DS    F
REGION   DC    CL8'CICS    '
FILE     DC    CL8'CUSTFILE'
TSQ      DC    CL8'TESTQ   '
TDQ      DC    CL8'TESTTD  '
NAME8    DC    CL8' '
RESP     DC    F'0'
EXPVAL   DC    F'0'
KEYLEN   DC    F'4'
BRKLEN   DC    F'4'
DATALEN  DC    F'0'
DEFLEN   DC    F'31'
FUNC4625 DC    F'4625'
KLEN0    DC    F'0'
DLEN0    DC    F'0'
KEY1     DC    CL4'0001'
KEY2     DC    CL4'0002'
KEY3     DC    CL4'0003'
KEY9     DC    CL4'9999'
KEY0     DC    CL4' '
BRKEY    DC    CL4'0001'
DATA1    DC    C'ALICE   100'
DATA1B   DC    C'ALICE   150'
DATA2    DC    C'BOB     200'
TSQDATA  DC    C'TSQDATA1'
TDDATA   DC    C'TDDATA01'
DATA0    DC    CL8' '
DEFNTXT  DC    C'FILE CUSTFILE KEYLEN(4) REPLACE'
DEFTD    DC    C'TDQUEUE TESTTD REPLACE'
DEFTDLEN DC    F'22'
BUF      DS    CL256
DBL      DS    D
NUMBUF   DS    CL9
OUTBUF   DS    CL80
PRBUF    DS    CL80
MSGCONN  DC    CL80'CICSTEST PASS CONNECT'
MSGDEFN  DC    CL80'CICSTEST PASS DEFINE CUSTFILE'
MSGWRITE DC    CL80'CICSTEST PASS WRITE 0001 0002'
MSGREAD  DC    CL80'CICSTEST PASS READ 0001'
MSGREWR  DC    CL80'CICSTEST PASS REWRITE 0001'
MSGNOTF  DC    CL80'CICSTEST PASS READ 9999 NOTFND'
MSGBRWS  DC    CL80'CICSTEST PASS BROWSE ENDFILE'
MSGTSQ   DC    CL80'CICSTEST PASS TSQ QZERO AFTER DELETE'
MSGTDQ   DC    CL80'CICSTEST PASS TDQ WRITE READ'
MSGROLL  DC    CL80'CICSTEST PASS ROLLBACK DISCARDS 0003'
MSGDEL   DC    CL80'CICSTEST PASS DELETE SYNCPOINT DFHEI1'
MSGALL   DC    CL80'CICSTEST ALL PASS'
MSGFAIL  DC    CL80'CICSTEST FAIL RESP='
         LTORG
         END
