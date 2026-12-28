CICS370  TITLE 'CICS FOR MVS 3.8 - EXEC CICS SHAPE, OFFWORLD'
***********************************************************************
* CICS370 - the EXEC CICS shape a latest MVS machine presents, for  *
* MVS 3.8. There is no CICS region manufactured in the guest: calls *
* cross the Hercules X'75' transport (MASD75, fixed version: retry  *
* reloads every X75 register) on the mvs.alchemy/1 wire to the host *
* CICS gateway, where files, queues, programs and maps live and are *
* reachable from the other side, which is the point.                *
*                                                                     *
* Generic entry (DFHEI1-style, standard OS linkage, R1 parm list):   *
*  DFHEI1 / CICEXEC (FUNC,NAME8,KEY,KEYLEN,DATA,DATALEN,RESP)       *
*   FUNC  fullword wire op 4608-4630 (1-23 also accepted, +4607)   *
*   NAME8 8-byte EBCDIC name, blank padded (file/queue/program/     *
*         transid/map/region, as the op requires; blanks if none)  *
*   KEY   key bytes as given (not translated), KEYLEN fullword:     *
*         in = key length (READNEXT: capacity), out = actual       *
*   DATA  record/commarea/map/queue data bytes as given; DATALEN    *
*         fullword: in = length (input ops) or capacity (output    *
*         ops), out = actual length returned                       *
*   RESP  fullword DFHRESP code: 0 NORMAL, 13 NOTFND, 14 DUPREC,   *
*         16 INVREQ, 17 IOERR, 20 ENDFILE, 22 LENGERR, 23 QZERO,   *
*         27 PGMIDERR, 28 TRANSIDERR, 36 MAPFAIL, 44 QIDERR.       *
*         Header status (+36) is RESP; header reason (+40) is kept *
*         for CICRESP2. Local RESP: 16 bad op / not connected /     *
*         already connected, 22 key>255 or data>1600 (text>256),    *
*         17 transport broken (RESP2 = MASD75 error).               *
*                                                                     *
* Convenience entries (same RESP convention, last parm):            *
*  CICCONN (REGION8,RESP)                 4608 CONNECT              *
*  CICSTART(TRANSID8,DATA,DATALEN,RESP)   4609 START                *
*  CICREAD (FILE8,KEY,KEYLEN,DATA,DATALEN,RESP) 4610 READ          *
*  CICWRITE(same) 4611 WRITE   CICREWR(same) 4612 REWRITE          *
*  CICDEL  (FILE8,KEY,KEYLEN,RESP)        4613 DELETE               *
*  CICSTBR (FILE8,KEY,KEYLEN,RESP)        4614 STARTBR              *
*  CICREADN(FILE8,KEY,KEYLEN,DATA,DATALEN,RESP) 4615 READNEXT       *
*  CICENDBR(FILE8,RESP)                   4616 ENDBR                *
*  CICWQTS (QUEUE8,DATA,DATALEN,RESP)     4617 WRITEQTS             *
*  CICRQTS (same) 4618 READQTS  CICDQTS(QUEUE8,RESP) 4619 DELETEQTS *
*  CICWQTD (QUEUE8,DATA,DATALEN,RESP)     4620 WRITEQTD             *
*  CICRQTD (same)                         4621 READQTD              *
*  CICLINK (PROG8,DATA,DATALEN,RESP)      4622 LINK (commarea i/o)  *
*  CICXCTL (same)                         4623 XCTL                 *
*  CICRETN (DATA,DATALEN,RESP)            4624 RETURN               *
*  CICSYNC (RESP) 4625 SYNCPOINT  CICROLL(RESP) 4626 ROLLBACK       *
*  CICSMAP (MAP8,DATA,DATALEN,RESP)       4627 SENDMAP              *
*  CICRMAP (same)                         4628 RECEIVEMAP           *
*  CICADMIN(DATA,DATALEN,RESP)            4629 ADMIN (text i/o)     *
*  CICDEFN (NAME8,DATA,DATALEN,RESP)      4630 DEFINE (text in)     *
*  CICDISC (RESP)  local: BYE frame + MASD75 close, no wire op      *
*  CICRESP2(RESP2) local: header reason from the last wire call     *
*                                                                     *
* Wire: 48-byte ALCH header as MQ370/DB370 (op halfword +32,        *
* status +36, reason +40, payload length +44), HELLO op 1 before    *
* CONNECT, BYE op 19 on CICDISC. Payload typed values, in order:    *
* HANDLE (type 6, 4 bytes, all ops after CONNECT; stored from the   *
* CONNECT reply if the host returns one, else 0), NAME (type 2     *
* char, ccsid 819 + ASCII, EBCDIC name translated, blanks trimmed), *
* KEY (type 1 bytes), KEYLEN (type 3 u32), LENGTH (type 3 u32,     *
* data length/capacity capped 1600), DATA (type 1 bytes; for       *
* ADMIN/DEFINE type 2 char text, EBCDIC<->ASCII in the guest).     *
* Absent parm = absent tag; host must tolerate that. Replies: DATA  *
* and KEY tags copied back for READ/READNEXT/READQTS/READQTD/LINK/  *
* RECEIVEMAP/ADMIN/DEFINE (KEY for READNEXT); a type 2 reply is     *
* translated ASCII->EBCDIC, type 1 copied raw. Truncation sets      *
* DATALEN/KEYLEN to actual and RESP 22 if it was 0. Pure output     *
* ops with no DATA tag set DATALEN 0. Reply payload cap 2000.       *
* One connection per address space; state is static, not reentrant. *
* CONNECT must be explicit; RETURN/XCTL end the task host-side but  *
* leave the transport up for the next START. Queue names are 8      *
* bytes here (real TSQ names are 16) - that is the NAME8 contract.  *
* Architecture: Tom Dyer. Code: Muse.                               *
***********************************************************************
CICS370  CSECT
* Stubs branch on R15 (entry address); R12 is not ours yet.
* Each stub is 16 bytes; LA displacement reaches COMMON.
         USING CICS370,15
         ENTRY DFHEI1,CICEXEC,CICCONN,CICSTART,CICREAD
         ENTRY CICWRITE,CICREWR,CICDEL,CICSTBR,CICREADN
         ENTRY CICENDBR,CICWQTS,CICRQTS,CICDQTS,CICWQTD
         ENTRY CICRQTD,CICLINK,CICXCTL,CICRETN,CICSYNC
         ENTRY CICROLL,CICSMAP,CICRMAP,CICADMIN,CICDEFN
         ENTRY CICDISC,CICRESP2
