MQ370    TITLE 'MQI FOR MVS 3.8 - QM VIA QUEUE FABRIC'
***********************************************************************
* MQ370 - the MQI shape a latest MVS machine presents, for MVS 3.8.  *
* MVS never had a queue manager; this library does not manufacture   *
* one. Calls cross the Hercules X'75' transport (MASD75) on the      *
* mvs.alchemy/1 wire to the host MQ gateway, and messages live in    *
* Alchemy Queue Fabric, durable. The same queues are reachable from  *
* the other side (AlchemyOS4, ooRexx), which is the point.           *
*                                                                     *
* Entries (standard OS linkage, R1 parameter list):                   *
*  MQCONN (QMGR48,HCONN,CC,RC)                                       *
*  MQOPEN (HCONN,QNAME48,OPTIONS,HOBJ,CC,RC)  name for MQOD subset  *
*  MQPUT  (HOBJ,BUFFER,LENGTH,CC,RC)                                 *
*  MQGET  (HOBJ,BUFFER,BUFLEN,DATALEN,WAITMS,OPTIONS,CC,RC)          *
*          OPTIONS bit0 (value 1) = browse                           *
*  MQCLOSE(HCONN,HOBJ,CC,RC)   MQDISC(HCONN,CC,RC)                   *
*  MQCMD  (FUNC,NAME48,MAXDEPTH,DEPTH,CC,RC)  admin for MQSC370:     *
*          FUNC 1=DEFINE 2=DELETE 3=DISPLAY 4=DISPLAY QMGR           *
* CC/RC are MQCC/MQRC: 2033 no message, 2058 qmgr name, 2085         *
* unknown object, 2018/2019 bad handle, 2002 already connected,      *
* 2009 connection broken (transport), 2010 data length error.        *
* One connection per address space; state is static. Message data    *
* is bytes as given (EBCDIC text stays EBCDIC on the queue).         *
* Names are 48-byte EBCDIC, blank padded, sent as ASCII.             *
* Architecture: Tom Dyer. Code: Muse.                                *
***********************************************************************
MQ370    CSECT
* Stubs branch on R15 (entry address); R12 is not ours yet.
         USING MQ370,15
         ENTRY MQCONN,MQOPEN,MQPUT,MQGET,MQCLOSE,MQDISC,MQCMD
*
* Common entry: R15 entry point id in R0 via BAL from each stub.
MQCONN   STM   14,12,12(13)
         LA    0,1
         BALR  12,0
         LA    12,102(,12)
         BR    12
MQOPEN   STM   14,12,12(13)
         LA    0,2
         BALR  12,0
         LA    12,86(,12)
         BR    12
MQPUT    STM   14,12,12(13)
         LA    0,3
         BALR  12,0
         LA    12,70(,12)
         BR    12
MQGET    STM   14,12,12(13)
         LA    0,4
         BALR  12,0
         LA    12,54(,12)
         BR    12
MQCLOSE  STM   14,12,12(13)
         LA    0,5
         BALR  12,0
         LA    12,38(,12)
         BR    12
MQDISC   STM   14,12,12(13)
         LA    0,6
         BALR  12,0
         LA    12,22(,12)
         BR    12
MQCMD    STM   14,12,12(13)
         LA    0,7
         BALR  12,0
         LA    12,6(,12)
         BR    12
COMMON   DS    0H
         DROP  15
         USING COMMON,12,11
         LA    11,1(,12)
         LA    11,4095(,11)
         ST    13,SAVE+4
         LA    2,SAVE
         ST    2,8(13)
         LR    13,2
         ST    0,FUNCID
         LR    10,1
         XC    CCVAL,CCVAL
         XC    RCVAL,RCVAL
         L     2,FUNCID
         CH    2,=H'1'
         BE    DOCONN
         CH    2,=H'2'
         BE    DOOPEN
         CH    2,=H'3'
         BE    DOPUT
         CH    2,=H'4'
         BE    DOGET
         CH    2,=H'5'
         BE    DOCLOSE
         CH    2,=H'6'
         BE    DODISC
         B     DOCMD
*
* ---- MQCONN ----
DOCONN   TM    STATE,X'01'
         BNO   CONN1
         LA    2,2
         ST    2,CCVAL
         L     2,=F'2002'
         ST    2,RCVAL
         B     FINISH
CONN1    MVC   CBFUNC,=H'1'
         BAL   14,D75
         LTR   15,15
         BNZ   BROKEN
         MVC   CBFUNC,=H'2'
         BAL   14,D75
         LTR   15,15
         BNZ   BROKEN
         OI    STATE,X'01'
