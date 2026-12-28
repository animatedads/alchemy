CEMT370  TITLE 'CEMT FOR MVS 3.8 - ADMIN BATCH, OFFWORLD'
***********************************************************************
* CEMT370 - CEMT-shaped administration in batch: commands on SYSIN, *
* answers on SYSPRINT. The region is offworld (host CICS gateway   *
* via CICS370/MASD75); nothing is manufactured here.               *
*                                                                     *
* Cards start in column 1, upper case, one command per card:        *
*   CEMT INQUIRE FILE(CUSTFILE)                                     *
*   CEMT INQUIRE TRANSACTION(INQ1)                                  *
*   CEMT SET FILE(CUSTFILE) OPEN                                    *
*   DEFINE FILE(CUSTFILE) KEYLEN(4) REPLACE                         *
*   END            (or QUIT, or /*)                                 *
* DEFINE cards go as wire op 4630 with the parenthesised name;      *
* every other card goes as ADMIN op 4629 text and the host parses   *
* it - this program refuses nothing by name except a DEFINE with    *
* no name in parentheses. Reply text (up to 256 bytes) prints in    *
* 80-byte lines; a nonzero RESP prints DFH37006E RESP=nnn and sets  *
* RC 8, but later cards still run. Blank cards are skipped.         *
* Link with CICS370 and MASD75. DFH370xx numbers are this           *
* program's own, not IBM DFHAC messages.                            *
* Architecture: Tom Dyer. Code: Muse.                               *
***********************************************************************
CEMT370  CSECT
         STM   14,12,12(13)
         LR    12,15
         USING CEMT370,12,11
         LA    11,1(,12)
         LA    11,4095(,11)
         ST    13,SAVE+4
         LA    2,SAVE
         ST    2,8(13)
         LR    13,2
         OPEN  (SYSIN,(INPUT),SYSPRINT,(OUTPUT))
         LA    2,MSGSTART
         BAL   14,PRINT
         CALL  CICCONN,(REGION,RESP)
         L     2,RESP
         LTR   2,2
         BNZ   CONNFAIL
         LA    2,MSGCONN
         BAL   14,PRINT
READLOOP GET   SYSIN,CARD
         MVC   OUTBUF,CARD
         LA    2,OUTBUF
         BAL   14,PRINT
         BAL   14,PARSE
         B     READLOOP
EOF      CALL  CICDISC,(RESP)
         LA    2,MSGEND
         BAL   14,PRINT
         CLOSE (SYSIN,,SYSPRINT)
         L     15,FINALRC
         B     EXIT
CONNFAIL MVC   OUTBUF,MSGFAIL
         L     2,RESP
         BAL   14,NUMOUT
         LA    2,OUTBUF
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
* PARSE one card in CARD (80 EBCDIC, upper case expected)
PARSE    ST    14,PRET
         CLC   CARD(8),BLANKS8
         BE    PDONE
         CLC   CARD(3),=C'END'
         BE    EOF
         CLC   CARD(4),=C'QUIT'
         BE    EOF
         CLC   CARD(2),=C'/*'
         BE    EOF
         CLC   CARD(6),=C'DEFINE'
         BE    PDEFINE
* ADMIN: whole card as text, reply into same 256-byte buffer
         BAL   14,LOADCARD
         CALL  CICADMIN,(WORKBUF,DATALEN,RESP)
         BAL   14,REPORT
PDONE    L     14,PRET
         BR    14
PDEFINE  BAL   14,GETNAME
         LTR   15,15
         BNZ   PNONAME
         BAL   14,LOADCARD
         CALL  CICDEFN,(NAME8,WORKBUF,DATALEN,RESP)
         BAL   14,REPORT
         L     14,PRET
         BR    14
PNONAME  LA    2,MSGNONAM
         BAL   14,PRINT
         LA    2,8
         ST    2,FINALRC
         L     14,PRET
         BR    14
* LOADCARD: card into blank-padded WORKBUF, DATALEN=256 so the
* reply has room; CICS370 trims trailing blanks from the text.
LOADCARD MVC   WORKBUF,BLANK256
         MVC   WORKBUF(80),CARD
         MVC   DATALEN,=F'256'
         BR    14
* REPORT reply text in WORKBUF (DATALEN actual) and RESP
REPORT   ST    14,RRET
         L     2,DATALEN
         C     2,=F'256'
         BNH   REPSET
         LA    2,256
REPSET   ST    2,RPLYREM
         LA    2,WORKBUF
         ST    2,RPLYPTR
REPLINE  L     2,RPLYREM
         LTR   2,2
         BNP   REPRESP
         MVC   OUTBUF,BLANKS80
         L     3,RPLYREM
         CH    3,=H'80'
         BNH   REPCHUNK
         LA    3,80
REPCHUNK ST    3,RPLYCHNK
         LR    4,3
         BCTR  4,0
         L     5,RPLYPTR
         EX    4,MVCREPLY
         LA    2,OUTBUF
         BAL   14,PRINT
         L     2,RPLYPTR
         A     2,RPLYCHNK
         ST    2,RPLYPTR
         L     2,RPLYREM
         S     2,RPLYCHNK
         ST    2,RPLYREM
         B     REPLINE
REPRESP  L     2,RESP
         LTR   2,2
         BNZ   REPFAIL
         L     2,DATALEN
         LTR   2,2
         BP    REPDONE
         LA    2,MSGOK
         BAL   14,PRINT
REPDONE  L     14,RRET
         BR    14
REPFAIL  MVC   OUTBUF,MSGRESP
         L     2,RESP
         BAL   14,NUMOUT
         LA    2,OUTBUF
         BAL   14,PRINT
         LA    2,8
         ST    2,FINALRC
         L     14,RRET
         BR    14
MVCREPLY MVC   OUTBUF(1),0(5)
* GETNAME: name between first '(' and ')' into NAME8. R15=0/8.
GETNAME  ST    14,GRET
         MVC   NAME8,BLANKS8
         LA    8,CARD
         LA    9,80
GN1      CLI   0(8),X'4D'
         BE    GN2
         LA    8,1(,8)
         BCT   9,GN1
         LA    15,8
         L     14,GRET
         BR    14
GN2      LA    8,1(,8)
         LA    7,NAME8
         LA    9,8
GN3      CLI   0(8),X'5D'
         BE    GN4
         CLI   0(8),X'40'
         BE    GN4
         MVC   0(1,7),0(8)
         LA    8,1(,8)
         LA    7,1(,7)
         BCT   9,GN3
GN4      SR    15,15
         L     14,GRET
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
SYSIN DCB DSORG=PS,MACRF=(GM),DDNAME=SYSIN,EODAD=EOF,RECFM=FB,LRECL=80
SYSPRINT DCB DSORG=PS,MACRF=(PM),DDNAME=SYSPRINT,RECFM=FB,LRECL=80
SAVE     DS    18F
FINALRC  DC    F'0'
PRET     DS    F
RRET     DS    F
GRET     DS    F
NRET     DS    F
PRRET    DS    F
REGION   DC    CL8'CICS    '
NAME8    DC    CL8' '
BLANKS8  DC    CL8' '
RESP     DC    F'0'
DATALEN  DC    F'0'
RPLYPTR  DS    F
RPLYREM  DS    F
RPLYCHNK DS    F
DBL      DS    D
NUMBUF   DS    CL9
CARD     DS    CL80
OUTBUF   DS    CL80
PRBUF    DS    CL80
BLANKS80 DC    CL80' '
WORKBUF  DS    CL256
BLANK256 DC    CL256' '
MSGSTART DC    CL80'DFH37001I CEMT370 STARTING - OFFWORLD'
MSGCONN  DC    CL80'DFH37002I CONNECT CICS370 OK'
MSGEND   DC    CL80'DFH37003I CEMT370 ENDED'
MSGFAIL  DC    CL80'DFH37004E CONNECT FAILED RESP='
MSGOK    DC    CL80'DFH37005I COMMAND OK'
MSGRESP  DC    CL80'DFH37006E COMMAND FAILED RESP='
MSGNONAM DC    CL80'DFH37007E DEFINE NEEDS NAME IN PARENS'
         LTORG
         END