*
DFHEI1   STM   14,12,12(13)
         LA    0,1
         BALR  12,0
         LA    12,422(,12)
         BR    12
CICEXEC  STM   14,12,12(13)
         LA    0,2
         BALR  12,0
         LA    12,406(,12)
         BR    12
CICCONN  STM   14,12,12(13)
         LA    0,3
         BALR  12,0
         LA    12,390(,12)
         BR    12
CICSTART STM   14,12,12(13)
         LA    0,4
         BALR  12,0
         LA    12,374(,12)
         BR    12
CICREAD  STM   14,12,12(13)
         LA    0,5
         BALR  12,0
         LA    12,358(,12)
         BR    12
CICWRITE STM   14,12,12(13)
         LA    0,6
         BALR  12,0
         LA    12,342(,12)
         BR    12
CICREWR  STM   14,12,12(13)
         LA    0,7
         BALR  12,0
         LA    12,326(,12)
         BR    12
CICDEL   STM   14,12,12(13)
         LA    0,8
         BALR  12,0
         LA    12,310(,12)
         BR    12
CICSTBR  STM   14,12,12(13)
         LA    0,9
         BALR  12,0
         LA    12,294(,12)
         BR    12
CICREADN STM   14,12,12(13)
         LA    0,10
         BALR  12,0
         LA    12,278(,12)
         BR    12