* HELLO
         L     2,=F'1'
         BAL   14,FRAME0
         LA    3,TAGNAME
         LA    4,4
         L     5,0(,10)
         LA    6,48
         BAL   14,PUTCHAR
         BAL   14,SENDREQ
         LTR   15,15
         BNZ   BROKEN
* MQCONN frame with qmgr name
         L     2,=F'4112'
         BAL   14,FRAME0
         LA    3,TAGNAME
         LA    4,4
         L     5,0(,10)
         LA    6,48
         BAL   14,PUTCHAR
         BAL   14,SENDREQ
         LTR   15,15
         BNZ   BROKEN
         BAL   14,GETSTAT
         L     2,CCVAL
         LTR   2,2
         BNZ   FINISH
         LA    3,TAGHAND
         LA    4,6
         BAL   14,FINDVAL
         LTR   15,15
         BNZ   BROKEN
         L     3,4(,10)
         MVC   0(4,3),0(2)
         B     FINISH
*
* ---- MQOPEN ----
DOOPEN   L     2,=F'4113'
         BAL   14,FRAME0
         L     5,0(,10)
         BAL   14,PUTHAND
         LA    3,TAGNAME
         LA    4,4
         L     5,4(,10)
         LA    6,48
         BAL   14,PUTCHAR
         LA    3,TAGOPTS
         LA    4,7
         L     5,8(,10)
         BAL   14,PUTU32
         BAL   14,SENDREQ
         LTR   15,15
         BNZ   BROKEN
         BAL   14,GETSTAT
         L     2,CCVAL
         LTR   2,2
         BNZ   FINISH
         LA    3,TAGHAND
         LA    4,6
         BAL   14,FINDVAL
         LTR   15,15
         BNZ   BROKEN
         L     3,12(,10)
         MVC   0(4,3),0(2)
         B     FINISH
*
* ---- MQPUT ----
DOPUT    L     2,=F'4114'
         BAL   14,FRAME0
         L     5,0(,10)
         BAL   14,PUTHAND
         LA    3,TAGDATA
         LA    4,4
         L     5,4(,10)
         L     6,8(,10)
         L     6,0(,6)
         BAL   14,PUTBYTES
         BAL   14,SENDREQ
         LTR   15,15
         BNZ   BROKEN
         BAL   14,GETSTAT
         B     FINISH
*
* ---- MQGET ----
DOGET    L     2,=F'4115'
         BAL   14,FRAME0
         L     5,0(,10)
         BAL   14,PUTHAND
         LA    3,TAGWAIT
         LA    4,4
         L     5,16(,10)
         BAL   14,PUTU32
         LA    3,TAGOPTS
         LA    4,7
         L     5,20(,10)
         BAL   14,PUTU32
         BAL   14,SENDREQ
         LTR   15,15
         BNZ   BROKEN
         BAL   14,GETSTAT
         LA    3,TAGDATA
         LA    4,4
         BAL   14,FINDVAL
         LTR   15,15
         BNZ   GETNONE
* R2=value addr R3=value length; copy min(buflen,len), set datalen
         LR    7,3
         L     4,12(,10)
         ST    7,0(,4)
         L     4,8(,10)
         L     4,0(,4)
         CR    7,4
         BNH   GETCPY
         LR    7,4
         LA    4,1
         ST    4,CCVAL
         L     4,=F'2080'
         ST    4,RCVAL
GETCPY   L     4,4(,10)
         LTR   7,7
         BZ    FINISH
         BCTR  7,0
         EX    7,MVCDATA
         B     FINISH
GETNONE  L     4,12(,10)
         XC    0(4,4),0(4)
         B     FINISH
MVCDATA  MVC   0(1,4),0(2)
*
* ---- MQCLOSE / MQDISC ----
DOCLOSE  L     2,=F'4116'
         BAL   14,FRAME0
         L     5,4(,10)
         BAL   14,PUTHAND
         BAL   14,SENDREQ
         LTR   15,15
         BNZ   BROKEN
         BAL   14,GETSTAT
         B     FINISH
DODISC   L     2,=F'4117'
         BAL   14,FRAME0
         L     5,0(,10)
         BAL   14,PUTHAND
         BAL   14,SENDREQ
         BAL   14,GETSTAT
         L     2,=F'19'
         BAL   14,FRAME0
         BAL   14,SENDREQ
         MVC   CBFUNC,=H'5'
         BAL   14,D75
         NI    STATE,X'FE'
         B     FINISH
