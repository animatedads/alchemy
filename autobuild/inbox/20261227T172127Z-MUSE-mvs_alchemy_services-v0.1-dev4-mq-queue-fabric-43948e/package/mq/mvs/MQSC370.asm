MQSC370  TITLE 'MQSC COMMANDS FOR MVS 3.8 - DEFINE DISPLAY DELETE'
***********************************************************************
* MQSC370 - MQSC-shaped administration, as a latest MVS machine     *
* would have it, in batch:                                            *
*   DEFINE QLOCAL(name) [MAXDEPTH(n)] [REPLACE]                      *
*   DISPLAY QUEUE(name)     DISPLAY QMGR                              *
*   DELETE QLOCAL(name)                                               *
*   START QMGR              STOP QMGR                                 *
* Anything else is refused by name. Commands on SYSIN, answers on    *
* SYSPRINT with CSQ-style messages. The queue manager is Queue       *
* Fabric on the host; nothing is manufactured here.                  *
* Architecture: Tom Dyer. Code: Muse.                                *
***********************************************************************
MQSC370  CSECT
         USING MQSC370,12,11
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
         CALL  MQCONN,(QMGR,HCONN,CC,RC)
         L     2,CC
         LTR   2,2
         BNZ   CONNFAIL
         LA    2,MSGCONN
         BAL   14,PRINT
READLP   GET   SYSIN,CARD
         MVC   OUTBUF,CARD
         LA    2,OUTBUF
         BAL   14,PRINT
         BAL   14,PARSE
         B     READLP
EOF      CALL  MQDISC,(HCONN,CC,RC)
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
* PARSE one card in CARD (80 EBCDIC, upper case expected)
PARSE    ST    14,PRET
         CLC   CARD(6),=C'DEFINE'
         BE    PDEFINE
         CLC   CARD(7),=C'DISPLAY'
         BE    PDISPLAY
         CLC   CARD(6),=C'DELETE'
         BE    PDELETE
         CLC   CARD(5),=C'START'
         BE    PSTART
         CLC   CARD(4),=C'STOP'
         BE    PSTOP
         LA    2,MSGREFUS
         BAL   14,PRINT
         LA    2,8
         ST    2,FINALRC
         L     14,PRET
         BR    14
PSTART   LA    2,MSGSTRTD
         BAL   14,PRINT
         L     14,PRET
         BR    14
PSTOP    LA    2,MSGSTOPD
         BAL   14,PRINT
         L     14,PRET
         BR    14
PDEFINE  BAL   14,GETNAME
         LTR   15,15
         BNZ   PNONAME
         BAL   14,GETMAXD
         MVC   FUNC,=F'1'
         CALL  MQCMD,(FUNC,QNAME,MAXD,DEPTH,CC,RC)
         BAL   14,REPORT
         L     14,PRET
         BR    14
PDELETE  BAL   14,GETNAME
         LTR   15,15
         BNZ   PNONAME
         MVC   FUNC,=F'2'
         CALL  MQCMD,(FUNC,QNAME,MAXD,DEPTH,CC,RC)
         BAL   14,REPORT
         L     14,PRET
         BR    14
PDISPLAY CLC   CARD+8(4),=C'QMGR'
         BE    PDSPQMGR
         BAL   14,GETNAME
         LTR   15,15
         BNZ   PNONAME
         MVC   FUNC,=F'3'
         CALL  MQCMD,(FUNC,QNAME,MAXD,DEPTH,CC,RC)
         L     2,CC
         LTR   2,2
         BNZ   REPORT2
         MVC   OUTBUF,MSGQUEUE
         MVC   OUTBUF+24(48),QNAME
         LA    2,OUTBUF
         BAL   14,PRINT
         MVC   OUTBUF,MSGDEPTH
         L     2,DEPTH
         BAL   14,NUMOUT
         LA    2,OUTBUF
         BAL   14,PRINT
         MVC   OUTBUF,MSGMAXD
         L     2,MAXD
         BAL   14,NUMOUT
         LA    2,OUTBUF
         BAL   14,PRINT
         L     14,PRET
         BR    14
PDSPQMGR MVC   FUNC,=F'4'
         CALL  MQCMD,(FUNC,QNAME,MAXD,DEPTH,CC,RC)
         L     2,CC
         LTR   2,2
         BNZ   REPORT2
         MVC   OUTBUF,MSGQMGR
         MVC   OUTBUF+24(48),QNAME
         LA    2,OUTBUF
         BAL   14,PRINT
         MVC   OUTBUF,MSGQS
         L     2,DEPTH
         BAL   14,NUMOUT
         LA    2,OUTBUF
         BAL   14,PRINT
         L     14,PRET
         BR    14