CICENDBR STM   14,12,12(13)
         LA    0,11
         BALR  12,0
         LA    12,262(,12)
         BR    12
CICWQTS  STM   14,12,12(13)
         LA    0,12
         BALR  12,0
         LA    12,246(,12)
         BR    12
CICRQTS  STM   14,12,12(13)
         LA    0,13
         BALR  12,0
         LA    12,230(,12)
         BR    12
CICDQTS  STM   14,12,12(13)
         LA    0,14
         BALR  12,0
         LA    12,214(,12)
         BR    12
CICWQTD  STM   14,12,12(13)
         LA    0,15
         BALR  12,0
         LA    12,198(,12)
         BR    12
CICRQTD  STM   14,12,12(13)
         LA    0,16
         BALR  12,0
         LA    12,182(,12)
         BR    12
CICLINK  STM   14,12,12(13)
         LA    0,17
         BALR  12,0
         LA    12,166(,12)
         BR    12
CICXCTL  STM   14,12,12(13)
         LA    0,18
         BALR  12,0
         LA    12,150(,12)
         BR    12
CICRETN  STM   14,12,12(13)
         LA    0,19
         BALR  12,0
         LA    12,134(,12)
         BR    12
CICSYNC  STM   14,12,12(13)
         LA    0,20
         BALR  12,0
         LA    12,118(,12)
         BR    12
CICROLL  STM   14,12,12(13)
         LA    0,21
         BALR  12,0
         LA    12,102(,12)
         BR    12
CICSMAP  STM   14,12,12(13)
         LA    0,22
         BALR  12,0
         LA    12,86(,12)
         BR    12
CICRMAP  STM   14,12,12(13)
         LA    0,23
         BALR  12,0
         LA    12,70(,12)
         BR    12
CICADMIN STM   14,12,12(13)
         LA    0,24
         BALR  12,0
         LA    12,54(,12)
         BR    12
CICDEFN  STM   14,12,12(13)
         LA    0,25
         BALR  12,0
         LA    12,38(,12)
         BR    12
CICDISC  STM   14,12,12(13)
         LA    0,26
         BALR  12,0
         LA    12,22(,12)
         BR    12
CICRESP2 STM   14,12,12(13)
         LA    0,27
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
         XC    RESPVAL,RESPVAL
         XC    PNAME,PNAME
         XC    PKEY,PKEY
         XC    PKEYLEN,PKEYLEN
         XC    PDATA,PDATA
         XC    PDATALEN,PDATALEN
         XC    PRESP,PRESP
         L     2,FUNCID
         CH    2,=H'2'
         BH    CONVEN
* Generic DFHEI1/CICEXEC parm list
         L     2,0(,10)
         L     2,0(,2)
         ST    2,OPVAL
         MVC   PNAME,4(10)
         MVC   PKEY,8(10)
         MVC   PKEYLEN,12(10)
         MVC   PDATA,16(10)
         MVC   PDATALEN,20(10)
         MVC   PRESP,24(10)
         B     DOEXEC
* Convenience: op and parm shape from tables by FUNCID
CONVEN   L     2,FUNCID
         BCTR  2,0
         SLA   2,1
         LH    3,OPTAB(2)
         ST    3,OPVAL
         SRL   2,1
         SR    3,3
         IC    3,SHAPETAB(2)
         CH    3,=H'1'
         BE    SHAPEA
         CH    3,=H'2'
         BE    SHAPEB
         CH    3,=H'3'
         BE    SHAPEC
         CH    3,=H'4'
         BE    SHAPED
         CH    3,=H'5'
         BE    SHAPEE
* Shape F: (RESP)
         MVC   PRESP,0(10)
         B     DOEXEC
SHAPEA   MVC   PNAME,0(10)
         MVC   PDATA,4(10)
         MVC   PDATALEN,8(10)
         MVC   PRESP,12(10)
         B     DOEXEC