*
* ---- MQCMD (admin) ----
DOCMD    L     2,0(,10)
         L     2,0(,2)
         CH    2,=H'1'
         BE    CMDDEF
         CH    2,=H'2'
         BE    CMDDEL
         CH    2,=H'3'
         BE    CMDDSP
         L     2,=F'4121'
         BAL   14,FRAME0
         BAL   14,SENDREQ
         LTR   15,15
         BNZ   BROKEN
         BAL   14,GETSTAT
         LA    3,TAGNAME
         LA    4,4
         BAL   14,FINDVAL
         LTR   15,15
         BNZ   FINISH
* char value: skip ccsid, copy to name48 blank padded
         LA    2,2(,2)
         S     3,=F'2'
         L     4,4(,10)
         MVC   0(48,4),BLANKS
         BCTR  3,0
         EX    3,MVCDATA
         EX    3,TRQMNAME
         LA    3,TAGQUEUS
         LA    4,6
         BAL   14,FINDVAL
         LTR   15,15
         BNZ   FINISH
         L     4,12(,10)
         MVC   0(4,4),0(2)
         B     FINISH
CMDDEF   L     2,=F'4118'
         BAL   14,FRAME0
         LA    3,TAGNAME
         LA    4,4
         L     5,4(,10)
         LA    6,48
         BAL   14,PUTCHAR
         LA    3,TAGMAXD
         LA    4,8
         L     5,8(,10)
         BAL   14,PUTU32
         BAL   14,SENDREQ
         LTR   15,15
         BNZ   BROKEN
         BAL   14,GETSTAT
         B     FINISH
CMDDEL   L     2,=F'4119'
         BAL   14,FRAME0
         LA    3,TAGNAME
         LA    4,4
         L     5,4(,10)
         LA    6,48
         BAL   14,PUTCHAR
         BAL   14,SENDREQ
         LTR   15,15
         BNZ   BROKEN
         BAL   14,GETSTAT
         B     FINISH
CMDDSP   L     2,=F'4120'
         BAL   14,FRAME0
         LA    3,TAGNAME
         LA    4,4
         L     5,4(,10)
         LA    6,48
         BAL   14,PUTCHAR
         BAL   14,SENDREQ
         LTR   15,15
         BNZ   BROKEN
         BAL   14,GETSTAT
         LA    3,TAGDEPTH
         LA    4,5
         BAL   14,FINDVAL
         LTR   15,15
         BNZ   FINISH
         L     4,12(,10)
         MVC   0(4,4),0(2)
         LA    3,TAGMAXD
         LA    4,8
         BAL   14,FINDVAL
         LTR   15,15
         BNZ   FINISH
         L     4,8(,10)
         MVC   0(4,4),0(2)
         B     FINISH
*
BROKEN   LA    2,2
         ST    2,CCVAL
         L     2,=F'2009'
         ST    2,RCVAL
FINISH   L     2,FUNCID
         CH    2,=H'1'
         BE    FIN1
         CH    2,=H'2'
         BE    FIN2
         CH    2,=H'3'
         BE    FIN3
         CH    2,=H'4'
         BE    FIN4
         CH    2,=H'6'
         BE    FIN6
         CH    2,=H'7'
         BE    FIN7
* close/disc: cc at 8, rc at 12
         L     3,8(,10)
         MVC   0(4,3),CCVAL
         L     3,12(,10)
         MVC   0(4,3),RCVAL
         B     RETURN
FIN1     L     3,8(,10)
         MVC   0(4,3),CCVAL
         L     3,12(,10)
         MVC   0(4,3),RCVAL
         B     RETURN
FIN2     L     3,16(,10)
         MVC   0(4,3),CCVAL
         L     3,20(,10)
         MVC   0(4,3),RCVAL
         B     RETURN
FIN3     L     3,12(,10)
         MVC   0(4,3),CCVAL
         L     3,16(,10)
         MVC   0(4,3),RCVAL
         B     RETURN
FIN4     L     3,24(,10)
         MVC   0(4,3),CCVAL
         L     3,28(,10)
         MVC   0(4,3),RCVAL
         B     RETURN
FIN6     L     3,4(,10)
         MVC   0(4,3),CCVAL
         L     3,8(,10)
         MVC   0(4,3),RCVAL
         B     RETURN
FIN7     L     3,16(,10)
         MVC   0(4,3),CCVAL
         L     3,20(,10)
         MVC   0(4,3),RCVAL
RETURN   L     13,4(13)
         L     14,12(13)
         LM    0,12,20(13)
         SR    15,15
         BR    14
*
* ---- frame building ----
* FRAME0: R2=operation. Header template into REQBUF, payload empty.
FRAME0   ST    14,FRET
         MVC   REQBUF(48),HEADTPL
         STH   2,REQBUF+32
         L     3,REQNO
         LA    3,1(,3)
         ST    3,REQNO
         ST    3,REQBUF+24
         LA    3,REQBUF+48
         ST    3,PAYPTR
         L     14,FRET
         BR    14
