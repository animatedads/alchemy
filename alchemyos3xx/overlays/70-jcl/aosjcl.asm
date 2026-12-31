*  AOSJCL: the JCL of z/OS, made into JCL that MVS 3.8j takes. It is
*  a part of JES2 (HASJES20): the reader calls it for every card of
*  every reader, also the internal ones. A statement that needs no
*  change goes on as it came. A changed one comes as comment cards
*  (//* and the old text) and behind them the new statement.
*    SET name=value, and the symbols in what follows (&name, &name.)
*    &SYSUID (the USER of the JOB statement), &SYSNAME, &SYSCLONE
*    DD: RECFM LRECL BLKSIZE DSORG KEYLEN go into DCB=(..); DSNTYPE
*        and the classes of SMS are left out; a new data set with
*        RECFM and LRECL and no BLKSIZE (or 0) gets a block size
*    EXEC: PGM=ICEGENER IKJEFT1A IKJEFT1B are the programs of this
*        system; SORT ICEMAN DFSORT are AOSSORT, which knows the
*        statements of DFSORT; MEMLIMIT and others are left out
*    JOB: what MVS 3.8j does not know is left out
*    JCLLIB is left out; IEBCOPY gets SYSUT3 and SYSUT4
*    EXEC name, when name is in a library of JCLLIB: the member
*        comes in front as a procedure in the stream
*    INCLUDE MEMBER=name: its cards, from the libraries of JCLLIB
*        and then from the procedure libraries of JES2
*    IF (..) THEN / ELSE / ENDIF: a step AOSIFnnn (program AOSIF)
*        works the condition out, the steps get COND tests on it
*  Entry +0: is a card waiting  +4: here is a card  +8: the end.
*  R13 is the reader (its PCE); nothing here waits.
*  Architecture: Tom Dyer. Code: Claude (Fable 5.2).
HDR      DSECT                     one line for each reader
HPCE     DS    F
HRL1     DS    F
HRPI     DS    F
HBIG     DS    F
HBUSY    DS    X
         DS    XL3
HDRLEN   EQU   *-HDR
NHDR     EQU   128
NQ       EQU   64
NSLOT    EQU   6
SLOT     DSECT                     the room of a job that is being read
SOWNER   DS    F
SQH      DS    H
SQT      DS    H
SHN      DS    H
SSYMN    DS    H
SUSERL   DS    H
SEOF     DS    X
SDATA    DS    X
SCOPY    DS    X
         DS    X
SDLM     DS    CL2
SIFD     DS    H                   IF statements that are open
SIFN     DS    H                   and how many the job had
SIFH     DS    X                   an IF statement is being held
         DS    X
SIFL     DS    8XL4                each: number, 1 for ELSE, 1 ABEND
SLIBN    DS    H                   libraries of JCLLIB
SPROCN   DS    H                   procedures taken from them
SINJN    DS    H                   cards of an INCLUDE still to come
SINJP    DS    F                   where they are
SINJC    DS    F                   the next of them
SUSER    DS    CL8
SSYM     DS    24CL52
SLIBS    DS    4CL44
SPROCS   DS    8CL8
SHOLD    DS    30CL80
SQBUF    DS    (NQ)CL80
SLOTLEN  EQU   *-SLOT
AOSJCL   CSECT
         USING AOSJCL,R15
         B     ENTER0
         B     ENTER4
         B     ENTER8
REGS     DS    15F
ENTER0   STM   R14,R12,REGS
         LA    R9,0
         B     ENTER
ENTER4   STM   R14,R12,REGS
         LA    R9,4
         B     ENTER
ENTER8   STM   R14,R12,REGS
         LA    R9,8
ENTER    LR    R12,R15
         DROP  R15
         USING AOSJCL,R12,R11,R10
         LA    R11,4095(,R12)
         LA    R11,1(,R11)
         LA    R10,4095(,R11)
         LA    R10,1(,R10)
         BAL   R14,GETHDR
         USING HDR,R4
         USING SLOT,R8
         L     R1,REGS+12
         B     *+4(R9)
         B     NEXT
         B     FEED
         B     ENDIN
NEXT     MVC   HRL1,REGS+8         where the reader goes back to
         BAL   R14,MINE
         BE    NEXT1
         ST    R1,HRPI
NEXT1    LTR   R8,R8
         BZ    READON
         CLC   SQH,SQT
         BNE   POP
         CLC   SINJN,=H'0'
         BE    NEXT2
         L     R6,SINJC            a card of an INCLUDE: as if read
         LA    R1,80(,R6)
         ST    R1,SINJC
         LH    R1,SINJN
         BCTR  R1,0
         STH   R1,SINJN
         MVI   DIRECT,0
         BAL   R9,CARD
         L     R4,HDRP
         CLI   DIRECT,0
         BE    NEXT1A
         L     R1,SINJC            as it is
         SH    R1,=H'80'
         BAL   R14,ENQ
NEXT1A   CLC   SINJN,=H'0'
         BNE   NEXT1
         BAL   R9,INJFREE
         B     NEXT1
NEXT2    CLI   SEOF,0
         BNE   GIVEEND
READON   MVI   HBUSY,1             read one
         L     R1,HRPI
         LA    R15,0
         B     BACK
GIVEEND  BAL   R9,INJFREE
         XC    SOWNER,SOWNER       this job is read: the room is free
         XC    HBIG,HBIG
GIVEEND1 L     R1,HRPI
         L     R0,HRL1
         LA    R15,8
         B     BACK
POP      LH    R1,SQH
         LA    R2,1(,R1)
         STH   R2,SQH
         MH    R1,=H'80'
         A     R1,QBASE
         CLC   SQH,SQT
         BNE   POP1
         XC    SQH(4),SQH          empty: from the start again
POP1     L     R0,HRL1
         LA    R15,4
BACK     L     R14,REGS
         LM    R2,R12,REGS+16
         BR    R14
FEED     MVI   HBUSY,0
         LTR   R8,R8
         BNZ   FEED1
         BAL   R14,GETBIG          a room for this job
         LTR   R8,R8
         BZ    FEEDAS              none: the card goes on as it is
FEED1    BAL   R14,MINE
         BE    FEEDAS
         ST    R1,HRPI
         CLC   REGS+8(4),=F'80'
         BNE   FEEDAS
         LR    R6,R1               the card
         MVI   DIRECT,0
         BAL   R9,CARD
         L     R4,HDRP
         CLI   DIRECT,0
         BE    NEXT1
         L     R1,HRPI             nothing to change, nothing waits
FEEDAS   L     R0,HRL1
         LA    R15,4
         B     BACK
ENDIN    MVI   HBUSY,0
         LTR   R8,R8
         BZ    GIVEEND1
         BAL   R9,FLUSH
         BAL   R9,COPYDD
         L     R4,HDRP
         MVI   SEOF,1
         B     NEXT1
INJFREE  L     R1,SINJP            the cards of an INCLUDE are done
         LTR   R1,R1
         BZR   R9
         L     R0,=F'32000'
         FREEMAIN R,LV=(0),A=(1)
         XC    SINJP,SINJP
         XC    SINJN,SINJN
         BR    R9
*  is the card at R1 one of ours (equal: yes)
MINE     LTR   R8,R8
         BZ    MINENO
         C     R1,QBASE
         BL    MINENO
         L     R0,=A(NQ*80)
         A     R0,QBASE
         CR    R1,R0
         BNL   MINENO
         CR    R1,R1
         BR    R14
MINENO   LTR   R14,R14
         BR    R14
*  the line of this reader in the table, and its room if it has one
GETHDR   L     R4,=A(HDRS)
         LA    R0,NHDR
         SR    R2,R2               a free line
GH1      C     R13,HPCE-HDR(,R4)
         BE    GH4
         CLC   HPCE-HDR(4,R4),=F'0'
         BNE   GH2
         LTR   R2,R2
         BNZ   GH2
         LR    R2,R4
GH2      LA    R4,HDRLEN(,R4)
         BCT   R0,GH1
         LTR   R4,R2
         BNZ   GH3
         L     R4,=A(HDRS+HDRLEN*(NHDR-1))   full: the last is taken
GH3      XC    0(HDRLEN,R4),0(R4)
         ST    R13,HPCE-HDR(,R4)
GH4      ST    R4,HDRP
         L     R8,HBIG-HDR(,R4)
         LTR   R8,R8
         BZR   R14
GH5      L     R1,=A(SQBUF-SLOT)
         AR    R1,R8
         ST    R1,QBASE
         BR    R14
GETBIG   L     R8,=A(SLOTS)
         LA    R0,NSLOT
GB1      CLC   SOWNER-SLOT(4,R8),=F'0'
         BE    GB2
         A     R8,=A(SLOTLEN)
         BCT   R0,GB1
         SR    R8,R8
         BR    R14
GB2      XC    0(SSYM-SLOT,R8),0(R8)
         ST    R4,SOWNER-SLOT(,R8)
         ST    R8,HBIG-HDR(,R4)
         L     R1,=A(SQBUF-SLOT)
         AR    R1,R8
         ST    R1,QBASE
         L     R1,REGS+12
         BR    R14
*  a card to the cards that wait (R1)
ENQ      LH    R15,SQT
         N     R15,=X'0000FFFF'
         C     R15,=A(NQ)
         BNLR  R14
         LA    R0,1(,R15)
         STH   R0,SQT
         MH    R15,=H'80'
         A     R15,QBASE
         MVC   0(80,R15),0(R1)
         BR    R14
*  the held cards go on as they are
FLUSH    MVI   SIFH,0
         LH    R5,SHN
         LTR   R5,R5
         BZR   R9
         LA    R4,SHOLD
FLUSH1   LR    R1,R4
         BAL   R14,ENQ
         LA    R4,80(,R4)
         BCT   R5,FLUSH1
         XC    SHN,SHN
         BR    R9
*  one card (R6). DIRECT 1: give the reader's own card
CARD     ST    R9,CARDR
         CLI   SDATA,0
         BE    CARD2
         CLC   0(2,R6),SDLM        data in the stream
         BE    CARD1
         CLI   SDATA,C'*'
         BNE   CARDAS
         CLC   0(2,R6),=C'//'
         BNE   CARDAS
         MVI   SDATA,0
         B     CARD2
CARD1    MVI   SDATA,0
         B     CARDAS
CARD2    CLC   0(2,R6),=C'//'
         BNE   CARDNO
         CLC   0(3,R6),=C'//*'
         BNE   CARD3
         CLC   SHN,=H'0'           a comment
         BE    CARDAS
         B     CARDHOLD
CARD3    CLC   2(70,R6),BLANKS     the end of the job
         BNE   CARD4
         BAL   R9,FLUSH
         BAL   R9,COPYDD
         B     CARDQ
CARD4    CLC   SHN,=H'0'
         BE    CARD5
         CLI   2(R6),C' '          it must go on
         BE    CARD5
         BAL   R9,FLUSH
CARD5    CLI   SIFH,0
         BE    CARD5A
         CLC   SHN,=H'0'
         BNE   IFMORE              an IF statement goes on
         MVI   SIFH,0
CARD5A   BAL   R14,MORE            does the statement go on
         CH    R15,=H'8'
         BE    IFFAM               IF, ELSE, ENDIF
         LTR   R15,R15
         BNZ   CARDHOLD
         LH    R1,SHN              complete
         CH    R1,=H'30'
         BNL   CARDNO
         MH    R1,=H'80'
         LA    R1,SHOLD(R1)
         MVC   0(80,R1),0(R6)
         LH    R1,SHN
         LA    R1,1(,R1)
         STH   R1,SHN
         BAL   R9,CONVERT
         L     R9,CARDR
         BR    R9
CARDHOLD LH    R1,SHN
         CH    R1,=H'29'
         BNL   CARDNO
         LA    R2,1(,R1)
         STH   R2,SHN
         MH    R1,=H'80'
         LA    R1,SHOLD(R1)
         MVC   0(80,R1),0(R6)
         L     R9,CARDR
         BR    R9
*  IF (..) THEN, ELSE, ENDIF. R2: the word
IFFAM    CLC   0(3,R2),=C'IF '
         BNE   IFELSE
         BAL   R14,HOLDC
         BAL   R14,THEN
         LTR   R15,R15
         BNZ   IFDO
         MVI   SIFH,1
         B     CARDRET
IFMORE   BAL   R14,HOLDC
         BAL   R14,THEN
         LTR   R15,R15
         BZ    CARDRET
IFDO     MVI   SIFH,0
         BAL   R9,CONVIF
         B     CARDRET
IFELSE   LH    R1,SIFD
         LTR   R1,R1
         BZ    CARDNO              no IF is open: as it is
         SLL   R1,2
         LA    R1,SIFL-4(R1)       the innermost
         CLC   0(4,R2),=C'ELSE'
         BNE   IFEND
         MVI   2(R1),1
         B     IFCOMM
IFEND    LH    R1,SIFD
         BCTR  R1,0
         STH   R1,SIFD
IFCOMM   BAL   R9,FLUSH
         MVC   LINE,BLANKS
         MVC   LINE(3),=C'//*'
         MVC   LINE+3(68),2(R6)
         LA    R1,LINE
         BAL   R14,ENQ
CARDRET  L     R9,CARDR
         BR    R9
HOLDC    LH    R1,SHN              the card R6 is held
         CH    R1,=H'29'
         BNLR  R14
         LA    R15,1(,R1)
         STH   R15,SHN
         MH    R1,=H'80'
         LA    R1,SHOLD(R1)
         MVC   0(80,R1),0(R6)
         BR    R14
THEN     LA    R1,2(,R6)           is THEN on the card R6
         LA    R0,66
         SR    R15,R15
THEN1    CLC   0(4,R1),=C'THEN'
         BNE   THEN2
         CLI   4(R1),C' '
         BNE   THEN2
         LA    R15,1
         BR    R14
THEN2    LA    R1,1(,R1)
         BCT   R0,THEN1
         BR    R14
*  the IF statement in SHOLD becomes a step that works it out
CONVIF   ST    R9,CONVR
         LH    R1,SIFD
         CH    R1,=H'8'
         BNL   CONVIFNO
         L     R5,=A(OPS)          the condition in one piece
         LA    R4,SHOLD
         LH    R7,SHN
         SR    R0,R0               1: behind the word IF
         MVI   ABFLAG,0
CONVIF1  CLC   0(3,R4),=C'//*'
         BE    CONVIF7
         LA    R2,2(,R4)
         LA    R3,71(,R4)
         LTR   R0,R0
         BNZ   CONVIF3
CONVIF2  CLC   0(3,R2),=C'IF '
         BE    CONVIF2A
         LA    R2,1(,R2)
         CR    R2,R3
         BL    CONVIF2
         B     CONVIFNO
CONVIF2A CR    R2,R4
         BE    CONVIF2B
         LR    R1,R2
         BCTR  R1,0
         CLI   0(R1),C' '
         BE    CONVIF2B
         LA    R2,1(,R2)
         B     CONVIF2
CONVIF2B LA    R2,3(,R2)
         LA    R0,1
CONVIF3  CR    R2,R3
         BNL   CONVIF6
         CLC   0(4,R2),=C'THEN'
         BNE   CONVIF4
         CLI   4(R2),C' '
         BE    CONVIF8
CONVIF4  CLI   0(R2),C' '          one blank for many
         BNE   CONVIF5
         L     R1,=A(OPS)
         CR    R5,R1
         BE    CONVIF5A
         LR    R1,R5
         BCTR  R1,0
         CLI   0(R1),C' '
         BE    CONVIF5A
CONVIF5  MVC   0(1,R5),0(R2)
         LA    R5,1(,R5)
         CLI   0(R2),C'&&'         one & is two in a PARM
         BNE   CONVIF5B
         MVI   0(R5),C'&&'
         LA    R5,1(,R5)
CONVIF5B CLC   0(5,R2),=C'ABEND'
         BNE   CONVIF5A
         MVI   ABFLAG,1
CONVIF5A LA    R2,1(,R2)
         B     CONVIF3
CONVIF6  MVI   0(R5),C' '
         LA    R5,1(,R5)
CONVIF7  LA    R4,80(,R4)
         BCT   R7,CONVIF1
CONVIF8  L     R1,=A(OPS)          without blanks at the end
CONVIF8A CR    R5,R1
         BNH   CONVIFNO
         LR    R2,R5
         BCTR  R2,0
         CLI   0(R2),C' '
         BNE   CONVIF9
         LR    R5,R2
         B     CONVIF8A
CONVIF9  LR    R6,R5
         SR    R6,R1               its length
         CH    R6,=H'96'
         BH    CONVIFNO
         LH    R1,SIFN             the name of the step
         LA    R1,1(,R1)
         STH   R1,SIFN
         CVD   R1,DW
         OI    DW+7,X'0F'
         MVC   NAME,=CL8'AOSIF'
         UNPK  NAME+5(3),DW
         MVC   OPER,=CL8'EXEC'
         L     R5,=A(OPN)
         MVC   0(10,R5),=C'PGM=AOSIF,'
         LA    R5,10(,R5)
         MVI   HELPER,1
         XC    CONDL,CONDL
         BAL   R9,CONDBLD
         MVC   0(7,R5),=C',PARM='''
         LA    R5,7(,R5)
         L     R14,=A(OPS)
         LR    R15,R6
         LR    R0,R5
         LR    R1,R6
         AR    R5,R6
         MVCL  R0,R14
         MVI   0(R5),C''''
         LA    R5,1(,R5)
         ST    R5,OPNEND
         LH    R1,SIFD             the IF is open now
         LA    R2,1(,R1)
         STH   R2,SIFD
         SLL   R1,2
         LA    R1,SIFL(R1)
         MVC   0(2,R1),SIFN
         MVI   2(R1),0
         MVC   3(1,R1),ABFLAG
         MVI   CHANGED,1
         MVI   KIND,0
         B     OUTPUT1
CONVIFNO BAL   R9,FLUSH            not for us: as it came
         L     R9,CONVR
         BR    R9
*  COND=(..) at R5: what the job wrote and the tests of the open IFs
CONDBLD  LH    R2,SIFD
         MVI   CEVEN,0
         MVC   CKEY,BLANKS
         CLI   HELPER,0
         BE    CONDB0
         MVI   CEVEN,1
         LTR   R2,R2
         BNZ   CONDB0
         MVC   0(9,R5),=C'COND=EVEN'
         LA    R5,9(,R5)
         BR    R9
CONDB0   MVC   0(6,R5),=C'COND=('
         LA    R5,6(,R5)
         LH    R1,CONDL
         LTR   R1,R1
         BZ    CONDB4
         CH    R1,=H'4'
         BNE   CONDB1
         CLC   CONDV(4),=C'EVEN'
         BE    *+14
         CLC   CONDV(4),=C'ONLY'
         BNE   CONDB1
         MVC   CKEY,CONDV
         B     CONDB4
CONDB1   LA    R14,CONDV
         CLC   CONDV(2),=C'(('
         BNE   CONDB2
         LA    R14,1(,R14)         without the outer brackets
         SH    R1,=H'2'
CONDB2   LR    R15,R1
         BCTR  R15,0
         EX    R15,CONDM
         LA    R15,0(R1,R5)
CONDB3   CLC   0(4,R5),=C'EVEN'    it says so itself
         BE    *+14
         CLC   0(4,R5),=C'ONLY'
         BNE   *+8
         MVI   CEVEN,2
         LA    R5,1(,R5)
         CR    R5,R15
         BL    CONDB3
         MVI   0(R5),C','
         LA    R5,1(,R5)
CONDB4   LTR   R2,R2
         BZ    CONDB7
         LA    R3,SIFL
CONDB5   MVC   0(16,R5),=C'(0,NE,AOSIF000),'
         CLI   2(R3),0
         BE    *+8
         MVI   1(R5),C'1'
         LH    R1,0(,R3)
         CVD   R1,DW
         OI    DW+7,X'0F'
         UNPK  11(3,R5),DW
         CLI   3(R3),0
         BE    CONDB6
         CLI   CEVEN,0
         BNE   CONDB6
         MVI   CEVEN,1
CONDB6   LA    R5,16(,R5)
         LA    R3,4(,R3)
         BCT   R2,CONDB5
CONDB7   CLI   CKEY,C' '
         BE    CONDB8
         MVC   0(4,R5),CKEY
         B     CONDB9
CONDB8   CLI   CEVEN,1
         BNE   CONDB10
         MVC   0(4,R5),=C'EVEN'
CONDB9   MVI   4(R5),C','
         LA    R5,5(,R5)
CONDB10  BCTR  R5,0
         MVI   0(R5),C')'
         LA    R5,1(,R5)
         BR    R9
CONDM    MVC   0(0,R5),0(R14)
CARDNO   BAL   R9,FLUSH
CARDAS   CLC   SQH,SQT             as it is
         BNE   CARDQ
         CLC   SHN,=H'0'
         BNE   CARDQ
         MVI   DIRECT,1
         L     R9,CARDR
         BR    R9
CARDQ    LR    R1,R6
         BAL   R14,ENQ
         L     R9,CARDR
         BR    R9
*  does the statement on the card R6 go on (R15: 0 no, 4 yes,
*  -1 a statement we leave alone)
MORE     LA    R2,2(,R6)
         LA    R3,71(,R6)
         CLC   SHN,=H'0'
         BNE   MORE4               a card that goes on: operands
MORE1    CLI   0(R2),C' '          over the name
         BE    MORE2
         LA    R2,1(,R2)
         CR    R2,R3
         BL    MORE1
         B     MORENO
MORE2    CLI   0(R2),C' '
         BNE   MORE3
         LA    R2,1(,R2)
         CR    R2,R3
         BL    MORE2
         B     MORENO
MORE3    CLC   0(3,R2),=C'IF '     these have their own way
         BE    MOREOUT
         CLC   0(5,R2),=C'ELSE '
         BE    MOREOUT
         CLC   0(6,R2),=C'ENDIF '
         BE    MOREOUT
MORE3A   CLI   0(R2),C' '          over the operation
         BE    MORE4
         LA    R2,1(,R2)
         CR    R2,R3
         BL    MORE3A
         B     MORENO
MORE4    CLI   0(R2),C' '
         BNE   MORE5
         LA    R2,1(,R2)
         CR    R2,R3
         BL    MORE4
         B     MORENO
MORE5    SR    R1,R1               in quotes or not
MORE6    CR    R2,R3
         BNL   MORE8
         CLI   0(R2),C''''
         BNE   MORE7
         X     R1,=F'1'
         B     MORE7A
MORE7    LTR   R1,R1
         BNZ   MORE7A
         CLI   0(R2),C' '
         BE    MORE8
MORE7A   LA    R2,1(,R2)
         B     MORE6
MORE8    BCTR  R2,0
         CLI   0(R2),C','
         BNE   MORENO
         LA    R15,4
         BR    R14
MORENO   SR    R15,R15
         BR    R14
MOREOUT  LA    R15,8
         BR    R14
*  SYSUT3 and SYSUT4 for an IEBCOPY that has none
COPYDD   TM    SCOPY,1
         BZ    COPYDD9
         TM    SCOPY,2
         BO    COPYDD1
         LA    R1,UT3
         BAL   R14,ENQ
COPYDD1  TM    SCOPY,4
         BO    COPYDD9
         LA    R1,UT4
         BAL   R14,ENQ
COPYDD9  MVI   SCOPY,0
         BR    R9
*  a whole statement is in SHOLD: name, operation, operands
CONVERT  ST    R9,CONVR
         MVI   CHANGED,0
         MVC   NAME,BLANKS
         MVC   OPER,BLANKS
         L     R5,=A(OPS)          the operands in one piece
         LA    R4,SHOLD
         LH    R9,SHN
         SR    R0,R0               the first card
CONV1    CLC   0(3,R4),=C'//*'
         BE    CONV9
         LA    R2,2(,R4)
         LA    R3,71(,R4)
         LTR   R0,R0
         BNZ   CONV5
         LA    R0,1
         LA    R1,NAME
CONV2    CLI   0(R2),C' '
         BE    CONV3
         MVC   0(1,R1),0(R2)
         LA    R1,1(,R1)
         LA    R2,1(,R2)
         B     CONV2
CONV3    CLI   0(R2),C' '
         BNE   CONV3A
         LA    R2,1(,R2)
         CR    R2,R3
         BL    CONV3
         B     CONV9
CONV3A   LA    R1,OPER
CONV4    CLI   0(R2),C' '
         BE    CONV5
         MVC   0(1,R1),0(R2)
         LA    R1,1(,R1)
         LA    R2,1(,R2)
         CR    R2,R3
         BL    CONV4
         B     CONV9
CONV5    CLI   0(R2),C' '
         BNE   CONV6
         LA    R2,1(,R2)
         CR    R2,R3
         BL    CONV5
         B     CONV9
CONV6    SR    R1,R1
CONV7    CR    R2,R3
         BNL   CONV9
         CLI   0(R2),C''''
         BNE   CONV8
         X     R1,=F'1'
         B     CONV8A
CONV8    LTR   R1,R1
         BNZ   CONV8A
         CLI   0(R2),C' '
         BE    CONV9
CONV8A   MVC   0(1,R5),0(R2)
         LA    R5,1(,R5)
         LA    R2,1(,R2)
         B     CONV7
CONV9    LA    R4,80(,R4)
         BCT   R9,CONV1
         ST    R5,OPSEND
*  what kind of statement
         MVI   KIND,0
         CLC   OPER,=CL8'JOB'
         BNE   KIND1
         MVI   KIND,1
         BAL   R9,COPYDD
         XC    SSYMN,SSYMN         a new job: no symbols
         XC    SUSERL,SUSERL
         XC    SIFD(4),SIFD        and no IF is open
         XC    SLIBN(4),SLIBN      no JCLLIB, no procedure from it
         MVI   SIFH,0
         BAL   R9,USER
         B     KIND9
KIND1    CLC   OPER,=CL8'EXEC'
         BNE   KIND2
         MVI   KIND,2
         BAL   R9,COPYDD
         B     KIND9
KIND2    CLC   OPER,=CL8'DD'
         BNE   KIND3
         MVI   KIND,4
         CLC   NAME,=CL8'SYSUT3'
         BNE   *+8
         OI    SCOPY,2
         CLC   NAME,=CL8'SYSUT4'
         BNE   *+8
         OI    SCOPY,4
         B     KIND9
KIND3    CLC   OPER,=CL8'SET'
         BNE   KIND4
         BAL   R9,SUBST
         BAL   R9,SET
         MVI   CHANGED,2           comments only
         B     OUTPUT
KIND4    CLC   OPER,=CL8'JCLLIB'
         BNE   KIND5
         BAL   R9,SUBST
         BAL   R9,LIBS
         MVI   CHANGED,2
         B     OUTPUT
KIND5    CLC   OPER,=CL8'INCLUDE'
         BNE   KIND9
         BAL   R9,SUBST
         CLC   SINJN,=H'0'         not one inside another
         BNE   OUTPUT
         LA    R1,=C'MEMBER='
         LA    R0,7
         BAL   R14,FIND
         LTR   R2,R2
         BZ    OUTPUT
         MVC   MEMN,BLANKS
         LA    R1,MEMN
         LA    R0,8
KIND5A   CR    R2,R3
         BNL   KIND5B
         CLI   0(R2),C','
         BE    KIND5B
         MVC   0(1,R1),0(R2)
         LA    R1,1(,R1)
         LA    R2,1(,R2)
         BCT   R0,KIND5A
KIND5B   BAL   R9,FETCH
         LTR   R15,R15
         BNZ   OUTPUT              not found: as it came
         MVI   CHANGED,2
         B     OUTPUT
KIND9    BAL   R9,SUBST            the symbols
         CLI   KIND,2
         BNE   KIND9A
         BAL   R9,PROCIN           a procedure from a JCLLIB
         LTR   R15,R15
         BNZ   KIND9A
         L     R9,CONVR            it comes first, then this again
         BR    R9
KIND9A   DS    0H
         CLI   KIND,0
         BE    OUTPUT
         BAL   R9,PARMS            the operands, one by one
*  the cards go out
OUTPUT   CLI   CHANGED,0
         BNE   OUTPUT1
         LH    R1,SHN              as it came
         CH    R1,=H'1'
         BNE   OUTPUT0
         CLC   SQH,SQT
         BNE   OUTPUT0
         MVI   DIRECT,1
         XC    SHN,SHN
         B     OUTPUT9
OUTPUT0  BAL   R9,FLUSH
         B     OUTPUT9
OUTPUT1  LA    R4,SHOLD            the old cards as comments
         LH    R5,SHN
OUTPUT2  MVC   LINE,BLANKS
         MVC   LINE(3),=C'//*'
         MVC   LINE+3(68),2(R4)
         CLC   0(3,R4),=C'//*'
         BNE   *+10
         MVC   LINE(71),0(R4)
         LA    R1,LINE             a password is not shown
OUTPUT3  CLC   0(9,R1),=C'PASSWORD='
         BE    OUTPUT4
         LA    R1,1(,R1)
         LA    R0,LINE+62
         CR    R1,R0
         BL    OUTPUT3
         B     OUTPUT6
OUTPUT4  LA    R1,9(,R1)
OUTPUT5  CLI   0(R1),C','
         BE    OUTPUT6
         CLI   0(R1),C' '
         BE    OUTPUT6
         MVI   0(R1),C' '
         LA    R1,1(,R1)
         LA    R0,LINE+71
         CR    R1,R0
         BL    OUTPUT5
OUTPUT6  LA    R1,LINE
         BAL   R14,ENQ
         LA    R4,80(,R4)
         BCT   R5,OUTPUT2
         XC    SHN,SHN
         CLI   CHANGED,2
         BE    OUTPUT9
         BAL   R9,EMIT
OUTPUT9  CLI   KIND,4              does data follow
         BNE   OUTPUTX
         CLI   INDATA,0
         BE    OUTPUTX
         MVC   SDATA,INDATA
         MVC   SDLM,DLM
OUTPUTX  L     R9,CONVR
         BR    R9
*  where the word at R1 (length R0) ends in the operands: R2, or 0
FIND     L     R2,=A(OPS)
         L     R3,OPSEND
         LR    R15,R0
         BCTR  R15,0
FIND1    LA    R5,0(R15,R2)
         CR    R5,R3
         BNL   FIND2
         EX    R15,FINDC
         BE    FIND3
         LA    R2,1(,R2)
         B     FIND1
FIND2    SR    R2,R2
         BR    R14
FIND3    LA    R2,1(R15,R2)
         BR    R14
FINDC    CLC   0(0,R2),0(R1)
*  JCLLIB ORDER=(a,b): up to four libraries
LIBS     XC    SLIBN,SLIBN
         LA    R1,=C'ORDER='
         LA    R0,6
         BAL   R14,FIND
         LTR   R2,R2
         BZR   R9
         CLI   0(R2),C'('
         BNE   *+8
         LA    R2,1(,R2)
         LA    R4,SLIBS
LIBS1    CR    R2,R3
         BNLR  R9
         LH    R1,SLIBN
         CH    R1,=H'4'
         BNLR  R9
         MVC   0(44,R4),BLANKS
         LR    R1,R4
         LA    R0,44
LIBS2    CR    R2,R3
         BNL   LIBS3
         CLI   0(R2),C','
         BE    LIBS3
         CLI   0(R2),C')'
         BE    LIBS3
         MVC   0(1,R1),0(R2)
         LA    R1,1(,R1)
         LA    R2,1(,R2)
         BCT   R0,LIBS2
LIBS3    LH    R1,SLIBN
         LA    R1,1(,R1)
         STH   R1,SLIBN
         LA    R4,44(,R4)
         LA    R2,1(,R2)
         B     LIBS1
*  the member MEMN: from the libraries of JCLLIB, then from the
*  procedure libraries of JES2. Its cards (400 at most) are kept
*  for NEXT1. R15: 0 found. The reader waits while this reads.
FETCH    ST    R9,FETCHR
         ST    R13,PCESV           the access methods want a save area
         LA    R13,OSSAVE
         LH    R7,SLIBN
         LA    R6,SLIBS
FETCH1   LTR   R7,R7
         BZ    FETCH5
         LA    R1,43(,R6)          the length of the name
         LA    R0,44
FETCH2   CLI   0(R1),C' '
         BNE   FETCH3
         BCTR  R1,0
         BCT   R0,FETCH2
         B     FETCH4
FETCH3   STH   R0,TUDSN+4
         MVC   TUDSN+6(44),0(R6)
         MVI   RB+1,1              allocate
         MVC   RB+8(4),=A(TUALLOC)
         XC    RB+4(4),RB+4
         LA    R1,RBP
         SVC   99
         LTR   R15,R15
         BNZ   FETCH4
         MVC   IDCB+40(8),TUDDN+6
         BAL   R9,MEMREAD
         LR    R5,R15
         MVC   TUDDU+6(8),TUDDN+6
         MVI   RB+1,2              and free it again
         MVC   RB+8(4),=A(TUFREE)
         XC    RB+4(4),RB+4
         LA    R1,RBP
         SVC   99
         LTR   R15,R5
         BZ    FETCH9
FETCH4   LA    R6,44(,R6)
         BCTR  R7,0
         B     FETCH1
FETCH5   LA    R15,4
         CLI   FMODE,0
         BNE   FETCH9              a procedure: MVS finds the others
         MVC   IDCB+40(8),=CL8'PROC00'
         BAL   R9,MEMREAD
FETCH9   L     R13,PCESV
         L     R9,FETCHR
         BR    R9
MEMREAD  XC    IDCB+62(2),IDCB+62  what the last library was
         MVI   IDCB+36,0
         XC    IDCB+82(2),IDCB+82
         OPEN  (IDCB,INPUT)
         TM    IDCB+48,X'10'
         BZ    MEMNO
         CLC   IDCB+82(2),=H'80'   cards only
         BNE   MEMNOC
         FIND  IDCB,MEMN,D
         LTR   R15,R15
         BNZ   MEMNOC
         L     R0,=F'32000'
         GETMAIN R,LV=(0)
         ST    R1,SINJP
         ST    R1,SINJC
         SR    R0,R0
         IC    R0,FMODE            a procedure: the first card is ours
         STH   R0,SINJN
         LH    R0,IDCB+62
         GETMAIN R,LV=(0)
         ST    R1,BLKAD
MEMRD    L     R4,BLKAD
         READ  IDECB,SF,IDCB,(R4),'S'
         CHECK IDECB
         LH    R5,IDCB+62
         L     R1,IDECB+16
         SH    R5,14(,R1)          so many bytes came
MEMRD1   CH    R5,=H'80'
         BL    MEMRD
         LH    R1,SINJN
         CH    R1,=H'360'
         BNL   MEOD
         LA    R0,1(,R1)
         STH   R0,SINJN
         MH    R1,=H'80'
         A     R1,SINJP
         MVC   0(72,R1),0(R4)
         MVC   72(8,R1),BLANKS
         LA    R4,80(,R4)
         SH    R5,=H'80'
         B     MEMRD1
MEOD     LH    R0,IDCB+62
         L     R1,BLKAD
         FREEMAIN R,LV=(0),A=(1)
         CLOSE (IDCB)
         SR    R15,R15
         SR    R0,R0
         IC    R0,FMODE
         CH    R0,SINJN
         BNER  R9
         ST    R9,MEMR
         BAL   R9,INJFREE          an empty member
         L     R9,MEMR
         LA    R15,4
         BR    R9
MEMNOC   CLOSE (IDCB)
MEMNO    LA    R15,4
         BR    R9
*  EXEC name: is name a member of a library of JCLLIB? Then it is
*  put in front as a procedure in the stream: name PROC .. PEND,
*  and the EXEC statement comes again behind it. R15: 0 done.
PROCIN   ST    R9,PROCR
         LA    R15,4
         CLC   SLIBN,=H'0'
         BE    PROCX
         CLC   SINJN,=H'0'
         BNE   PROCX
         L     R2,=A(OPS)
         L     R3,OPSEND
         CLC   0(4,R2),=C'PGM='
         BE    PROCX
         CLC   0(5,R2),=C'PROC='
         BNE   *+8
         LA    R2,5(,R2)
         MVC   MEMN,BLANKS
         LA    R1,MEMN
         LA    R0,9
PROCIN1  CR    R2,R3
         BNL   PROCIN2
         CLI   0(R2),C','
         BE    PROCIN2
         CLI   0(R2),C'='
         BE    PROCX
         BCT   R0,*+8
         B     PROCX               more than eight
         MVC   0(1,R1),0(R2)
         LA    R1,1(,R1)
         LA    R2,1(,R2)
         B     PROCIN1
PROCIN2  CLI   MEMN,C' '
         BE    PROCX
         LA    R1,SPROCS           taken before in this job?
         LH    R0,SPROCN
         LTR   R0,R0
         BZ    PROCIN4
PROCIN3  CLC   0(8,R1),MEMN
         BE    PROCX
         LA    R1,8(,R1)
         BCT   R0,PROCIN3
PROCIN4  LH    R0,SPROCN
         CH    R0,=H'8'
         BNL   PROCX
         MVI   FMODE,1
         BAL   R9,FETCH
         MVI   FMODE,0
         LTR   R15,R15
         BNZ   PROCX
         LH    R1,SPROCN
         LA    R0,1(,R1)
         STH   R0,SPROCN
         SLL   R1,3
         LA    R1,SPROCS(R1)
         MVC   0(8,R1),MEMN
         L     R4,SINJP            the first statement of the member
         LH    R5,SINJN
         BCTR  R5,0
PROCIN5  LA    R4,80(,R4)
         CLC   0(3,R4),=C'//*'
         BNE   PROCIN6
         BCT   R5,PROCIN5
         B     PROCIN9
PROCIN6  LA    R2,2(,R4)
         LA    R3,66(,R4)
PROCIN6A CLI   0(R2),C' '          over its name
         BE    PROCIN6B
         LA    R2,1(,R2)
         CR    R2,R3
         BL    PROCIN6A
         B     PROCIN9
PROCIN6B CLI   0(R2),C' '
         BNE   PROCIN6C
         LA    R2,1(,R2)
         CR    R2,R3
         BL    PROCIN6B
         B     PROCIN9
PROCIN6C CLC   0(5,R2),=C'PROC '
         BNE   PROCIN9
         MVC   LINE,BLANKS         it is a PROC statement: our name
         MVC   LINE(2),=C'//'
         MVC   LINE+2(8),MEMN
         LA    R1,71(,R4)
         SR    R1,R2               what is behind, to column 71
         CH    R1,=H'60'
         BH    PROCINNO
         BCTR  R1,0
         EX    R1,PROCM
         MVC   0(80,R4),LINE
         L     R1,SINJP
         LA    R1,80(,R1)
         ST    R1,SINJC
         LH    R1,SINJN
         BCTR  R1,0
         STH   R1,SINJN
         B     PROCIN10
PROCM    MVC   LINE+11(0),0(R2)
PROCIN9  L     R1,SINJP            none: a PROC statement of ours
         MVC   0(80,R1),BLANKS
         MVC   0(2,R1),=C'//'
         MVC   2(8,R1),MEMN
         MVC   11(4,R1),=C'PROC'
PROCIN10 LH    R1,SINJN            behind it: PEND, and the EXEC again
         MH    R1,=H'80'
         A     R1,SINJC
         MVC   0(80,R1),BLANKS
         MVC   0(7,R1),=C'// PEND'
         LA    R1,80(,R1)
         LA    R4,SHOLD
         LH    R5,SHN
PROCIN11 MVC   0(80,R1),0(R4)
         LA    R1,80(,R1)
         LA    R4,80(,R4)
         BCT   R5,PROCIN11
         LH    R1,SINJN
         AH    R1,SHN
         LA    R1,1(,R1)
         STH   R1,SINJN
         XC    SHN,SHN
         SR    R15,R15
PROCX    L     R9,PROCR
         BR    R9
PROCINNO BAL   R9,INJFREE          it does not fit: MVS shall look
         LA    R15,4
         B     PROCX
MABEND   TM    3(R1),X'04'         an ABEND in OPEN: go on without
         BZR   R14
         MVI   3(R1),4
         BR    R14
*  USER= of the JOB statement is &SYSUID
USER     L     R2,=A(OPS)
         L     R3,OPSEND
USER1    LA    R1,5(,R2)
         CR    R1,R3
         BNLR  R9
         CLC   0(5,R2),=C'USER='
         BE    USER2
         LA    R2,1(,R2)
         B     USER1
USER2    LA    R2,5(,R2)
         LA    R1,SUSER
         SR    R0,R0
USER3    CR    R2,R3
         BNL   USER4
         CLI   0(R2),C','
         BE    USER4
         CH    R0,=H'8'
         BNL   USER4
         MVC   0(1,R1),0(R2)
         LA    R1,1(,R1)
         LA    R2,1(,R2)
         AH    R0,=H'1'
         B     USER3
USER4    STH   R0,SUSERL
         BR    R9
*  SET name=value,name='value'
SET      L     R2,=A(OPS)
         L     R3,OPSEND
SET1     CR    R2,R3
         BNLR  R9
         MVC   SYMN,BLANKS
         LA    R1,SYMN
SET2     CR    R2,R3
         BNLR  R9
         CLI   0(R2),C'='
         BE    SET3
         MVC   0(1,R1),0(R2)
         LA    R1,1(,R1)
         LA    R2,1(,R2)
         LA    R0,SYMN+8
         CR    R1,R0
         BL    SET2
         BR    R9
SET3     LA    R2,1(,R2)
         MVC   SYMV,BLANKS
         LA    R1,SYMV
         SR    R5,R5               its length
         CLI   0(R2),C''''
         BE    SET6
SET4     CR    R2,R3               to the comma
         BNL   SET8
         CLI   0(R2),C','
         BE    SET8
         BAL   R14,SETC
         B     SET4
SET6     LA    R2,1(,R2)           in quotes
SET7     CR    R2,R3
         BNL   SET8
         CLI   0(R2),C''''
         BNE   SET7A
         LA    R2,1(,R2)
         CR    R2,R3
         BNL   SET8
         CLI   0(R2),C''''         two are one
         BNE   SET8
SET7A    BAL   R14,SETC
         B     SET7
SETC     CH    R5,=H'43'
         BNL   SETC1
         MVC   0(1,R1),0(R2)
         LA    R1,1(,R1)
         LA    R5,1(,R5)
SETC1    LA    R2,1(,R2)
         BR    R14
SET8     BAL   R14,SYMPUT
         CR    R2,R3
         BNLR  R9
         LA    R2,1(,R2)           over the comma
         B     SET1
*  the symbol SYMN with the value SYMV (length R5) into the table
SYMPUT   LA    R4,SSYM
         LH    R0,SSYMN
         LTR   R0,R0
         BZ    SYMPUT2
SYMPUT1  CLC   0(8,R4),SYMN
         BE    SYMPUT3
         LA    R4,52(,R4)
         BCT   R0,SYMPUT1
SYMPUT2  LH    R0,SSYMN
         CH    R0,=H'24'
         BNLR  R14
         AH    R0,=H'1'
         STH   R0,SSYMN
SYMPUT3  MVC   0(8,R4),SYMN
         STC   R5,8(,R4)
         MVC   9(43,R4),SYMV
         BR    R14
*  the symbols in the operands: OPS becomes what it stands for
SUBST    L     R2,=A(OPS)
         L     R3,OPSEND
         L     R5,=A(OPN)
SUBST1   CR    R2,R3
         BNL   SUBST9
         CLI   0(R2),C'&&'
         BNE   SUBSTC
         CLI   1(R2),C'&&'         two: a temporary name
         BNE   SUBST2
         MVC   0(2,R5),0(R2)
         LA    R5,2(,R5)
         LA    R2,2(,R2)
         B     SUBST1
SUBST2   MVC   SYMN,BLANKS         the name behind it
         LA    R4,1(,R2)
         LA    R1,SYMN
         SR    R6,R6
SUBST3   CR    R4,R3
         BNL   SUBST4
         CLI   0(R4),C'A'
         BL    SUBST3A
SUBST3B  CH    R6,=H'8'
         BNL   SUBST4
         MVC   0(1,R1),0(R4)
         LA    R1,1(,R1)
         LA    R4,1(,R4)
         LA    R6,1(,R6)
         B     SUBST3
SUBST3A  CLI   0(R4),C'$'
         BE    SUBST3B
         CLI   0(R4),C'#'
         BE    SUBST3B
         CLI   0(R4),C'@'
         BE    SUBST3B
SUBST4   LTR   R6,R6
         BZ    SUBSTC
         BAL   R14,SYMGET          R1: value, R0: length, or R1 = 0
         LTR   R1,R1
         BZ    SUBSTC
         LTR   R0,R0
         BZ    SUBST5
         LR    R14,R0
         BCTR  R14,0
         EX    R14,SUBSTM
         AR    R5,R0
SUBST5   LR    R2,R4
         MVI   CHANGED,1
         CR    R2,R3
         BNL   SUBST9
         CLI   0(R2),C'.'          the period ends the name
         BNE   SUBST1
         LA    R2,1(,R2)
         B     SUBST1
SUBSTM   MVC   0(0,R5),0(R1)
SUBSTC   MVC   0(1,R5),0(R2)
         LA    R5,1(,R5)
         LA    R2,1(,R2)
         B     SUBST1
SUBST9   L     R14,=A(OPN)         and back into OPS
         LR    R15,R5
         SR    R15,R14
         L     R0,=A(OPS)
         LR    R1,R15
         LR    R2,R0
         AR    R2,R15
         ST    R2,OPSEND
         MVCL  R0,R14
         BR    R9
*  the value of the symbol SYMN
SYMGET   CLC   SYMN,=CL8'SYSUID'
         BNE   SYMGET1
         LA    R1,SUSER
         LH    R0,SUSERL
         LTR   R0,R0
         BNZR  R14
         SR    R1,R1
         BR    R14
SYMGET1  CLC   SYMN,=CL8'SYSNAME'
         BNE   SYMGET2
         L     R1,16
         L     R1,196(,R1)
         LA    R1,16(,R1)          the name SMF has for this system
         LA    R0,4
         BR    R14
SYMGET2  CLC   SYMN,=CL8'SYSCLONE'
         BNE   SYMGET3
         L     R1,16
         L     R1,196(,R1)
         LA    R1,18(,R1)
         LA    R0,2
         BR    R14
SYMGET3  LA    R1,SSYM
         LH    R0,SSYMN
         LTR   R0,R0
         BZ    SYMGET5
SYMGET4  CLC   0(8,R1),SYMN
         BE    SYMGET6
         LA    R1,52(,R1)
         BCT   R0,SYMGET4
SYMGET5  SR    R1,R1
         BR    R14
SYMGET6  SR    R0,R0
         IC    R0,8(,R1)
         LA    R1,9(,R1)
         BR    R14
*  the operands one by one, from OPS to OPN
PARMS    ST    R9,PARMR
         L     R2,=A(OPS)
         L     R3,OPSEND
         L     R5,=A(OPN)
         XC    DCBAT(8),DCBAT
         LA    R1,DCBX
         ST    R1,DCBXP
         MVI   INDATA,0
         MVC   DLM,=C'/*'
         MVI   SEEN,0
         MVC   LRECL,=F'0'
         MVI   RECFM,C' '
         MVI   RECFMB,0
         MVC   HALF,=F'9442'
         XC    CONDL,CONDL
PARM1    CR    R2,R3
         BNL   PARM90
         LR    R4,R2               one operand: R4 to R2
         SR    R6,R6               the length of its keyword
         SR    R0,R0               brackets
         SR    R1,R1               quotes
PARM2    CR    R2,R3
         BNL   PARM5
         CLI   0(R2),C''''
         BNE   PARM3
         X     R1,=F'1'
         B     PARM4
PARM3    LTR   R1,R1
         BNZ   PARM4
         CLI   0(R2),C'('
         BNE   *+8
         AH    R0,=H'1'
         CLI   0(R2),C')'
         BNE   *+6
         BCTR  R0,0
         LTR   R0,R0
         BNZ   PARM4
         CLI   0(R2),C','
         BE    PARM5
         CLI   0(R2),C'='
         BNE   PARM4
         LTR   R6,R6
         BNZ   PARM4
         LR    R6,R2
         SR    R6,R4
PARM4    LA    R2,1(,R2)
         B     PARM2
PARM5    LR    R7,R2
         SR    R7,R4               the length of the operand
         LTR   R6,R6
         BZ    PARMPOS
         LA    R1,KEYS
PARM6    CLI   0(R1),X'FF'
         BE    PARMKEEP
         SR    R14,R14
         IC    R14,8(,R1)
         CR    R14,R6
         BNE   PARM7
         IC    R14,9(,R1)
         EX    R14,PARMTM          for this kind of statement
         BZ    PARM7
         LR    R14,R6
         BCTR  R14,0
         EX    R14,PARMCLC
         BE    PARM8
PARM7    LA    R1,12(,R1)
         B     PARM6
PARMTM   TM    KIND,0
PARMCLC  CLC   0(0,R4),0(R1)
PARM8    SR    R14,R14
         IC    R14,10(,R1)
         LA    R15,1(R6,R4)        its value
         LR    R0,R7
         SR    R0,R6
         BCTR  R0,0                and the length of that
         B     *+4(R14)
         B     PARMDROP            0
         B     PARMMOVE            4
         B     PARMBLK             8
         B     PARMDCB             12
         B     PARMPGM             16
         B     PARMDLM             20
         B     PARMDISP            24
         B     PARMUNIT            28
         B     PARMSPC             32
         B     PARMNTFY            36
         B     PARMSYSO            40
         B     PARMCOND            44
         B     PARMREG             48
PARMPOS  CLI   KIND,4              * or DATA
         BNE   PARMKEEP
         CH    R7,=H'1'
         BNE   PARMPOS1
         CLI   0(R4),C'*'
         BNE   PARMKEEP
         MVI   INDATA,C'*'
         B     PARMKEEP
PARMPOS1 CH    R7,=H'4'
         BNE   PARMKEEP
         CLC   0(4,R4),=C'DATA'
         BNE   PARMKEEP
         MVI   INDATA,C'D'
         B     PARMKEEP
PARMDLM  CH    R0,=H'2'
         BNE   PARMKEEP
         MVC   DLM,0(R15)
         B     PARMKEEP
PARMDISP CLC   0(4,R15),=C'(NEW'
         BE    *+14
         CLC   0(3,R15),=C'NEW'
         BNE   *+8
         OI    SEEN,SNEW
         OI    SEEN,SDISP
         B     PARMKEEP
PARMUNIT CLC   0(4,R15),=C'3390'
         BNE   *+10
         MVC   HALF,=F'27998'
         CLC   0(4,R15),=C'3380'
         BNE   *+10
         MVC   HALF,=F'23476'
         B     PARMKEEP
PARMCOND CLC   SIFD,=H'0'          inside an IF: it is written again
         BE    PARMKEEP
         CH    R0,=H'80'
         BH    PARMKEEP
         STH   R0,CONDL
         LR    R14,R0
         BCTR  R14,0
         EX    R14,CONDSAVE
         B     PARMDROP
CONDSAVE MVC   CONDV(0),0(R15)
PARMSYSO OI    SEEN,SNEW           output: it needs a block size too
         B     PARMKEEP
PARMSPC  OI    SEEN,SSPACE
         B     PARMKEEP
PARMNTFY CLI   0(R15),C'&&'        nobody to tell
         BE    PARMDROP
         B     PARMKEEP
PARMREG  OI    SEEN,SREG           the step says how much storage
         B     PARMKEEP
PARMPGM  CH    R0,=H'6'            REXX in batch: see PARM95A
         BNE   PARMPGMT
         CLC   0(6,R15),=C'IRXJCL'
         BNE   PARMPGM0
         OI    SEEN,SIRX
         B     PARMPGM0
PARMPGMT CH    R0,=H'8'            TSO in batch runs execs too
         BNE   PARMPGM0
         CLC   0(6,R15),=C'IKJEFT'
         BNE   PARMPGM0
         OI    SEEN,SIRX
PARMPGM0 LA    R1,PGMS
PARMPGM1 CLI   0(R1),X'FF'
         BE    PARMKEEP
         CH    R0,=H'8'
         BH    PARMKEEP
         MVC   SYMN,BLANKS
         LR    R14,R0
         BCTR  R14,0
         EX    R14,PGMM
         CLC   SYMN,0(R1)
         BE    PARMPGM2
         LA    R1,16(,R1)
         B     PARMPGM1
PGMM     MVC   SYMN(0),0(R15)
PARMPGM2 MVC   0(4,R5),=C'PGM='
         MVC   4(8,R5),8(R1)
         MVI   12(R5),C' '
         LA    R5,4(,R5)
PARMPGM3 CLI   0(R5),C' '
         BE    PARMPGM4
         LA    R5,1(,R5)
         B     PARMPGM3
PARMPGM4 MVI   0(R5),C','
         LA    R5,1(,R5)
         MVI   CHANGED,1
         B     PARMNEXT
PARMBLK  DS    0H                  into DCB=(..)
PARMMOVE BAL   R9,DCBPIECE
         MVI   CHANGED,1
         B     PARMNEXT
*  DCB=(..): its pieces are kept apart and written again at the end
PARMDCB  LR    R4,R15
         LR    R6,R2
         CLI   0(R4),C'('
         BNE   PARMDCB1
         LA    R4,1(,R4)
         BCTR  R6,0
PARMDCB1 ST    R6,DCBE
PARMDCB2 C     R4,DCBE
         BNL   PARMNEXT
         LR    R7,R4               one piece
         SR    R0,R0
PARMDCB3 C     R7,DCBE
         BNL   PARMDCB5
         CLI   0(R7),C'('
         BNE   *+8
         AH    R0,=H'1'
         CLI   0(R7),C')'
         BNE   *+6
         BCTR  R0,0
         LTR   R0,R0
         BNZ   PARMDCB4
         CLI   0(R7),C','
         BE    PARMDCB5
PARMDCB4 LA    R7,1(,R7)
         B     PARMDCB3
PARMDCB5 ST    R7,DCBN
         SR    R7,R4
         BNP   PARMDCB6
         BAL   R9,DCBPIECE
PARMDCB6 L     R4,DCBN
         LA    R4,1(,R4)
         B     PARMDCB2
*  one piece for DCB (R4, length R7): what it says is noted
DCBPIECE LR    R15,R4
         LA    R14,0(R7,R4)
DP1      CR    R15,R14
         BNL   DPADD
         CLI   0(R15),C'='
         BE    DP2
         LA    R15,1(,R15)
         B     DP1
DP2      LR    R6,R15
         SR    R6,R4
         LA    R15,1(,R15)
         LR    R0,R14
         SR    R0,R15
         CH    R6,=H'7'
         BNE   DP3
         CLC   0(7,R4),=C'BLKSIZE'
         BNE   DP3
         CH    R0,=H'1'
         BNE   DP2A
         CLI   0(R15),C'0'
         BNE   DP2A
         MVI   CHANGED,1           BLKSIZE=0: it is worked out
         BR    R9
DP2A     OI    SEEN,SBLK
         B     DPADD
DP3      CH    R6,=H'5'
         BNE   DPADD
         CLC   0(5,R4),=C'LRECL'
         BNE   DP5
         SR    R1,R1
DP4      CR    R15,R14
         BNL   DP4A
         CLI   0(R15),C'0'
         BL    DPADD
         MH    R1,=H'10'
         IC    R0,0(,R15)
         N     R0,=F'15'
         AR    R1,R0
         LA    R15,1(,R15)
         B     DP4
DP4A     ST    R1,LRECL
         B     DPADD
DP5      CLC   0(5,R4),=C'RECFM'
         BNE   DPADD
         MVC   RECFM,0(R15)
DP6      CR    R15,R14
         BNL   DPADD
         CLI   0(R15),C'B'
         BNE   *+8
         MVI   RECFMB,1
         LA    R15,1(,R15)
         B     DP6
DPADD    L     R1,DCBXP
         LR    R14,R7
         BCTR  R14,0
         EX    R14,MOVEM
         AR    R1,R7
         MVI   0(R1),C','
         LA    R1,1(,R1)
         ST    R1,DCBXP
         BR    R9
MOVEM    MVC   0(0,R1),0(R4)
PARMDROP MVI   CHANGED,1
         B     PARMNEXT
PARMKEEP LR    R14,R4
         LR    R15,R7
         LR    R0,R5
         LR    R1,R7
         MVCL  R0,R14
         LR    R5,R0
         MVI   0(R5),C','
         LA    R5,1(,R5)
PARMNEXT CR    R2,R3
         BNL   PARM90
         LA    R2,1(,R2)           over the comma
         B     PARM1
*  all operands seen: the block size, and what goes into DCB
PARM90   CLI   KIND,4
         BNE   PARM95
         TM    SEEN,SBLK
         BO    PARM93
         CLI   RECFM,C' '
         BE    PARM93
         TM    SEEN,SNEW
         BO    PARM91
         TM    SEEN,SDISP
         BO    PARM93
         TM    SEEN,SSPACE
         BZ    PARM93
PARM91   L     R1,HALF             a new data set: half a track
         CLI   RECFM,C'F'
         BNE   PARM92
         L     R6,LRECL
         LTR   R6,R6
         BNP   PARM93
         CR    R6,R1
         BH    PARM93
         CLI   RECFMB,0
         BNE   *+10
         LR    R1,R6
         B     PARM92
         SR    R0,R0
         DR    R0,R6
         MR    R0,R6
PARM92   L     R6,DCBXP
         MVC   0(8,R6),=C'BLKSIZE='
         LA    R6,8(,R6)
         CVD   R1,DW
         OI    DW+7,X'0F'
         UNPK  0(5,R6),DW
         MVI   5(R6),C','
         LA    R6,6(,R6)
         ST    R6,DCBXP
         MVI   CHANGED,1
PARM93   L     R6,DCBXP            is there something for DCB
         LA    R1,DCBX
         SR    R6,R1
         BNP   PARM95
         BCTR  R6,0                without the last comma
         MVC   0(5,R5),=C'DCB=('
         LA    R5,5(,R5)
         LR    R14,R6
         BCTR  R14,0
         EX    R14,DCBM
         AR    R5,R6
         MVC   0(2,R5),=C'),'
         LA    R5,2(,R5)
         B     PARM95
DCBM     MVC   0(0,R5),DCBX
PARM95   CLI   KIND,2              a step inside an IF
         BNE   PARM95A
         CLC   SIFD,=H'0'
         BE    PARM95A
         MVI   HELPER,0
         BAL   R9,CONDBLD
         MVI   0(R5),C','
         LA    R5,1(,R5)
         MVI   CHANGED,1
PARM95A  TM    SEEN,SIRX           IRXJCL is done by BREXX, and that
         BZ    PARM95B             wants more storage than a step
         TM    SEEN,SREG           gets when it asks for none
         BO    PARM95B
         MVC   0(13,R5),=C'REGION=8192K,'
         LA    R5,13(,R5)
         MVI   CHANGED,1
PARM95B  L     R1,=A(OPN)          without the last comma
         CR    R5,R1
         BNH   *+6
         BCTR  R5,0
         ST    R5,OPNEND
         CLI   KIND,2              is this step IEBCOPY
         BNE   PARM99
         L     R1,=A(OPN)
         CLC   0(11,R1),=C'PGM=IEBCOPY'
         BNE   PARM99
         LA    R1,11(,R1)
         CR    R1,R5
         BNL   PARM98
         CLI   0(R1),C','
         BNE   PARM99
PARM98   MVI   SCOPY,1
PARM99   L     R9,PARMR
         BR    R9
*  the new statement: NAME OPER and OPN in cards of 71 columns
EMIT     MVC   LINE,BLANKS
         MVC   LINE(2),=C'//'
         MVC   LINE+2(8),NAME
         LA    R6,LINE+2
EMIT1    CLI   0(R6),C' '
         BE    EMIT2
         LA    R6,1(,R6)
         B     EMIT1
EMIT2    LA    R6,1(,R6)
         MVC   0(8,R6),OPER
EMIT3    CLI   0(R6),C' '
         BE    EMIT4
         LA    R6,1(,R6)
         B     EMIT3
EMIT4    LA    R6,1(,R6)
         L     R2,=A(OPN)
         L     R3,OPNEND
EMIT5    LA    R4,LINE+71
         SR    R4,R6               room on this card
         LR    R5,R3
         SR    R5,R2               what is left
         CR    R5,R4
         BH    EMIT6
         LTR   R5,R5               the last card
         BNP   EMIT5A
         BCTR  R5,0
         EX    R5,EMITM
EMIT5A   LA    R1,LINE
         BAL   R14,ENQ
         BR    R9
EMITM    MVC   0(0,R6),0(R2)
EMIT6    SR    R1,R1               the last comma that fits
         SR    R15,R15
         LR    R14,R2
         LA    R5,0(R4,R2)
EMIT7    CLI   0(R14),C''''
         BNE   EMIT8
         X     R1,=F'1'
         B     EMIT9
EMIT8    LTR   R1,R1
         BNZ   EMIT9
         CLI   0(R14),C','
         BNE   EMIT9
         LR    R15,R14
EMIT9    LA    R14,1(,R14)
         CR    R14,R5
         BL    EMIT7
         LTR   R15,R15
         BNZ   EMIT10
         LR    R15,R5              none: as much as fits
         BCTR  R15,0
EMIT10   LA    R15,1(,R15)
         LR    R5,R15
         SR    R5,R2
         BCTR  R5,0
         EX    R5,EMITM
         LR    R2,R15
         ST    R9,EMITR
         LA    R1,LINE
         BAL   R14,ENQ
         L     R9,EMITR
         MVC   LINE,BLANKS
         MVC   LINE(2),=C'//'
         LA    R6,LINE+15
         B     EMIT5
         LTORG
*  keyword, its length, the kinds (1 JOB 2 EXEC 4 DD), what to do
KEYS     DC    CL8'RECFM',AL1(5,4,4,0)
         DC    CL8'LRECL',AL1(5,4,4,0)
         DC    CL8'DSORG',AL1(5,4,4,0)
         DC    CL8'KEYLEN',AL1(6,4,4,0)
         DC    CL8'BLKSIZE',AL1(7,4,8,0)
         DC    CL8'DCB',AL1(3,4,12,0)
         DC    CL8'DSNTYPE',AL1(7,4,0,0)
         DC    CL8'STORCLAS',AL1(8,4,0,0)
         DC    CL8'MGMTCLAS',AL1(8,4,0,0)
         DC    CL8'DATACLAS',AL1(8,4,0,0)
         DC    CL8'AVGREC',AL1(6,4,0,0)
         DC    CL8'EATTR',AL1(5,4,0,0)
         DC    CL8'DLM',AL1(3,4,20,0)
         DC    CL8'DISP',AL1(4,4,24,0)
         DC    CL8'UNIT',AL1(4,4,28,0)
         DC    CL8'SPACE',AL1(5,4,32,0)
         DC    CL8'SYSOUT',AL1(6,4,40,0)
         DC    CL8'PGM',AL1(3,2,16,0)
         DC    CL8'REGION',AL1(6,2,48,0)
         DC    CL8'COND',AL1(4,2,44,0)
         DC    CL8'MEMLIMIT',AL1(8,3,0,0)
         DC    CL8'PARMDD',AL1(6,2,0,0)
         DC    CL8'NOTIFY',AL1(6,1,36,0)
         DC    CL8'SCHENV',AL1(6,1,0,0)
         DC    CL8'SYSAFF',AL1(6,1,0,0)
         DC    CL8'SYSTEM',AL1(6,1,0,0)
         DC    CL8'JOBRC',AL1(5,1,0,0)
         DC    CL8'EMAIL',AL1(5,1,0,0)
         DC    CL8'LINES',AL1(5,1,0,0)
         DC    CL8'BYTES',AL1(5,1,0,0)
         DC    CL8'PAGES',AL1(5,1,0,0)
         DC    CL8'CARDS',AL1(5,1,0,0)
         DC    CL8'CCSID',AL1(5,7,0,0)
         DC    X'FF'
PGMS     DC    CL8'ICEGENER',CL8'IEBGENER'
         DC    CL8'ICEMAN',CL8'AOSSORT'
         DC    CL8'SORT',CL8'AOSSORT'
         DC    CL8'DFSORT',CL8'AOSSORT'
         DC    CL8'IKJEFT1A',CL8'IKJEFT01'
         DC    CL8'IKJEFT1B',CL8'IKJEFT01'
         DC    X'FF'
UT3      DC    CL80'//SYSUT3   DD UNIT=SYSDA,SPACE=(TRK,(15,15))'
UT4      DC    CL80'//SYSUT4   DD UNIT=SYSDA,SPACE=(TRK,(15,15))'
BLANKS   DC    CL80' '
SNEW     EQU   1
SDISP    EQU   2
SSPACE   EQU   4
SBLK     EQU   8
SIRX     EQU   16
SREG     EQU   32
CARDR    DS    F
QBASE    DS    F
HDRP     DS    F
CONVR    DS    F
PARMR    DS    F
EMITR    DS    F
OPSEND   DS    F
OPNEND   DS    F
DCBAT    DS    F
DCBLEN   DS    F
DCBE     DS    F
DCBN     DS    F
DCBXP    DS    F
LRECL    DS    F
HALF     DS    F
DW       DS    D
DIRECT   DS    X
CHANGED  DS    X
KIND     DS    X
INDATA   DS    X
SEEN     DS    X
RECFM    DS    C
RECFMB   DS    X
DLM      DS    CL2
MEMN     DS    CL8
FETCHR   DS    F
MEMR     DS    F
PROCR    DS    F
FMODE    DC    X'00'
PCESV    DS    F
BLKAD    DS    F
OSSAVE   DS    18F
RBP      DC    X'80',AL3(RB)
RB       DC    AL1(20,1),AL2(0),AL2(0),AL2(0),A(TUALLOC),A(0),A(0)
TUALLOC  DC    A(TUDSN),A(TUSTAT),X'80',AL3(TUDDN)
TUFREE   DC    X'80',AL3(TUDDU)
TUDSN    DC    AL2(2),AL2(1),AL2(44),CL44' '
TUSTAT   DC    AL2(4),AL2(1),AL2(1),X'08'
         DS    0H
TUDDN    DC    AL2(X'55'),AL2(1),AL2(8),CL8' '
TUDDU    DC    AL2(1),AL2(1),AL2(8),CL8' '
IEXL     DC    X'91',AL3(MABEND)
IDCB     DCB   DDNAME=X,DSORG=PO,MACRF=R,EODAD=MEOD,SYNAD=MEOD,        X
               EXLST=IEXL
ABFLAG   DS    X
HELPER   DS    X
CEVEN    DS    X
CKEY     DS    CL4
CONDL    DS    H
CONDV    DS    CL80
NAME     DS    CL8
         DC    C' '
OPER     DS    CL8
         DC    C' '
SYMN     DS    CL8
SYMV     DS    CL44
LINE     DS    CL80
DCBX     DS    CL200
OPS      DS    CL3300
OPN      DS    CL3600
HDRS     DC    (NHDR*HDRLEN)X'00'
SLOTS    DC    (NSLOT*SLOTLEN)X'00'
R0       EQU   0
R1       EQU   1
R2       EQU   2
R3       EQU   3
R4       EQU   4
R5       EQU   5
R6       EQU   6
R7       EQU   7
R8       EQU   8
R9       EQU   9
R10      EQU   10
R11      EQU   11
R12      EQU   12
R13      EQU   13
R14      EQU   14
R15      EQU   15
         END