SHAPEB   MVC   PNAME,0(10)
         MVC   PKEY,4(10)
         MVC   PKEYLEN,8(10)
         MVC   PDATA,12(10)
         MVC   PDATALEN,16(10)
         MVC   PRESP,20(10)
         B     DOEXEC
SHAPEC   MVC   PNAME,0(10)
         MVC   PKEY,4(10)
         MVC   PKEYLEN,8(10)
         MVC   PRESP,12(10)
         B     DOEXEC
SHAPED   MVC   PNAME,0(10)
         MVC   PRESP,4(10)
         B     DOEXEC
SHAPEE   MVC   PDATA,0(10)
         MVC   PDATALEN,4(10)
         MVC   PRESP,8(10)
*
DOEXEC   L     2,FUNCID
         CH    2,=H'26'
         BE    DODISC
         CH    2,=H'27'
         BE    DORESP2
         XC    RESP2VAL,RESP2VAL
* Validate op: 1-23 short form, else 4608-4630
         L     2,OPVAL
         C     2,=F'1'
         BL    INVREQ
         C     2,=F'23'
         BH    OPCHKHI
         A     2,=F'4607'
         ST    2,OPVAL
         B     OPOK
OPCHKHI  C     2,=F'4608'
         BL    INVREQ
         C     2,=F'4630'
         BH    INVREQ
OPOK     L     2,OPVAL
         C     2,=F'4608'
         BE    DOCONN
         TM    STATE,X'01'
         BNO   INVREQ
* Input/output data classification by op
         L     2,OPVAL
         S     2,=F'4608'
         SR    3,3
         IC    3,INPTAB(2)
         ST    3,INPFLAG
         SR    3,3
         IC    3,OUTTAB(2)
         ST    3,OUTFLAG
* Length values (0 when parm absent)
         L     2,PKEYLEN
         LTR   2,2
         BZ    KLZERO
         L     3,0(,2)
         ST    3,KEYLVAL
         B     KLSET
KLZERO   XC    KEYLVAL,KEYLVAL
KLSET    L     2,PDATALEN
         LTR   2,2
         BZ    DLZERO
         L     3,0(,2)
         ST    3,DATALVAL
         B     DLSET
DLZERO   XC    DATALVAL,DATALVAL
DLSET    L     2,KEYLVAL
         LTR   2,2
         BM    LENGERR
         C     2,=F'255'
         BH    LENGERR
         L     2,DATALVAL
         LTR   2,2
         BM    LENGERR
         L     2,INPFLAG
         LTR   2,2
         BZ    LENOK
         L     2,DATALVAL
         C     2,=F'1600'
         BH    LENGERR
         L     2,OPVAL
         C     2,=F'4629'
         BL    LENOK
         L     2,DATALVAL
         C     2,=F'256'
         BH    LENGERR
LENOK    L     2,OPVAL
         BAL   14,FRAME0
         LA    5,CONNH
         BAL   14,PUTHAND
         L     2,PNAME
         LTR   2,2
         BZ    NONAME
         LA    3,TAGNAME
         LA    4,4
         L     5,PNAME
         LA    6,8
         BAL   14,PUTCHAR
NONAME   L     2,PKEY
         LTR   2,2
         BZ    NOKEY
         LA    3,TAGKEY
         LA    4,3
         L     5,PKEY
         L     6,KEYLVAL
         BAL   14,PUTBYTES
NOKEY    L     2,PKEYLEN
         LTR   2,2
         BZ    NOKEYLEN
         LA    3,TAGKLEN
         LA    4,6
         LA    5,KEYLVAL
         BAL   14,PUTU32
NOKEYLEN L     2,PDATALEN
         LTR   2,2
         BZ    NOLENGTH
         L     2,DATALVAL
         C     2,=F'1600'
         BNH   LENSET
         LA    2,1600
LENSET   ST    2,LENVAL
         LA    3,TAGLEN
         LA    4,6
         LA    5,LENVAL
         BAL   14,PUTU32
