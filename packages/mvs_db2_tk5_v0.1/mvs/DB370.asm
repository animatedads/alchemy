DB370    TITLE 'DB2 FOR MVS 3.8 - SQL VIA NOSQLSERVER DB2 PERSONALITY'
***********************************************************************
* DB370 - the DB2 shape a latest MVS machine presents, for MVS 3.8. *
* MVS 3.8 never had DB2; this library does not manufacture one.     *
* Calls cross the Hercules X'75' transport (MASD75) on the          *
* mvs.alchemy/1 wire to the host DB2 gateway, and SQL executes in   *
* SQLite through Rexx/SQL (oorexx_rexxsql_backend_v0.1.1). Tables   *
* persist in a SQLite file across restarts and                      *
* are reachable from the other side (ooRexx), which is the point.   *
*                                                                     *
* Entries (standard OS linkage, R1 parameter list):                   *
*  DBCONN (LOC48,SQLCA)        CONNECT TO location                    *
*  DSNHLI (FUNC,SQLCA,SQL,SQLLEN,HANDLE,ROWBUF,ROWLEN)               *
*          FUNC 1=EXEC 2=PREPARE 3=OPEN 4=FETCH 5=CLOSE              *
*               6=COMMIT 7=ROLLBACK                                   *
*          PREPARE returns stmt HANDLE; OPEN/FETCH/CLOSE use it.     *
*          FETCH fills ROWBUF (EBCDIC, values separated by |,        *
*          NULL as ~) and ROWLEN; SQLCODE +100 when exhausted.       *
*          EXEC of SELECT fills ROWBUF with all rows separated       *
*          by ; (buffer limits apply; cursors are the real path).    *
*  DBDISC (SQLCA)              disconnect                             *
* SQLCA is the 136-byte DB2 layout: SQLCODE at +12, SQLERRM at       *
* +16 (len) +18 (70), SQLERRD(3)=affected at +104, SQLSTATE +131.   *
* SQL text is EBCDIC literals only (no host variables yet), max      *
* 1000 bytes. One connection per address space; state is static.     *
* Architecture: Tom Dyer. Code: Muse. MAS origin: ChatGPT.         *
***********************************************************************
DB370    CSECT
         USING DB370,15
         ENTRY DBCONN,DSNHLI,DBDISC
DBCONN   STM   14,12,12(13)
         LA    0,1
         BALR  12,0
         LA    12,38(,12)
         BR    12
DSNHLI   STM   14,12,12(13)
         LA    0,2
         BALR  12,0
         LA    12,22(,12)
         BR    12
DBDISC   STM   14,12,12(13)
         LA    0,3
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
* clear SQLCA (second parm for DBCONN/DSNHLI, first for DBDISC)
         L     2,FUNCID
         CH    2,=H'3'
         BE    CLR3
         L     3,4(,10)
         B     CLRCA
CLR3     L     3,0(,10)
CLRCA    ST    3,SQLCAP
         XC    0(136,3),0(3)
         MVC   0(8,3),=C'SQLCA   '
         MVC   8(4,3),=F'136'
         MVC   88(8,3),=C'DB370   '
         MVC   120(11,3),BLANKS
         L     2,FUNCID
         CH    2,=H'1'
         BE    DOCONN
         CH    2,=H'3'
         BE    DODISC
         B     DOHLI
*
DOCONN   TM    STATE,X'01'
         BNO   CONN1
         L     2,=F'-99999'
         BAL   14,SETCODE
         B     RETURN
CONN1    MVC   CBFUNC,=H'1'
         BAL   14,D75
         LTR   15,15
         BNZ   BROKEN
         MVC   CBFUNC,=H'2'
         BAL   14,D75
         LTR   15,15
         BNZ   BROKEN
         OI    STATE,X'01'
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
         L     2,=F'4368'
         BAL   14,FRAME0
         LA    3,TAGNAME
         LA    4,4
         L     5,0(,10)
         LA    6,48
         BAL   14,PUTCHAR
         BAL   14,SENDREQ
         LTR   15,15
         BNZ   BROKEN
         BAL   14,GETCA
         LA    3,TAGHAND
         LA    4,6
         BAL   14,FINDVAL
         LTR   15,15
         BNZ   RETURN
         MVC   CONNH,0(2)
         B     RETURN
