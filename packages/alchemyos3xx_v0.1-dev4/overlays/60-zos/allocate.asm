*  ALLOCATE of TSO with the operands of today, in front of the one of
*  MVS 3.8j. It takes LRECL RECFM BLKSIZE DSORG KEYLEN BUFNO EXPDT
*  RETPD (they go to ATTRIB, and USING to the real command), LIKE
*  (read from the label of the model), DSNTYPE, and the classes of
*  SMS, which this system does not have: it says so. A block size
*  that is not given is worked out as z/OS does: half a track.
*  A command with none of these goes to the real one untouched.
*  The real one is SYS2.CMDLIB(AOSALLO), a copy of SYS1.CMDLIB.
*  Architecture: Tom Dyer. Code: Claude (Fable 5.2).
         MACRO
&L       PUT   &S,&R=R8
&L       MVC   0(L'&S,&R),&S
         LA    &R,L'&S.(&R)
         MEND
ALLOCATE CSECT
         SAVE  (14,12)
         LR    R12,R15
         USING ALLOCATE,R12,R11
         LA    R11,4095(R12)
         LA    R11,1(R11)
         LR    R10,R1
         LA    R15,SAVEA
         ST    R13,4(R15)
         ST    R15,8(R13)
         LR    R13,R15
         MVC   CPPL2(16),0(R10)
         L     R2,0(R10)           the command as typed
         LH    R3,0(R2)
         LH    R4,2(R2)
         SH    R3,=H'4'
         SR    R3,R4               length of the operands
         BNP   PLAIN
         CH    R3,=H'900'
         BH    PLAIN
         LA    R2,4(R4,R2)
         L     R6,=A(OPS)
COPY     MVC   0(1,R6),0(R2)
         OI    0(R6),X'40'         capitals
         LA    R2,1(R2)
         LA    R6,1(R6)
         BCT   R3,COPY
         ST    R6,OPSEND
         L     R9,=A(OUT)          the command for the real one
         MVC   4(9,R9),=CL9'ALLOCATE'
         LA    R9,13(R9)
         L     R2,=A(OPS)
NEXT     C     R2,OPSEND
         BNL   SCANNED
         CLI   0(R2),C' '
         BE    SKIP
         CLI   0(R2),C','
         BNE   TOKEN
SKIP     LA    R2,1(R2)
         B     NEXT
TOKEN    LR    R4,R2               one operand with its brackets
         SR    R7,R7
         SR    R8,R8
TOK1     C     R2,OPSEND
         BNL   TOK9
         CLI   0(R2),C''''
         BNE   TOK2
TOKQ     LA    R2,1(R2)
         C     R2,OPSEND
         BNL   TOK9
         CLI   0(R2),C''''
         BNE   TOKQ
         B     TOK8
TOK2     CLI   0(R2),C'('
         BNE   TOK3
         LTR   R8,R8
         BNZ   TOK2A
         LTR   R7,R7
         BNZ   TOK2A
         LR    R7,R2
         SR    R7,R4               length of the keyword
TOK2A    LA    R8,1(R8)
         B     TOK8
TOK3     CLI   0(R2),C')'
         BNE   TOK4
         BCTR  R8,0
         LTR   R8,R8
         BP    TOK8
         LA    R2,1(R2)
         B     TOK9
TOK4     LTR   R8,R8
         BP    TOK8
         CLI   0(R2),C' '
         BE    TOK9
         CLI   0(R2),C','
         BE    TOK9
TOK8     LA    R2,1(R2)
         B     TOK1
TOK9     LR    R5,R2
         SR    R5,R4               length of the operand
         LTR   R7,R7
         BNZ   TOK9A
         LR    R7,R5
TOK9A    LA    R3,TABLE
LOOK     CLI   0(R3),X'FF'
         BE    KEEP
         SR    R1,R1
         IC    R1,8(R3)
         CR    R7,R1
         BL    LOOKN
         IC    R1,9(R3)
         CR    R7,R1
         BH    LOOKN
         LR    R1,R7
         BCTR  R1,0
         EX    R1,LOOKC
         BE    FOUND
LOOKN    LA    R3,12(R3)
         B     LOOK
LOOKC    CLC   0(0,R4),0(R3)
FOUND    SR    R1,R1
         IC    R1,10(R3)
         B     ACT(R1)
ACT      B     ASLOT
         B     AOTHER
         B     ALIKE
         B     ATYPE
         B     ASMS
         B     ANOTNEW
         B     ASPACE
         B     ADIR
         B     AFILE
ASLOT    BAL   R14,VALUE
         LTR   R0,R0
         BNP   KEEP
         CH    R0,=H'22'
         BH    KEEP
         SR    R15,R15
         IC    R15,11(R3)
         LA    R15,SLOTS(R15)
         STC   R0,0(R15)
         LR    R14,R0
         BCTR  R14,0
         EX    R14,SLOTM
         OI    FLAG,FATTR
         B     NEXT
SLOTM    MVC   1(0,R15),0(R1)
AOTHER   L     R15,OTHP
         LA    R1,0(R5,R15)
         C     R1,=A(OTHERS+200)
         BH    KEEP
         LR    R1,R5
         BCTR  R1,0
         EX    R1,OTHM
         AR    R15,R5
         MVI   0(R15),C' '
         LA    R15,1(R15)
         ST    R15,OTHP
         OI    FLAG,FATTR
         B     NEXT
OTHM     MVC   0(0,R15),0(R4)
ALIKE    BAL   R14,VALUE
         LTR   R0,R0
         BNP   KEEP
         CH    R0,=H'56'
         BH    KEEP
         STH   R0,LIKEL
         LR    R14,R0
         BCTR  R14,0
         EX    R14,LIKEM
         OI    FLAG,FLIKE
         B     NEXT
LIKEM    MVC   LIKEV(0),0(R1)
ATYPE    BAL   R14,VALUE
         OI    FLAG,FTOUCH
         CH    R0,=H'7'
         BNE   ATYPE2
         CLC   0(7,R1),=C'LIBRARY'
         BNE   ASMS
         OI    FLAG,FLIB+FPO
         B     NEXT
ATYPE2   CH    R0,=H'4'
         BNE   ATYPE3
         CLC   0(4,R1),=C'PDSE'
         BNE   ASMS
         OI    FLAG,FLIB+FPO
         B     NEXT
ATYPE3   CH    R0,=H'3'
         BNE   ASMS
         CLC   0(3,R1),=C'PDS'
         BNE   ASMS
         OI    FLAG,FPO
         B     NEXT
ASMS     OI    FLAG,FTOUCH         said and left out
         MVC   MSG3T,BLANKS
         LR    R1,R5
         CH    R1,=H'30'
         BNH   *+8
         LA    R1,30
         BCTR  R1,0
         EX    R1,MSG3M
         LA    R1,MSG3
         BAL   R14,SAY
         B     NEXT
MSG3M    MVC   MSG3T(0),0(R4)
ANOTNEW  OI    FLAG2,FOLD
         B     KEEP
ASPACE   OI    FLAG2,FSPACE
         B     KEEP
ADIR     OI    FLAG2,FDIR
         B     KEEP
AFILE    BAL   R14,VALUE
         LTR   R0,R0
         BNP   KEEP
         CH    R0,=H'8'
         BH    KEEP
         MVC   DDN,BLANKS
         LR    R14,R0
         BCTR  R14,0
         EX    R14,FILEM
         OI    FLAG2,FFILE
         B     KEEP
FILEM    MVC   DDN(0),0(R1)
KEEP     LR    R14,R4              the operand goes on as it is
         LR    R15,R5
         LR    R0,R9
         LR    R1,R5
         MVCL  R0,R14
         LR    R9,R0
         MVI   0(R9),C' '
         LA    R9,1(R9)
         B     NEXT
VALUE    LA    R1,1(R7,R4)         what is in the brackets
         LR    R0,R5
         SR    R0,R7
         SH    R0,=H'2'
         BR    R14
*
SCANNED  TM    FLAG,FATTR+FLIKE+FTOUCH
         BZ    PLAIN
         TIME  BIN                 a number for our names
         LR    R1,R0
         SR    R0,R0
         D     R0,=F'10000'
         CVD   R0,DW
         OI    DW+7,X'0F'
         UNPK  ATTN+4(4),DW+5(3)
         MVC   MODDD+4(4),ATTN+4
         MVC   NEWDD+4(4),ATTN+4
         TM    FLAG,FLIKE
         BZ    TYPED
*        LIKE: the model is allocated, its label read
         LA    R8,WK+4
         PUT   TALF
         PUT   MODDD
         PUT   TDA
         LH    R1,LIKEL
         BCTR  R1,0
         EX    R1,LIKEP
         AH    R8,LIKEL
         PUT   TSHR
         MVC   WK+2(2),=H'9'
         BAL   R14,RUNA
         LTR   R15,R15
         BNZ   FAIL
         OI    FLAG2,FMODEL
         MVC   MDCB+40(8),MODDD
         RDJFCB (MDCB)
         LTR   R15,R15
         BNZ   NOLABEL
         MVC   CAMDSN,JFCB
         MVC   CAMVOL,JFCB+118
         OBTAIN CAMSRCH
         LTR   R15,R15
         BNZ   NOLABEL
         DEVTYPE MODDD,DEVA,DEVTAB
         LTR   R15,R15
         BNZ   NOLABEL
         CLI   SLOTS+72,0          DSORG
         BNE   LIKE2
         LA    R1,=C'PO'
         TM    DSCB+38,X'02'
         BO    LIKE1
         LA    R1,=C'PS'
         TM    DSCB+38,X'40'
         BO    LIKE1
         LA    R1,=C'DA'
         TM    DSCB+38,X'20'
         BZ    LIKE2
LIKE1    MVI   SLOTS+72,2
         MVC   SLOTS+73(2),0(R1)
LIKE2    CLI   SLOTS+24,0          RECFM
         BNE   LIKE4
         LA    R15,SLOTS+25
         TM    DSCB+40,X'C0'
         BZ    LIKE4
         MVI   0(R15),C'U'
         BO    LIKE3
         MVI   0(R15),C'F'
         TM    DSCB+40,X'80'
         BO    LIKE3
         MVI   0(R15),C'V'
LIKE3    LA    R15,1(R15)
         LA    R1,RECBITS
LIKE3A   CLI   0(R1),0
         BE    LIKE3C
         IC    R2,0(R1)
         EX    R2,LIKETM
         BZ    LIKE3B
         MVI   0(R15),C' '
         MVC   1(1,R15),1(R1)
         LA    R15,2(R15)
LIKE3B   LA    R1,2(R1)
         B     LIKE3A
LIKETM   TM    DSCB+40,0
LIKE3C   LA    R1,SLOTS+25
         SR    R15,R1
         STC   R15,SLOTS+24
LIKE4    CLI   SLOTS,0             LRECL
         BNE   LIKE5
         LH    R1,DSCB+44
         N     R1,=X'0000FFFF'
         BZ    LIKE5
         LA    R15,SLOTS
         BAL   R14,DECS
LIKE5    CLI   SLOTS+48,0          BLKSIZE
         BNE   LIKE6
         LH    R1,DSCB+42
         N     R1,=X'0000FFFF'
         BZ    LIKE6
         LA    R15,SLOTS+48
         BAL   R14,DECS
LIKE6    TM    FLAG2,FSPACE
         BO    LIKE8
         LH    R5,DEVA+10          tracks in a cylinder
         LA    R3,1
         CLI   DSCB+61,0           no extent at all
         BE    LIKE7
         MVC   EXT(8),DSCB+63
         LH    R3,EXT+4
         SH    R3,EXT
         MR    R2,R5
         AH    R3,EXT+6
         SH    R3,EXT+2
         LA    R3,1(R3)            tracks in the first extent
LIKE7    SR    R7,R7
         ICM   R7,7,DSCB+51        what it grows by
         TM    DSCB+50,X'C0'
         BZ    LIKE7B
         BM    LIKE7A
         MR    R6,R5               cylinders
         B     LIKE7B
LIKE7A   TM    DSCB+50,X'80'
         BO    LIKE7B              tracks
         LR    R7,R3               blocks: as much again
LIKE7B   PUT   TSPACE,R=R9
         LR    R1,R3
         BAL   R14,DEC9
         MVI   0(R9),C','
         LA    R9,1(R9)
         LR    R1,R7
         BAL   R14,DEC9
         PUT   TTRACKS,R=R9
LIKE8    CLC   SLOTS+72(3),=X'02D7D6'  a library: its directory
         BNE   LIKE9
         TM    FLAG2,FDIR
         BO    LIKE9
         OPEN  (MDCB,INPUT)
         TM    MDCB+48,X'10'
         BZ    LIKE9
         SR    R7,R7
LIKE8A   GET   MDCB
         LA    R7,1(R7)
         B     LIKE8A
MEOD     CLOSE (MDCB)
         PUT   TDIR,R=R9
         LR    R1,R7
         BAL   R14,DEC9
         MVC   0(2,R9),=C') '
         LA    R9,2(R9)
         OI    FLAG2,FDIR
LIKE9    BAL   R14,UNMODEL
*
TYPED    TM    FLAG,FPO
         BZ    ATTR
         CLI   SLOTS+72,0
         BNE   TYPED2
         MVC   SLOTS+72(3),=X'02D7D6'
         OI    FLAG,FATTR
TYPED2   TM    FLAG,FLIB
         BZ    ATTR
         TM    FLAG2,FDIR
         BO    TYPED3
         PUT   TDIR20,R=R9
         OI    FLAG2,FDIR
TYPED3   LA    R1,MSG4
         BAL   R14,SAY
ATTR     LA    R1,SLOTS            is there anything for ATTRIB
         CLI   SLOTS+48,1
         BNE   ATTR0
         CLI   SLOTS+49,C'0'       BLKSIZE(0) is: work it out
         BNE   ATTR0
         MVI   SLOTS+48,0
ATTR0    L     R15,OTHP
         C     R15,=A(OTHERS)
         BH    ATTR1
         CLI   SLOTS,0
         BNE   ATTR1
         CLI   SLOTS+24,0
         BNE   ATTR1
         CLI   SLOTS+48,0
         BNE   ATTR1
         CLI   SLOTS+72,0
         BE    REAL
ATTR1    LA    R8,WK+4
         PUT   TATTR
         PUT   ATTN
         MVI   0(R8),C' '
         LA    R8,1(R8)
         LA    R3,SLOTS
         LA    R4,SLOTN
         LA    R5,4
ATTR2    CLI   0(R3),0
         BE    ATTR4
         MVC   0(8,R8),0(R4)
         LA    R8,7(R8)
         CLI   0(R8),C' '
         BNE   *+10
         BCTR  R8,0
         B     *-10
         MVI   1(R8),C'('
         LA    R8,2(R8)
         SR    R1,R1
         IC    R1,0(R3)
         BCTR  R1,0
         EX    R1,ATTRM
         LA    R8,1(R1,R8)
         MVC   0(2,R8),=C') '
         LA    R8,2(R8)
ATTR4    LA    R3,24(R3)
         LA    R4,8(R4)
         BCT   R5,ATTR2
         L     R15,OTHP            the others as they were typed
         L     R14,=A(OTHERS)
         SR    R15,R14
         BNP   ATTR5
         LR    R0,R8
         LR    R1,R15
         MVCL  R0,R14
         LR    R8,R0
ATTR5    MVC   WK+2(2),=H'7'
         BAL   R14,RUNT
         LTR   R15,R15
         BNZ   FAIL
         OI    FLAG2,FLIST
         PUT   TUSING,R=R9
         PUT   ATTN,R=R9
         MVC   0(2,R9),=C') '
         LA    R9,2(R9)
*        shall the block size be worked out afterwards
         TM    FLAG2,FOLD
         BO    REAL
         CLI   SLOTS+24,0
         BE    REAL
         CLI   SLOTS+48,0
         BNE   REAL
         OI    FLAG2,FSTAMP
         TM    FLAG2,FFILE
         BO    REAL
         MVC   DDN,NEWDD
         PUT   TF,R=R9
         PUT   NEWDD,R=R9
         MVC   0(2,R9),=C') '
         LA    R9,2(R9)
REAL     L     R2,=A(OUT)
         SR    R9,R2
         STH   R9,0(R2)
         MVC   2(2,R2),=H'9'
         ST    R2,CPPL2
         LA    R1,CPPL2
         LINK  EP=AOSALLO
         ST    R15,RC
         LTR   R15,R15
         BNZ   DONE
         TM    FLAG2,FSTAMP
         BZ    DONE
         DEVTYPE DDN,DEVA,DEVTAB
         LTR   R15,R15
         BNZ   DONE
         LA    R1,HALF             half a track of this device
STAMP1   CLI   0(R1),0
         BE    STAMP2
         CLC   0(1,R1),DEVA+3
         BE    STAMP2
         LA    R1,4(R1)
         B     STAMP1
STAMP2   LH    R7,2(R1)
         CLI   SLOTS+25,C'F'
         BNE   STAMP5              V and U: half a track
         LA    R15,SLOTS
         BAL   R14,NUMBER
         LTR   R1,R1
         BNP   DONE
         CR    R1,R7
         BH    DONE
         LR    R5,R1
         LA    R3,SLOTS+25         blocked?
         SR    R4,R4
         IC    R4,SLOTS+24
STAMP3   CLI   0(R3),C'B'
         BE    STAMP4
         LA    R3,1(R3)
         BCT   R4,STAMP3
         LR    R7,R5               not blocked: one record
         B     STAMP5
STAMP4   SR    R6,R6
         DR    R6,R5
         MR    R6,R5               whole records
STAMP5   STH   R7,SDCB+62
         MVC   SDCB+40(8),DDN
         CLC   SLOTS+72(3),=X'02D7D6'
         BNE   *+8
         MVI   SDCB+26,X'02'
         OPEN  (SDCB,OUTPUT)       this writes it into the label
         TM    SDCB+48,X'10'
         BZ    DONE
         CLOSE (SDCB)
DONE     TM    FLAG2,FLIST
         BZ    DONE2
         LA    R8,WK+4
         PUT   TFREEA
         PUT   ATTN
         MVC   0(2,R8),=C') '
         LA    R8,2(R8)
         MVC   WK+2(2),=H'5'
         BAL   R14,RUNF
DONE2    L     R15,RC
EXIT     L     R13,4(R13)
         RETURN (14,12),RC=(15)
NOLABEL  LA    R1,MSG5
         BAL   R14,SAY
FAIL     BAL   R14,UNMODEL
         MVC   RC,=F'12'
         B     DONE
PLAIN    LR    R1,R10              nothing of ours: as it came
         LINK  EP=AOSALLO
         B     EXIT
*
UNMODEL  TM    FLAG2,FMODEL
         BZR   R14
         NI    FLAG2,255-FMODEL
         ST    R14,UNMR
         LA    R8,WK+4
         PUT   TFREEF
         PUT   MODDD
         MVC   0(2,R8),=C') '
         LA    R8,2(R8)
         MVC   WK+2(2),=H'5'
         BAL   R14,RUNF
         L     R14,UNMR
         BR    R14
RUNA     LA    R0,0                R8: the end of the text in WK
         B     RUN
RUNT     LA    R0,4
         B     RUN
RUNF     LA    R0,8
RUN      ST    R14,RUNR
         LA    R1,WK
         SR    R8,R1
         STH   R8,WK
         ST    R1,CPPL2
         LA    R1,CPPL2
         LR    R15,R0
         B     *+4(R15)
         B     RUN1
         B     RUN2
         B     RUN3
RUN1     LINK  EP=AOSALLO
         B     RUN9
RUN2     LINK  EP=ATTRIB
         B     RUN9
RUN3     LINK  EP=FREE
RUN9     L     R14,RUNR
         BR    R14
SAY      ST    R14,SAYR            R1: length, zero, text
         STM   R2,R4,SAYS
         LR    R2,R1
         L     R3,4(R10)
         L     R4,12(R10)
         XC    ECB,ECB
         PUTLINE PARM=PTPB,UPT=(R3),ECT=(R4),ECB=ECB,                  X
               OUTPUT=((R2),TERM,SINGLE,DATA),MF=(E,IOPL)
         LM    R2,R4,SAYS
         L     R14,SAYR
         BR    R14
DEC9     CVD   R1,DW               a number at R9
         OI    DW+7,X'0F'
         UNPK  DIGITS,DW
         LA    R1,DIGITS
         LA    R0,7
DEC9A    CLI   0(R1),C'0'
         BNE   DEC9B
         LA    R1,1(R1)
         BCT   R0,DEC9A
DEC9B    LA    R0,DIGITS+8
         SR    R0,R1
         LR    R15,R0
         BCTR  R15,0
         EX    R15,DEC9M
         AR    R9,R0
         BR    R14
DEC9M    MVC   0(0,R9),0(R1)
DECS     ST    R9,DECR             a number into the slot at R15
         LA    R9,1(R15)
         LR    R2,R15
         LR    R3,R14
         BAL   R14,DEC9
         SR    R9,R2
         BCTR  R9,0
         STC   R9,0(R2)
         L     R9,DECR
         OI    FLAG,FATTR
         BR    R3
NUMBER   SR    R1,R1               the number in the slot at R15
         SR    R0,R0
         IC    R0,0(R15)
         LTR   R0,R0
         BZR   R14
NUM1     LA    R15,1(R15)
         CLI   0(R15),C'0'
         BL    NUMBAD
         MH    R1,=H'10'
         IC    R2,0(R15)
         N     R2,=F'15'
         AR    R1,R2
         BCT   R0,NUM1
         BR    R14
NUMBAD   SR    R1,R1
         BCTR  R1,0
         BR    R14
LIKEP    MVC   0(0,R8),LIKEV
ATTRM    MVC   0(0,R8),1(R3)
         LTORG
*        name, least and full length, what to do, slot
TABLE    DC    CL8'LRECL',AL1(2,5,0,0)
         DC    CL8'RECFM',AL1(3,5,0,24)
         DC    CL8'BLKSIZE',AL1(3,7,0,48)
         DC    CL8'DSORG',AL1(3,5,0,72)
         DC    CL8'KEYLEN',AL1(4,6,4,0)
         DC    CL8'BUFNO',AL1(4,5,4,0)
         DC    CL8'EXPDT',AL1(2,5,4,0)
         DC    CL8'RETPD',AL1(3,5,4,0)
         DC    CL8'LIKE',AL1(2,4,8,0)
         DC    CL8'DSNTYPE',AL1(4,7,12,0)
         DC    CL8'STORCLAS',AL1(2,8,16,0)
         DC    CL8'MGMTCLAS',AL1(2,8,16,0)
         DC    CL8'DATACLAS',AL1(5,8,16,0)
         DC    CL8'OLD',AL1(2,3,20,0)
         DC    CL8'SHR',AL1(2,3,20,0)
         DC    CL8'MOD',AL1(2,3,20,0)
         DC    CL8'SYSOUT',AL1(2,6,20,0)
         DC    CL8'DUMMY',AL1(2,5,20,0)
         DC    CL8'SPACE',AL1(2,5,24,0)
         DC    CL8'DIR',AL1(2,3,28,0)
         DC    CL8'FILE',AL1(1,4,32,0)
         DC    CL8'DDNAME',AL1(2,6,32,0)
         DC    X'FF'
SLOTN    DC    CL8'LRECL',CL8'RECFM',CL8'BLKSIZE',CL8'DSORG'
RECBITS  DC    X'10',C'B',X'08',C'S',X'20',C'T',X'04',C'A',X'02',C'M'
         DC    X'00'
         DS    0H
HALF     DC    X'0F00',H'27998',X'0E00',H'23476',X'0B00',H'9442'
         DC    X'0900',H'6447',X'0D00',H'6447',X'0A00',H'4100'
         DC    X'0C00',H'17600',X'0800',H'3520',X'0000',H'3520'
TALF     DC    C'ALLOCATE F('
TDA      DC    C') DA('
TSHR     DC    C') SHR'
TATTR    DC    C'ATTRIB '
TUSING   DC    C'USING('
TF       DC    C'F('
TFREEA   DC    C'FREE ATTRLIST('
TFREEF   DC    C'FREE F('
TSPACE   DC    C'SPACE('
TTRACKS  DC    C') TRACKS '
TDIR     DC    C'DIR('
TDIR20   DC    C'DIR(20) '
ATTN     DC    CL8'AOSA0000'
MODDD    DC    CL8'AOSM0000'
NEWDD    DC    CL8'AOSD0000'
DDN      DC    CL8' '
BLANKS   DC    CL40' '
MSG3     DC    AL2(MSG4-MSG3),H'0',C'AOSA003I '
MSG3T    DC    CL30' ',C' LEFT OUT, THIS SYSTEM HAS NO SMS'
MSG4     DC    AL2(MSG5-MSG4),H'0',C'AOSA004I '
         DC    C'THIS SYSTEM HAS NO PDSE, '
         DC    C'A PDS IS MADE IN ITS PLACE'
MSG5     DC    AL2(FLAG-MSG5),H'0',C'AOSA005I THE LABEL OF THE MODEL '
         DC    C'CAN NOT BE READ'
FLAG     DC    X'00'
FATTR    EQU   X'80'
FLIKE    EQU   X'40'
FTOUCH   EQU   X'20'
FLIB     EQU   X'10'
FPO      EQU   X'08'
FLAG2    DC    X'00'
FOLD     EQU   X'80'
FSPACE   EQU   X'40'
FDIR     EQU   X'20'
FFILE    EQU   X'10'
FMODEL   EQU   X'08'
FLIST    EQU   X'04'
FSTAMP   EQU   X'02'
DW       DS    D
DIGITS   DS    CL8
EXT      DS    4H
SAVEA    DS    18F
CPPL2    DS    4F
OPSEND   DS    F
OTHP     DC    A(OTHERS)
RC       DC    F'0'
RUNR     DS    F
SAYR     DS    F
SAYS     DS    3F
UNMR     DS    F
DECR     DS    F
ECB      DS    F
IOPL     DS    4F
PTPB     PUTLINE MF=L
DEVA     DS    5F
LIKEL    DC    H'0'
LIKEV    DS    CL56
SLOTS    DC    XL96'00'
CAMSRCH  CAMLST SEARCH,CAMDSN,CAMVOL,DSCB
CAMDSN   DS    CL44
CAMVOL   DS    CL6
DSCB     DS    0D,CL140
MEXL     DC    X'87',AL3(JFCB)
JFCB     DS    CL176
MDCB     DCB   DDNAME=X,DSORG=PS,MACRF=GL,RECFM=F,LRECL=256,           X
               BLKSIZE=256,EODAD=MEOD,EXLST=MEXL
SDCB     DCB   DDNAME=X,DSORG=PS,MACRF=W
WK       DS    CL300
OTHERS   DS    CL204
OPS      DS    CL904
OUT      DS    CL1300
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