NOLENGTH L     2,INPFLAG
         LTR   2,2
         BZ    NODATAIN
         L     2,PDATA
         LTR   2,2
         BZ    NODATAIN
         LA    3,TAGDATA
         LA    4,4
         L     5,PDATA
         L     6,DATALVAL
         L     2,OPVAL
         C     2,=F'4629'
         BNL   TEXTIN
         BAL   14,PUTBYTES
         B     NODATAIN
TEXTIN   BAL   14,PUTCHAR
NODATAIN BAL   14,SENDREQ
         LTR   15,15
         BNZ   BROKEN
         BAL   14,GETSTAT
* READNEXT: key back first
         L     2,OPVAL
         C     2,=F'4615'
         BNE   DATBACK
         L     2,PKEY
         LTR   2,2
         BZ    DATBACK
         LA    3,TAGKEY
         LA    4,3
         BAL   14,FINDVAL
         BNZ   DATBACK
         ST    2,VALADDR
         ST    3,VALLEN
         BAL   14,ADJVAL
         L     2,KEYLVAL
         BAL   14,SETCOPY
         L     3,PKEYLEN
         L     4,VALLEN
         ST    4,0(,3)
         MVC   CPDEST,PKEY
         MVC   CPSRC,VALADDR
         BAL   14,RECCOPY
* Data back for output ops
DATBACK  L     2,OUTFLAG
         LTR   2,2
         BZ    FINISH
         L     2,PDATA
         LTR   2,2
         BZ    FINISH
         LA    3,TAGDATA
         LA    4,4
         BAL   14,FINDVAL
         BNZ   NODATOUT
         ST    2,VALADDR
         ST    3,VALLEN
         BAL   14,ADJVAL
         L     2,DATALVAL
         BAL   14,SETCOPY
         L     3,PDATALEN
         L     4,VALLEN
         ST    4,0(,3)
         MVC   CPDEST,PDATA
         MVC   CPSRC,VALADDR
         BAL   14,RECCOPY
         B     FINISH
NODATOUT DS   0H
* Pure output ops: no DATA tag means DATALEN 0. LINK/ADMIN/
* DEFINE keep the input length (commarea/text unchanged).
         L     2,OPVAL
         C     2,=F'4610'
         BE    ZEROOUT
         C     2,=F'4615'
         BE    ZEROOUT
         C     2,=F'4618'
         BE    ZEROOUT
         C     2,=F'4621'
         BE    ZEROOUT
         C     2,=F'4628'
         BNE   FINISH
ZEROOUT  L     3,PDATALEN
         XC    0(4,3),0(3)
         B     FINISH
*
* ---- CONNECT: transport up, HELLO, then op 4608 ----
DOCONN   TM    STATE,X'01'
         BO    INVREQ
         MVC   CBFUNC,=H'1'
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
         L     2,PNAME
         LTR   2,2
         BZ    HELLO1
         LA    3,TAGNAME
         LA    4,4
         L     5,PNAME
         LA    6,8
         BAL   14,PUTCHAR
HELLO1   BAL   14,SENDREQ
         LTR   15,15
         BNZ   BROKEN
         L     2,=F'4608'
         BAL   14,FRAME0
         L     2,PNAME
         LTR   2,2
         BZ    CONN1
         LA    3,TAGNAME
         LA    4,4
         L     5,PNAME
         LA    6,8
         BAL   14,PUTCHAR
CONN1    BAL   14,SENDREQ
         LTR   15,15
         BNZ   BROKEN
         BAL   14,GETSTAT
         LA    3,TAGHAND
         LA    4,6
         BAL   14,FINDVAL
         BNZ   FINISH
         MVC   CONNH,0(2)
         B     FINISH