*
DOHLI    L     2,0(,10)
         L     2,0(,2)
         ST    2,HLIFUNC
         CH    2,=H'1'
         BE    DOEXEC
         CH    2,=H'2'
         BE    DOPREP
         CH    2,=H'3'
         BE    DOOPEN
         CH    2,=H'4'
         BE    DOFETCH
         CH    2,=H'5'
         BE    DOCLOSE
         CH    2,=H'6'
         BE    DOCOMMIT
         CH    2,=H'7'
         BE    DOROLL
         L     2,=F'-104'
         BAL   14,SETCODE
         B     RETURN
DOEXEC   L     2,=F'4369'
         B     DOSQL
DOPREP   L     2,=F'4370'
DOSQL    BAL   14,FRAME0
         LA    5,CONNH
         BAL   14,PUTHAND
         BAL   14,PUTSQL
         BAL   14,SENDREQ
         LTR   15,15
         BNZ   BROKEN
         BAL   14,GETCA
         L     2,HLIFUNC
         CH    2,=H'2'
         BE    PREPH
         BAL   14,GETROW
         B     RETURN
PREPH    LA    3,TAGHAND
         LA    4,6
         BAL   14,FINDVAL
         LTR   15,15
         BNZ   RETURN
         L     3,16(,10)
         MVC   0(4,3),0(2)
         B     RETURN
DOOPEN   L     2,=F'4371'
         B     DOHAND
DOFETCH  L     2,=F'4372'
         B     DOHAND
DOCLOSE  L     2,=F'4373'
DOHAND   BAL   14,FRAME0
         L     5,16(,10)
         BAL   14,PUTHAND
         BAL   14,SENDREQ
         LTR   15,15
         BNZ   BROKEN
         BAL   14,GETCA
         L     2,HLIFUNC
         CH    2,=H'4'
         BNE   RETURN
         BAL   14,GETROW
         B     RETURN
DOCOMMIT L     2,=F'4374'
         B     DOCONNH
DOROLL   L     2,=F'4375'
DOCONNH  BAL   14,FRAME0
         LA    5,CONNH
         BAL   14,PUTHAND
         BAL   14,SENDREQ
         LTR   15,15
         BNZ   BROKEN
         BAL   14,GETCA
         B     RETURN
*
DODISC   L     2,=F'4376'
         BAL   14,FRAME0
         LA    5,CONNH
         BAL   14,PUTHAND
         BAL   14,SENDREQ
         BAL   14,GETCA
         L     2,=F'19'
         BAL   14,FRAME0
         BAL   14,SENDREQ
         MVC   CBFUNC,=H'5'
         BAL   14,D75
         NI    STATE,X'FE'
         B     RETURN
*
BROKEN   L     2,=F'-30081'
         BAL   14,SETCODE
         L     3,SQLCAP
         MVC   131(5,3),=C'08001'
RETURN   L     13,4(13)
         L     14,12(13)
         LM    0,12,20(13)
         SR    15,15
         BR    14
*
* SETCODE: R2=SQLCODE into SQLCA
SETCODE  L     3,SQLCAP
         ST    2,12(,3)
         BR    14
*
* PUTSQL: SQL text parm (8=addr 12=len addr) EBCDIC to ASCII bytes
PUTSQL   ST    14,GRET
         L     5,8(,10)
         L     5,0(,5)
         L     6,12(,10)
         L     6,0(,6)
         L     6,0(,6)
         CH    6,=H'1000'
         BNH   PUTSQ1
         LA    6,1000
