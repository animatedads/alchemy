MQTEST   TITLE 'MQ370 TEST - MVS 3.8 GETS ITS QUEUE MANAGER'
MQTEST   CSECT
         STM   14,12,12(13)
         LR    12,15
         USING MQTEST,12
         ST    13,SAVE+4
         LA    2,SAVE
         ST    2,8(13)
         LR    13,2
* MQCONN first (MQCMD needs the connection transport up)
         CALL  MQCONN,(QMGR,HCONN,CC,RC)
         BAL   14,CHECK
         WTO   'MQTEST PASS MQCONN'
         CALL  MQCMD,(FDEFINE,QNAME,MAXD,DEPTH,CC,RC)
         BAL   14,CHECK
         WTO   'MQTEST PASS DEFINE QLOCAL'
         CALL  MQOPEN,(HCONN,QNAME,OPTS,HOBJ,CC,RC)
         BAL   14,CHECK
         WTO   'MQTEST PASS MQOPEN'
         CALL  MQPUT,(HOBJ,MSG,MSGLEN,CC,RC)
         BAL   14,CHECK
         WTO   'MQTEST PASS MQPUT'
         MVC   OPTS,=F'1'
         CALL  MQGET,(HOBJ,BUF,BUFLEN,DATALEN,WAIT,OPTS,CC,RC)
         BAL   14,CHECK
         CLC   BUF(18),MSG
         BNE   FAIL
         WTO   'MQTEST PASS MQGET BROWSE'
         XC    OPTS,OPTS
         CALL  MQGET,(HOBJ,BUF,BUFLEN,DATALEN,WAIT,OPTS,CC,RC)
         BAL   14,CHECK
         CLC   DATALEN,=F'18'
         BNE   FAIL
         CLC   BUF(18),MSG
         BNE   FAIL
         WTO   'MQTEST PASS MQGET'
         CALL  MQGET,(HOBJ,BUF,BUFLEN,DATALEN,WAIT,OPTS,CC,RC)
         CLC   RC,=F'2033'
         BNE   FAIL
         WTO   'MQTEST PASS MQGET EMPTY 2033'
         CALL  MQPUT,(HOBJ,MSG2,MSG2LEN,CC,RC)
         BAL   14,CHECK
         WTO   'MQTEST PASS MQPUT LEAVE ONE FOR OS400'
         CALL  MQCLOSE,(HCONN,HOBJ,CC,RC)
         BAL   14,CHECK
         CALL  MQDISC,(HCONN,CC,RC)
         BAL   14,CHECK
         WTO   'MQTEST ALL PASS'
         SR    15,15
         B     EXIT
FAIL     WTO   'MQTEST FAIL'
         LA    15,8
EXIT     ST    15,FINALRC
         L     15,FINALRC
         L     13,4(13)
         L     14,12(13)
         LM    0,12,20(13)
         BR    14
CHECK    L     2,CC
         LTR   2,2
         BNZ   FAIL
         BR    14
SAVE     DS    18F
FINALRC  DC    F'8'
QMGR     DC    CL48'ALCH'
QNAME    DC    CL48'SHOP.ORDERS'
HCONN    DC    F'0'
HOBJ     DC    F'0'
CC       DC    F'0'
RC       DC    F'0'
OPTS     DC    F'0'
WAIT     DC    F'0'
FDEFINE  DC    F'1'
MAXD     DC    F'100'
DEPTH    DC    F'0'
MSG      DC    C'HELLO FROM MVS 3.8'
MSGLEN   DC    F'18'
MSG2     DC    C'FOR THE OS400 SIDE'
MSG2LEN  DC    F'18'
BUF      DS    CL256
BUFLEN   DC    F'256'
DATALEN  DC    F'0'
         LTORG
         END