*
* ---- CICDISC / CICRESP2 (local, no wire op) ----
DODISC   XC    RESP2VAL,RESP2VAL
         TM    STATE,X'01'
         BNO   INVREQ
         L     2,=F'19'
         BAL   14,FRAME0
         BAL   14,SENDREQ
         MVC   CBFUNC,=H'5'
         BAL   14,D75
         NI    STATE,X'FE'
         XC    CONNH,CONNH
         B     FINISH
DORESP2  L     3,PRESP
         MVC   0(4,3),RESP2VAL
         B     RETURN
*
INVREQ   LA    2,16
         ST    2,RESPVAL
         B     FINISH
LENGERR  LA    2,22
         ST    2,RESPVAL
         B     FINISH
BROKEN   LA    2,17
         ST    2,RESPVAL
         MVC   RESP2VAL,CBERR
         NI    STATE,X'FE'
FINISH   L     3,PRESP
         MVC   0(4,3),RESPVAL
RETURN   L     13,4(13)
         L     14,12(13)
         LM    0,12,20(13)
         SR    15,15
         BR    14
*
* ADJVAL: char value (type 2) skips ccsid, sets translate flag.
ADJVAL   XC    CPTRAN,CPTRAN
         L     2,FTYPE
         CH    2,=H'2'
         BNE   ADJDONE
         MVC   CPTRAN,=F'1'
         L     2,VALADDR
         LA    2,2(,2)
         ST    2,VALADDR
         L     3,VALLEN
         S     3,=F'2'
         BNL   ADJLEN
         SR    3,3
ADJLEN   ST    3,VALLEN
ADJDONE  BR    14
* SETCOPY: R2=capacity. CPLEN=min(VALLEN,cap); truncation
* raises RESP 22 if RESP was 0.
SETCOPY  L     3,VALLEN
         CR    3,2
         BNH   SCOPYOK
         ST    2,CPLEN
         L     3,RESPVAL
         LTR   3,3
         BNZ   SCOPYDN
         LA    3,22
         ST    3,RESPVAL
         B     SCOPYDN
SCOPYOK  MVC   CPLEN,VALLEN
SCOPYDN  BR    14
* RECCOPY: CPDEST/CPSRC/CPLEN, CPTRAN=1 translates ASCII->EBCDIC.
* Chunked at 256: EX MVC/TR length is one byte.
RECCOPY  ST    14,CRET
         L     5,CPDEST
         L     6,CPSRC
         L     7,CPLEN
CPYLOOP  LTR   7,7
         BZ    CPYDONE
         LR    9,7
         CH    9,=H'256'
         BNH   CPYCHUNK
         LA    9,256
CPYCHUNK ST    9,CPCHNK
         LR    8,9
         BCTR  8,0
         EX    8,MVCREC
         L     2,CPTRAN
         LTR   2,2
         BZ    CPYNEXT
         EX    8,TRREC
CPYNEXT  L     9,CPCHNK
         AR    5,9
         AR    6,9
         SR    7,9
         B     CPYLOOP
CPYDONE  L     14,CRET
         BR    14
MVCREC   MVC   0(1,5),0(6)
TRREC    TR    0(1,5),A2ETAB
*
* ---- frame building (mirrors MQ370) ----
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
* PUTVAL: R3=tag addr R4=tag len R5=value addr R6=value len
* R7=type. Appends typed value at PAYPTR, chunked at 256.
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
PUTVLOOP LTR   6,6
         BZ    PUTVDONE
         LR    9,6
         CH    9,=H'256'
         BNH   PUTVCHNK
         LA    9,256
PUTVCHNK ST    9,CPCHNK
         LR    7,9
         BCTR  7,0
         EX    7,MVCVAL
         L     9,CPCHNK
         AR    8,9
         AR    5,9
         SR    6,9
         B     PUTVLOOP
