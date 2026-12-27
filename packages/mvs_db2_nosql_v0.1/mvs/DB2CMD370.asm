DB2CMD   TITLE 'DB2 BATCH COMMANDS FOR MVS 3.8 - SPUFI SHAPE'
***********************************************************************
* DB2CMD370 - SPUFI-shaped batch SQL: one statement per SYSIN card   *
* (80 cols, upper case), answers on SYSPRINT: SQLCODE, SQLSTATE,     *
* affected rows and result rows (values separated by |, rows by ;).  *
* COMMIT and ROLLBACK cards work. SQL executes in estate             *
* SQLite via Rexx/SQL and DB370.                             *
* Architecture: Tom Dyer. Code: Muse.                               *
***********************************************************************
DB2CMD   CSECT
         USING DB2CMD,12,11
         STM   14,12,12(13)
         LR    12,15
         LA    11,1(,12)
         LA    11,4095(,11)
         ST    13,SAVE+4
         LA    2,SAVE
         ST    2,8(13)
         LR    13,2
         OPEN  (SYSIN,(INPUT),SYSPRINT,(OUTPUT))
         LA    2,MSGSTART
         BAL   14,PRINT
         CALL  DBCONN,(LOC,SQLCA)
         L     2,SQLCODE
         LTR   2,2
         BNZ   CONNFAIL
         LA    2,MSGCONN
         BAL   14,PRINT
READLP   GET   SYSIN,CARD
         MVC   OUTBUF,BLANKS2
         MVC   OUTBUF(80),CARD
         LA    2,OUTBUF
         BAL   14,PRINT
         BAL   14,RUNCARD
         B     READLP
EOF      CALL  DBDISC,(SQLCA)
         LA    2,MSGEND
         BAL   14,PRINT
         CLOSE (SYSIN,,SYSPRINT)
         L     15,FINALRC
         B     EXIT
CONNFAIL LA    2,MSGFAIL
         BAL   14,PRINT
         CLOSE (SYSIN,,SYSPRINT)
         LA    15,8
EXIT     ST    15,FINALRC
         L     15,FINALRC
         L     13,4(13)
         L     14,12(13)
         LM    0,12,20(13)
         BR    14
*
RUNCARD  ST    14,PRET
* trim card length
         LA    6,80
TRIMLP   LTR   6,6
         BZ    TRIMD
         LA    8,CARD-1
         AR    8,6
         CLI   0(8),X'40'
         BNE   TRIMD
         BCTR  6,0
         B     TRIMLP
TRIMD    ST    6,SQLLEN
         MVC   FUNC,=F'1'
         CLC   CARD(6),=C'COMMIT'
         BNE   NOTCOM
         MVC   FUNC,=F'6'
NOTCOM   CLC   CARD(8),=C'ROLLBACK'
         BNE   NOTROL
         MVC   FUNC,=F'7'
NOTROL   MVC   ROWBUF,BLANKS2
         CALL  DSNHLI,(FUNC,SQLCA,CARDPTR,SQLLENP,HANDLE,ROWBUF,ROWLEN)
         MVC   OUTBUF,BLANKS2
         MVC   OUTBUF(8),=C'SQLCODE '
         L     2,SQLCODE
         BAL   14,PUTNUM
         MVC   OUTBUF+20(9),=C'SQLSTATE '
         MVC   OUTBUF+29(5),SQLSTATE
         MVC   OUTBUF+36(9),=C'AFFECTED '
         L     2,SQLERRD3
         LA    3,OUTBUF+45
         BAL   14,PUTNUM3
         LA    2,OUTBUF
         BAL   14,PRINT
         L     2,ROWLEN
         LTR   2,2
         BZ    RUNDONE
         MVC   OUTBUF,BLANKS2
         L     7,ROWLEN
         CH    7,=H'120'
         BNH   ROWCPY
         LA    7,120
ROWCPY   BCTR  7,0
         EX    7,MVCROW
         LA    2,OUTBUF
         BAL   14,PRINT
RUNDONE  L     2,SQLCODE
         LTR   2,2
         BZ    RUNOK
         CH    2,=H'100'
         BE    RUNOK
         MVC   FINALRC,=F'8'
RUNOK    L     14,PRET
         BR    14
MVCROW   MVC   OUTBUF(1),ROWBUF
* PUTNUM: R2=value to OUTBUF+8, 10 chars signed
PUTNUM   LA    3,OUTBUF+8
PUTNUM3  ST    14,NRET
         MVI   0(3),C' '
         LTR   2,2
         BNM   PUTN1
         MVI   0(3),C'-'
         LCR   2,2
PUTN1    CVD   2,DBL
         UNPK  1(9,3),DBL+3(5)
         OI    9(3),X'F0'
         L     14,NRET
         BR    14
PRINT    ST    14,PRRET
         MVC   PRBUF,BLANKS2
         MVC   PRBUF+1(120),0(2)
         PUT   SYSPRINT,PRBUF
         L     14,PRRET
         BR    14
SAVE     DS    18F
PRET     DS    F
PRRET    DS    F
NRET     DS    F
FINALRC  DC    F'0'
DBL      DS    D
LOC      DC    CL48'ALCH'
FUNC     DC    F'0'
HANDLE   DC    F'0'
CARDPTR  DC    A(CARD)
SQLLENP  DC    A(SQLLEN)
SQLLEN   DC    F'0'
ROWLEN   DC    F'0'
SQLCA    DS    0F
SQLCAID  DS    CL8
SQLCABC  DS    F
SQLCODE  DS    F
SQLERRML DS    H
SQLERRM  DS    CL70
SQLERRP  DS    CL8
SQLERRD1 DS    F
SQLERRD2 DS    F
SQLERRD3 DS    F
SQLERRD4 DS    F
SQLERRD5 DS    F
SQLERRD6 DS    F
SQLWARN  DS    CL11
SQLSTATE DS    CL5
         DS    CL8
CARD     DS    CL80
OUTBUF   DS    CL121
PRBUF    DS    CL121
BLANKS2  DC    16CL16' '
ROWBUF   DS    CL256
MSGSTART DC    CL121' DSNTEP2 DB2 BATCH FOR MVS 3.8 VIA REXXSQL SQLITE'
MSGCONN  DC    CL121' DSN9022I CONNECT TO ALCH SUCCESSFUL'
MSGEND   DC    CL121' DSN9022I DB2CMD370 NORMAL COMPLETION'
MSGFAIL  DC    CL121' DSN9023I CONNECT FAILED'
SYSIN    DCB   DSORG=PS,MACRF=(GM),DDNAME=SYSIN,EODAD=EOF,             X
               RECFM=FB,LRECL=80,BLKSIZE=800
SYSPRINT DCB   DSORG=PS,MACRF=(PM),DDNAME=SYSPRINT,RECFM=FBA,          X
               LRECL=121,BLKSIZE=1210
         LTORG
         END   DB2CMD