* PUTVAL header: R3=tag addr R4=tag len R5=value addr R6=value len
* R7=type. Appends typed value at PAYPTR.
PUTVAL   ST    14,FRET
         L     8,PAYPTR
         STC   7,0(,8)
         XC    1(3,8),1(8)
         STC   4,2(,8)
         ST    6,4(,8)
         LA    8,8(,8)
         LR    9,4
         BCTR  9,0
         EX    9,MVCTAG
         AR    8,4
         LTR   6,6
         BZ    PUTV2
         LR    9,6
         BCTR  9,0
         EX    9,MVCVAL
         AR    8,6
PUTV2    ST    8,PAYPTR
         L     14,FRET
         BR    14
MVCTAG   MVC   0(1,8),0(3)
MVCVAL   MVC   0(1,8),0(5)
* PUTHAND: R5=addr of handle fullword
PUTHAND  ST    14,GRET
         LA    3,TAGHAND
         LA    4,6
         LA    6,4
         LA    7,6
         BAL   14,PUTVAL
         L     14,GRET
         BR    14
* PUTU32: R3=tag R4=taglen R5=addr of fullword
PUTU32   ST    14,GRET
         LA    6,4
         LA    7,3
         BAL   14,PUTVAL
         L     14,GRET
         BR    14
* PUTBYTES: R3=tag R4=taglen R5=data R6=len
PUTBYTES ST    14,GRET
         LA    7,1
         BAL   14,PUTVAL
         L     14,GRET
         BR    14
* PUTCHAR: R3=tag R4=taglen R5=EBCDIC name R6=maxlen. Value is
* ccsid 819 + ASCII, trailing blanks trimmed.
PUTCHAR  ST    14,GRET
         ST    3,TMPTAG
         ST    4,TMPTAGL
* trim trailing blanks (EBCDIC 40)
PUTCH1   LTR   6,6
         BZ    PUTCH2
         LR    8,5
         AR    8,6
         BCTR  8,0
         CLI   0(8),X'40'
         BNE   PUTCH2
         BCTR  6,0
         B     PUTCH1
PUTCH2   ST    6,TMPVLEN
* build value in TMPVAL: 03 33 (819) + translated name
         MVC   TMPVAL(2),=X'0333'
         LTR   6,6
         BZ    PUTCH3
         LR    9,6
         BCTR  9,0
         LA    8,TMPVAL+2
         EX    9,MVCVAL
         LA    8,TMPVAL+2
         EX    9,TRNAME
PUTCH3   L     3,TMPTAG
         L     4,TMPTAGL
         LA    5,TMPVAL
         L     6,TMPVLEN
         LA    6,2(,6)
         LA    7,2
         BAL   14,PUTVAL
         L     14,GRET
         BR    14
TRNAME   TR    0(1,8),E2ATAB
TRQMNAME TR    0(1,4),A2ETAB
*
* SENDREQ: fill lengths, send REQBUF, receive RESPBUF frame.
* R15=0 ok, 8 transport failure.
SENDREQ  ST    14,SRET
         L     3,PAYPTR
         LA    4,REQBUF
         SR    3,4
         ST    3,REQBUF+8
         S     3,=F'48'
         ST    3,REQBUF+44
         LA    3,REQBUF
         ST    3,CBBUFA
         L     3,REQBUF+8
         ST    3,CBBUFL
         MVC   CBFUNC,=H'3'
         BAL   14,D75
         LTR   15,15
         BNZ   SENDFAIL
         LA    3,RESPBUF
         ST    3,CBBUFA
         MVC   CBBUFL,=F'48'
         MVC   CBFUNC,=H'4'
         BAL   14,D75
         LTR   15,15
         BNZ   SENDFAIL
         L     3,RESPBUF+44
         LTR   3,3
         BZ    SENDOK
         LA    4,RESPBUF+48
         ST    4,CBBUFA
         ST    3,CBBUFL
         MVC   CBFUNC,=H'4'
         BAL   14,D75
         LTR   15,15
         BNZ   SENDFAIL
SENDOK   SR    15,15
         L     14,SRET
         BR    14
SENDFAIL LA    15,8
         L     14,SRET
         BR    14
* GETSTAT: status/reason from response header into CCVAL/RCVAL
GETSTAT  MVC   CCVAL,RESPBUF+36
         MVC   RCVAL,RESPBUF+40
         BR    14