PUTVDONE ST    8,PAYPTR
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
* PUTCHAR: R3=tag R4=taglen R5=EBCDIC text R6=maxlen (<=256).
* Value is ccsid 819 + ASCII, trailing blanks trimmed.
PUTCHAR  ST    14,GRET
         ST    3,TMPTAG
         ST    4,TMPTAGL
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
*
* SENDREQ: fill lengths, send REQBUF, receive RESPBUF frame.
* R15=0 ok, 8 transport failure or reply payload over 2000.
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
         BM    SENDFAIL
         BZ    SENDOK
         C     3,=F'2000'
         BH    SENDFAIL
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
* GETSTAT: header status is RESP, header reason is RESP2
GETSTAT  MVC   RESPVAL,RESPBUF+36
         MVC   RESP2VAL,RESPBUF+40
         BR    14
* FINDVAL: R3=tag R4=taglen. Out R2=value addr R3=value len,
* FTYPE=value type, R15=0; or R15=8 not found.
FINDVAL  ST    14,SRET
         ST    3,TMPTAG
         ST    4,TMPTAGL
         LA    8,RESPBUF+48
         L     9,RESPBUF+44
         AR    9,8
FINDLOOP CR    8,9
         BNL   FINDNO
         SR    5,5
         IC    5,2(,8)
         L     6,4(,8)
         L     4,TMPTAGL
         CR    5,4
         BNE   FINDNEXT
         L     3,TMPTAG
         LA    7,8(,8)
         LR    5,4
         BCTR  5,0
         EX    5,CLCTAG
         BE    FOUNDF
FINDNEXT SR    5,5
         IC    5,2(,8)
         LA    8,8(,8)
         AR    8,5
         AR    8,6
         B     FINDLOOP
FOUNDF   SR    5,5
         IC    5,0(,8)
         ST    5,FTYPE
         LA    2,8(,8)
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
OPVAL    DS    F
RESPVAL  DS    F
RESP2VAL DS    F
PNAME    DS    F
PKEY     DS    F
PKEYLEN  DS    F
PDATA    DS    F
PDATALEN DS    F
PRESP    DS    F
KEYLVAL DS   F
DATALVAL DS  F
LENVAL   DS    F
INPFLAG  DS    F
OUTFLAG  DS    F
CONNH    DC    F'0'
STATE    DC    X'00'
         DS    0F
REQNO    DC    F'0'
PAYPTR   DS    F
TMPTAG   DS    F
TMPTAGL  DS    F
TMPVLEN  DS    F
VALADDR  DS    F
VALLEN   DS    F
FTYPE    DS    F
CPDEST   DS    F
CPSRC    DS    F
CPLEN    DS    F
CPTRAN   DS    F
CPCHNK   DS    F
FRET     DS    F
GRET     DS    F
SRET     DS    F
DRET     DS    F
CRET     DS    F
         DS    0F
* Op by FUNCID 1-27 (0 = generic or local)
OPTAB    DC    H'0,0,4608,4609,4610,4611,4612,4613,4614'
         DC    H'4615,4616,4617,4618,4619,4620,4621,4622'
         DC    H'4623,4624,4625,4626,4627,4628,4629,4630'
         DC    H'0,0'
* Parm shape by FUNCID: 0 generic 1 A 2 B 3 C 4 D 5 E 6 F
SHAPETAB DC    X'000004010202020303020401010401010101'
         DC    X'050606010105010606'
* DATA input / output flags by op 4608-4630
INPTAB   DC    X'000100010100000000010000010001010100'
         DC    X'0001000101'
OUTTAB   DC    X'000001000000000100000100000101000000'
         DC    X'0000010101'
         DS    0F
HEADTPL  DC    X'414C4348',X'0100',H'48',F'0',F'0',F'1',F'0',F'0',F'0'
         DC    H'0',H'0',F'0',F'0',F'0'
TAGNAME  DC    X'4E414D45'
TAGHAND  DC    X'48414E444C45'
TAGKEY   DC    X'4B4559'
TAGKLEN DC   X'4B45594C454E'
TAGLEN DC   X'4C454E475448'
TAGDATA  DC    X'44415441'
TMPVAL   DS    CL260
         DS    0F