PUTSQ1   ST    6,TMPVLEN
         LTR   6,6
         BZ    PUTSQ2
         LR    9,6
         BCTR  9,0
         LA    8,SQLBUF
         EX    9,MVCVAL
         LA    8,SQLBUF
         EX    9,TRNAME
PUTSQ2   LA    3,TAGSQL
         LA    4,3
         LA    5,SQLBUF
         L     6,TMPVLEN
         LA    7,1
         BAL   14,PUTVAL
         L     14,GRET
         BR    14
*
* GETCA: SQLCODE/SQLSTATE/MESSAGE/AFFECTED from response to SQLCA
GETCA    ST    14,GRET
         LA    3,TAGCODE
         LA    4,7
         BAL   14,FINDVAL
         LTR   15,15
         BNZ   GETCA9
         L     4,SQLCAP
         MVC   12(4,4),0(2)
         LA    3,TAGSTAT
         LA    4,8
         BAL   14,FINDVAL
         LTR   15,15
         BNZ   GETCA9
         LA    2,2(,2)
         L     4,SQLCAP
         MVC   131(5,4),BLANKS
         LA    7,5
         S     3,=F'2'
         CR    7,3
         BNH   GETCA1
         LR    7,3
GETCA1   LTR   7,7
         BZ    GETCA2
         BCTR  7,0
         LA    4,131(,4)
         EX    7,MVCDATA
         EX    7,TRQMNAME
GETCA2   LA    3,TAGMSG
         LA    4,7
         BAL   14,FINDVAL
         LTR   15,15
         BNZ   GETCA3
         LA    2,2(,2)
         S     3,=F'2'
         CH    3,=H'70'
         BNH   GETCA4
         LA    3,70
GETCA4   L     4,SQLCAP
         STH   3,16(,4)
         LTR   3,3
         BZ    GETCA3
         LR    7,3
         BCTR  7,0
         LA    4,18(,4)
         EX    7,MVCDATA
         EX    7,TRQMNAME
GETCA3   LA    3,TAGAFF
         LA    4,8
         BAL   14,FINDVAL
         LTR   15,15
         BNZ   GETCA9
         L     4,SQLCAP
         MVC   104(4,4),0(2)
GETCA9   L     14,GRET
         BR    14
MVCDATA  MVC   0(1,4),0(2)
*
* GETROW: ROWDATA to ROWBUF parm, ASCII to EBCDIC, separators
GETROW   ST    14,GRET
         L     4,20(,10)
         MVC   0(128,4),BLANK128
         L     4,24(,10)
         XC    0(4,4),0(4)
         LA    3,TAGROW
         LA    4,7
         BAL   14,FINDVAL
         LTR   15,15
         BNZ   GETRW9
         LR    7,3
         L     4,24(,10)
         ST    7,0(,4)
         LTR   7,7
         BZ    GETRW9
         BCTR  7,0
         L     4,20(,10)
         EX    7,MVCDATA
         EX    7,TRROW
GETRW9   L     14,GRET
         BR    14