* FINDVAL: R3=tag R4=taglen. Out R2=value addr R3=value len R15=0,
* or R15=8 not found.
FINDVAL  ST    14,SRET
         ST    3,TMPTAG
         ST    4,TMPTAGL
         LA    8,RESPBUF+48
         L     9,RESPBUF+44
         AR    9,8
FINDLP   CR    8,9
         BNL   FINDNO
         SR    5,5
         IC    5,2(,8)
         L     6,4(,8)
         L     4,TMPTAGL
         CR    5,4
         BNE   FINDNX
         L     3,TMPTAG
         LA    7,8(,8)
         LR    5,4
         BCTR  5,0
         EX    5,CLCTAG
         BE    FOUNDF
FINDNX   SR    5,5
         IC    5,2(,8)
         LA    8,8(,8)
         AR    8,5
         AR    8,6
         B     FINDLP
FOUNDF   LA    2,8(,8)
         SR    5,5
         IC    5,2(,8)
         AR    2,5
         LR    3,6
         SR    15,15
         L     14,SRET
         BR    14
FINDNO   LA    15,8
         L     14,SRET
         BR    14
CLCTAG   CLC   0(1,7),0(3)
* D75: call MASD75 with our control block
D75      ST    14,DRET
         LA    1,D75CB
         L     15,=V(MASD75)
         BALR  14,15
         L     14,DRET
         BR    14
*
SAVE     DS    18F
FUNCID   DS    F
CCVAL    DS    F
RCVAL    DS    F
STATE    DC    X'00'
         DS    0F
REQNO    DC    F'0'
PAYPTR   DS    F
TMPTAG   DS    F
TMPTAGL  DS    F
TMPVLEN  DS    F
FRET     DS    F
GRET     DS    F
SRET     DS    F
DRET     DS    F
         DS    0F
HEADTPL  DC    X'414C4348',X'0100',H'48',F'0',F'0',F'1',F'0',F'0',F'0'
         DC    H'0',H'0',F'0',F'0',F'0'
TAGNAME  DC    X'4E414D45'
TAGHAND  DC    X'48414E444C45'
TAGDATA  DC    X'44415441'
TAGWAIT  DC    X'57414954'
TAGOPTS  DC    X'4F5054494F4E53'
TAGDEPTH DC    X'4445505448'
TAGMAXD  DC    X'4D41584445505448'
TAGQUEUS DC    X'515545554553'
BLANKS   DC    CL48' '
TMPVAL   DS    CL64
* EBCDIC to ASCII for names: A-Z a-z 0-9 . _ - / and blank
E2ATAB   DC    256X'20'
         ORG   E2ATAB+X'81'
         DC    X'616263646566676869'
         ORG   E2ATAB+X'91'
         DC    X'6A6B6C6D6E6F707172'
         ORG   E2ATAB+X'A2'
         DC    X'737475767778797A'
         ORG   E2ATAB+X'C1'
         DC    X'414243444546474849'
         ORG   E2ATAB+X'D1'
         DC    X'4A4B4C4D4E4F505152'
         ORG   E2ATAB+X'E2'
         DC    X'535455565758595A'
         ORG   E2ATAB+X'F0'
         DC    X'30313233343536373839'
         ORG   E2ATAB+X'4B'
         DC    X'2E'
         ORG   E2ATAB+X'6D'
         DC    X'5F'
         ORG   E2ATAB+X'60'
         DC    X'2D'
         ORG   E2ATAB+X'61'
         DC    X'2F'
         ORG   E2ATAB+256
A2ETAB   DC    256X'40'
         ORG   A2ETAB+X'41'
         DC    X'C1C2C3C4C5C6C7C8C9D1D2D3D4D5D6D7D8D9E2E3E4E5E6E7E8E9'
         ORG   A2ETAB+X'61'
         DC    X'8182838485868788899192939495969798A2A3A4A5A6A7A8A9'
         ORG   A2ETAB+X'30'
         DC    X'F0F1F2F3F4F5F6F7F8F9'
         ORG   A2ETAB+256
D75CB    DS    0F
CBEYE    DC    CL4'MD75'
CBLEN    DC    H'48'
CBVER    DC    H'1'
CBFUNC   DC    H'0'
CBFLAG   DC    H'0'
CBSOCK   DC    F'-1'
CBERR    DC    F'0'
CBRET    DC    F'0'
CBACT    DC    F'0'
CBHOST   DC    X'7F000001'
CBPORT   DC    X'90D3'
CBRSV    DC    H'0'
CBBUFA   DC    A(0)
CBBUFL   DC    F'0'
CBMAX    DC    F'0'
REQBUF   DS    CL2048
RESPBUF  DS    CL2048
         LTORG
         END