* EBCDIC to ASCII: letters, digits, blank, name/text punctuation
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
         ORG   E2ATAB+X'6B'
         DC    X'2C'
         ORG   E2ATAB+X'4D'
         DC    X'28'
         ORG   E2ATAB+X'5D'
         DC    X'29'
         ORG   E2ATAB+X'7E'
         DC    X'3D'
         ORG   E2ATAB+X'7D'
         DC    X'27'
         ORG   E2ATAB+X'60'
         DC    X'2D'
         ORG   E2ATAB+X'61'
         DC    X'2F'
         ORG   E2ATAB+X'6D'
         DC    X'5F'
         ORG   E2ATAB+X'7A'
         DC    X'3A'
         ORG   E2ATAB+X'5E'
         DC    X'3B'
         ORG   E2ATAB+X'4E'
         DC    X'2B'
         ORG   E2ATAB+X'5C'
         DC    X'2A'
         ORG   E2ATAB+X'6C'
         DC    X'25'
         ORG   E2ATAB+X'50'
         DC    X'26'
         ORG   E2ATAB+X'5B'
         DC    X'24'
         ORG   E2ATAB+X'7B'
         DC    X'23'
         ORG   E2ATAB+X'7C'
         DC    X'40'
         ORG   E2ATAB+X'5A'
         DC    X'21'
         ORG   E2ATAB+X'6F'
         DC    X'3F'
         ORG   E2ATAB+X'4C'
         DC    X'3C'
         ORG   E2ATAB+X'6E'
         DC    X'3E'
         ORG   E2ATAB+X'7F'
         DC    X'22'
         ORG   E2ATAB+256
* ASCII to EBCDIC, same set; default blank
A2ETAB   DC    256X'40'
         ORG   A2ETAB+X'41'
         DC    X'C1C2C3C4C5C6C7C8C9D1D2D3D4D5D6D7D8D9'
         DC    X'E2E3E4E5E6E7E8E9'
         ORG   A2ETAB+X'61'
         DC    X'8182838485868788899192939495969798'
         DC    X'A2A3A4A5A6A7A8A9'
         ORG   A2ETAB+X'30'
         DC    X'F0F1F2F3F4F5F6F7F8F9'
         ORG   A2ETAB+X'2E'
         DC    X'4B'
         ORG   A2ETAB+X'2C'
         DC    X'6B'
         ORG   A2ETAB+X'28'
         DC    X'4D'
         ORG   A2ETAB+X'29'
         DC    X'5D'
         ORG   A2ETAB+X'3D'
         DC    X'7E'
         ORG   A2ETAB+X'27'
         DC    X'7D'
         ORG   A2ETAB+X'2D'
         DC    X'60'
         ORG   A2ETAB+X'2F'
         DC    X'61'
         ORG   A2ETAB+X'5F'
         DC    X'6D'
         ORG   A2ETAB+X'3A'
         DC    X'7A'
         ORG   A2ETAB+X'3B'
         DC    X'5E'
         ORG   A2ETAB+X'2B'
         DC    X'4E'
         ORG   A2ETAB+X'2A'
         DC    X'5C'
         ORG   A2ETAB+X'25'
         DC    X'6C'
         ORG   A2ETAB+X'26'
         DC    X'50'
         ORG   A2ETAB+X'24'
         DC    X'5B'
         ORG   A2ETAB+X'23'
         DC    X'7B'
         ORG   A2ETAB+X'40'
         DC    X'7C'
         ORG   A2ETAB+X'21'
         DC    X'5A'
         ORG   A2ETAB+X'3F'
         DC    X'6F'
         ORG   A2ETAB+X'3C'
         DC    X'4C'
         ORG   A2ETAB+X'3E'
         DC    X'6E'
         ORG   A2ETAB+X'22'
         DC    X'7F'
         ORG   A2ETAB+256
* MASD75 control block, 48 bytes, layout as fixed MASD75 DSECT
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
         LTORG
REQBUF   DS    CL2048
RESPBUF  DS    CL2048
         END