TRROW    TR    0(1,4),A2ETAB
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
HLIFUNC  DS    F
SQLCAP   DS    F
CONNH    DC    F'0'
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
TAGSQL   DC    X'53514C'
TAGCODE  DC    X'53514C434F4445'
TAGSTAT  DC    X'53514C5354415445'
TAGMSG   DC    X'4D455353414745'
TAGAFF   DC    X'4146464543544544'
TAGROW   DC    X'524F5744415441'
BLANKS   DC    CL48' '
BLANK128 DC    128CL1' '
TMPVAL   DS    CL64
SQLBUF   DS    CL1000
* EBCDIC to ASCII: letters digits space and SQL punctuation
E2ATAB   DC    256X'20'
         ORG   E2ATAB+X'40'
         DC    X'20'
         ORG   E2ATAB+X'4B'
         DC    X'2E'
         ORG   E2ATAB+X'4C'
         DC    X'3C'
         ORG   E2ATAB+X'4D'
         DC    X'28'
         ORG   E2ATAB+X'4E'
         DC    X'2B'
         ORG   E2ATAB+X'50'
         DC    X'26'
         ORG   E2ATAB+X'5A'
         DC    X'21'
         ORG   E2ATAB+X'5B'
         DC    X'24'
         ORG   E2ATAB+X'5C'
         DC    X'2A'
         ORG   E2ATAB+X'5D'
         DC    X'29'
         ORG   E2ATAB+X'5E'
         DC    X'3B'
         ORG   E2ATAB+X'60'
         DC    X'2D'
         ORG   E2ATAB+X'61'
         DC    X'2F'
         ORG   E2ATAB+X'6B'
         DC    X'2C'
         ORG   E2ATAB+X'6C'
         DC    X'25'
         ORG   E2ATAB+X'6D'
         DC    X'5F'
         ORG   E2ATAB+X'6E'
         DC    X'3E'
         ORG   E2ATAB+X'6F'
         DC    X'3F'
         ORG   E2ATAB+X'79'
         DC    X'60'
         ORG   E2ATAB+X'7A'
         DC    X'3A'
         ORG   E2ATAB+X'7B'
         DC    X'23'
         ORG   E2ATAB+X'7C'
         DC    X'40'
         ORG   E2ATAB+X'7D'
         DC    X'27'
         ORG   E2ATAB+X'7E'
         DC    X'3D'
         ORG   E2ATAB+X'7F'
         DC    X'22'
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
         ORG   E2ATAB+256
* ASCII to EBCDIC, separators 1D to ; 1E to ~ 1F to |
A2ETAB   DC    256X'40'
         ORG   A2ETAB+X'1D'
         DC    X'5E'
         ORG   A2ETAB+X'1E'
         DC    X'A1'
         ORG   A2ETAB+X'1F'
         DC    X'6A'
         ORG   A2ETAB+X'20'
         DC    X'40'
         ORG   A2ETAB+X'21'
         DC    X'5A'
         ORG   A2ETAB+X'22'
         DC    X'7F'
         ORG   A2ETAB+X'23'
         DC    X'7B'
         ORG   A2ETAB+X'24'
         DC    X'5B'
         ORG   A2ETAB+X'25'
         DC    X'6C'
         ORG   A2ETAB+X'26'
         DC    X'50'
         ORG   A2ETAB+X'27'
         DC    X'7D'
         ORG   A2ETAB+X'28'
         DC    X'4D'
         ORG   A2ETAB+X'29'
         DC    X'5D'
         ORG   A2ETAB+X'2A'
         DC    X'5C'
         ORG   A2ETAB+X'2B'
         DC    X'4E'
         ORG   A2ETAB+X'2C'
         DC    X'6B'
         ORG   A2ETAB+X'2D'
         DC    X'60'
         ORG   A2ETAB+X'2E'
         DC    X'4B'
         ORG   A2ETAB+X'2F'
         DC    X'61'
         ORG   A2ETAB+X'30'
         DC    X'F0F1F2F3F4F5F6F7F8F9'
         ORG   A2ETAB+X'3A'
         DC    X'7A'
         ORG   A2ETAB+X'3B'
         DC    X'5E'
         ORG   A2ETAB+X'3C'
         DC    X'4C'
         ORG   A2ETAB+X'3D'
         DC    X'7E'
         ORG   A2ETAB+X'3E'
         DC    X'6E'
         ORG   A2ETAB+X'3F'
         DC    X'6F'
         ORG   A2ETAB+X'40'
         DC    X'7C'
         ORG   A2ETAB+X'41'
         DC    X'C1C2C3C4C5C6C7C8C9D1D2D3D4D5D6D7D8D9E2E3E4E5E6E7E8E9'
         ORG   A2ETAB+X'5F'
         DC    X'6D'
         ORG   A2ETAB+X'60'
         DC    X'79'
         ORG   A2ETAB+X'61'
         DC    X'8182838485868788899192939495969798A2A3A4A5A6A7A8A9'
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