PNONAME  LA    2,MSGNONAM
         BAL   14,PRINT
         LA    2,8
         ST    2,FINALRC
         L     14,PRET
         BR    14
REPORT2  BAL   14,REPORT
         L     14,PRET
         BR    14
* REPORT CC/RC
REPORT   ST    14,RRET
         L     2,CC
         LTR   2,2
         BNZ   REPFAIL
         LA    2,MSGOK
         BAL   14,PRINT
         L     14,RRET
         BR    14
REPFAIL  MVC   OUTBUF,MSGRC
         L     2,RC
         BAL   14,NUMOUT
         LA    2,OUTBUF
         BAL   14,PRINT
         LA    2,8
         ST    2,FINALRC
         L     14,RRET
         BR    14
* GETNAME: name between first '(' and ')' into QNAME48. R15=0/8.
GETNAME  ST    14,GRET
         MVC   QNAME,BLANKS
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
         LA    7,QNAME
         LA    9,48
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
* GETMAXD: MAXDEPTH(n) if present else 0
GETMAXD  ST    14,GRET
         XC    MAXD,MAXD
         LA    8,CARD
         LA    9,72
GM1      CLC   0(8,8),=C'MAXDEPTH'
         BE    GM2
         LA    8,1(,8)
         BCT   9,GM1
         L     14,GRET
         BR    14
GM2      LA    8,9(,8)
         SR    2,2
GM3      SR    3,3
         IC    3,0(,8)
         CH    3,=H'240'
         BL    GM4
         CH    3,=H'249'
         BH    GM4
         S     3,=F'240'
         MH    2,=H'10'
         AR    2,3
         LA    8,1(,8)
         B     GM3
GM4      ST    2,MAXD
         L     14,GRET
         BR    14
* NUMOUT: R2=value, append decimal at OUTBUF+24
NUMOUT   ST    14,GRET
         CVD   2,DBL
         UNPK  NUMBUF(9),DBL+3(5)
         OI    NUMBUF+8,X'F0'
         MVC   OUTBUF+24(9),NUMBUF
         L     14,GRET
         BR    14
* PRINT: R2=80-byte line
PRINT    ST    14,PRRET
         MVC   PRBUF(80),0(2)
         PUT   SYSPRINT,PRBUF
         L     14,PRRET
         BR    14
*
SYSIN    DCB   DSORG=PS,MACRF=(GM),DDNAME=SYSIN,EODAD=EOF,             X
               RECFM=FB,LRECL=80,BLKSIZE=800
SYSPRINT DCB   DSORG=PS,MACRF=(PM),DDNAME=SYSPRINT,RECFM=FB,           X
               LRECL=80,BLKSIZE=800
SAVE     DS    18F
FINALRC  DC    F'0'
PRET     DS    F
RRET     DS    F
GRET     DS    F
PRRET    DS    F
QMGR     DC    CL48'ALCH'
QNAME    DC    CL48' '
BLANKS   DC    CL48' '
HCONN    DC    F'0'
CC       DC    F'0'
RC       DC    F'0'
FUNC     DC    F'0'
MAXD     DC    F'0'
DEPTH    DC    F'0'
DBL      DS    D
NUMBUF   DS    CL9
CARD     DS    CL80
OUTBUF   DS    CL80
PRBUF    DS    CL80
MSGSTART DC    CL80'CSQ9001I MQSC370 STARTING - QM ALCH VIA QF'
MSGCONN  DC    CL80'CSQ9002I MQCONN ALCH OK'
MSGEND   DC    CL80'CSQ9003I MQSC370 ENDED'
MSGFAIL  DC    CL80'CSQ9004E MQCONN FAILED'
MSGOK    DC    CL80'CSQ9005I COMMAND OK'
MSGRC    DC    CL80'CSQ9006E COMMAND FAILED REASON'
MSGREFUS DC   CL80'CSQ9007E COMMAND REFUSED BY NAME - NOT IN SUBSET'
MSGNONAM DC   CL80'CSQ9008E NO OBJECT NAME IN PARENTHESES'
MSGSTRTD DC  CL80'CSQ9009I QM ALCH IS RUNNING (HOST GATEWAY)'
MSGSTOPD DC  CL80'CSQ9010I STOP QMGR NOTED - GATEWAY STAYS UP'
MSGQUEUE DC    CL80'CSQ9011I QUEUE'
MSGDEPTH DC    CL80'CSQ9012I CURDEPTH'
MSGMAXD  DC    CL80'CSQ9013I MAXDEPTH'
MSGQMGR  DC    CL80'CSQ9014I QMNAME'
MSGQS DC   CL80'CSQ9015I QUEUES DEFINED'
         LTORG
         END
