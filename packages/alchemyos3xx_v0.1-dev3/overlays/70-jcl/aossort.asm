*  AOSSORT: the statements of DFSORT that the sort of MVS 3.8j does
*  not know. It reads SYSIN first. Are there only statements of the
*  old sort (SORT or MERGE with fields, RECORD, MODS, END), then the
*  sort of MVS does the work as before, when the job has SORTWK01 or
*  merges. Else AOSSORT does it itself,
*  in storage: SORTIN is read whole, so the region sets the limit.
*    SORT FIELDS=(p,l,f,o,..) or FIELDS=COPY, FORMAT=f; OPTION COPY
*    INCLUDE COND=(p,l,f,op,value,AND|OR,..), OMIT COND=(..)
*        value: C'..' X'..' a number, or another field p,l,f
*    OUTREC FIELDS=(..) or BUILD=(..): p,l  C'..'  X'..'  nX  X  c:
*    SUM FIELDS=NONE
*  Formats CH BI FI ZD PD, orders A D, compares EQ NE GT GE LT LE.
*  Messages go to SYSOUT. It ends with 0, or with 16 and a message.
*  Architecture: Tom Dyer. Code: Claude (Fable 5.2).
CONDD    DSECT
CPOS     DS    H
CLEN     DS    H
CPOS2    DS    H
CLEN2    DS    H
CFMT     DS    X
CFMT2    DS    X
COP      DS    X
CTYPE    DS    X
CNEXT    DS    X
         DS    X
CNUM     DS    PL16
CCON     DS    CL60
CONDLEN  EQU   *-CONDD
AOSSORT  CSECT
         STM   R14,R12,12(R13)
         LR    R12,R15
         USING AOSSORT,R12,R11,R10
         LA    R11,4095(,R12)
         LA    R11,1(,R11)
         LA    R10,4095(,R11)
         LA    R10,1(,R10)
         ST    R13,SAVE+4
         LA    R13,SAVE
         ST    R1,PARMAD
         OPEN  (SYSOUT,OUTPUT)
         OPEN  (SYSIN,INPUT)
         TM    SYSIN+48,X'10'
         BZ    OLD                 no statements: the old sort
*  the statements: one from each run of cards
READ     L     R9,=A(TXT)
         MVI   OPER,C' '
         MVC   OPER+1(7),OPER
READ1    GET   SYSIN,CARD
         CLI   CARD,C'*'
         BE    READ1
         LA    R2,CARD
         LA    R3,CARD+71
READ2    CLI   0(R2),C' '
         BNE   READ3
         LA    R2,1(,R2)
         CR    R2,R3
         BL    READ2
         B     READ1               an empty card
READ3    CLI   OPER,C' '
         BNE   READ5               it goes on: operands
         LA    R1,OPER
READ4    MVC   0(1,R1),0(R2)
         LA    R1,1(,R1)
         LA    R2,1(,R2)
         CLI   0(R2),C' '
         BE    READ4A
         CR    R2,R3
         BL    READ4
READ4A   CLI   0(R2),C' '
         BNE   READ5
         LA    R2,1(,R2)
         CR    R2,R3
         BL    READ4A
         B     READ8               no operands
READ5    SR    R1,R1               in quotes or not
READ6    CR    R2,R3
         BNL   READ7
         CLI   0(R2),C''''
         BNE   READ6A
         X     R1,=F'1'
         B     READ6B
READ6A   LTR   R1,R1
         BNZ   READ6B
         CLI   0(R2),C' '
         BE    READ7
READ6B   MVC   0(1,R9),0(R2)
         LA    R9,1(,R9)
         LA    R2,1(,R2)
         B     READ6
READ7    LR    R1,R9
         BCTR  R1,0
         CLI   0(R1),C','          a comma at the end: more to come
         BE    READ1
READ8    ST    R9,TXTE
         MVI   0(R9),C' '
         BAL   R9,PARSE
         B     READ
INEND    CLI   OPER,C' '           the end of SYSIN
         BE    INEND1
         ST    R9,TXTE
         MVI   0(R9),C' '
         BAL   R9,PARSE
INEND1   CLOSE (SYSIN)
         CLI   MODERN,0
         BNE   WORK
         CLI   OLDNEED,0           MERGE or MODS: only the old sort
         BNE   OLD
         DEVTYPE WK1,DW            work files: a job for the old sort
         LTR   R15,R15
         BNZ   WORK
OLD      CLOSE (SYSOUT)            only what the old sort knows
         L     R1,PARMAD
         LINK  EP=SORT
         B     EXIT
*  one statement: OPER, operands from TXT to TXTE
PARSE    ST    R9,PARSER
         CLC   OPER,=CL8'SORT'
         BE    PSORT
         CLC   OPER,=CL8'MERGE'
         BE    PSORT
         CLC   OPER,=CL8'OPTION'
         BE    POPT
         CLC   OPER,=CL8'INCLUDE'
         BE    PINCL
         CLC   OPER,=CL8'OMIT'
         BE    POMIT
         CLC   OPER,=CL8'OUTREC'
         BE    POUT
         CLC   OPER,=CL8'SUM'
         BE    PSUM
         CLC   OPER,=CL8'RECORD'
         BE    PARSEX
         CLC   OPER,=CL8'END'
         BE    PARSEX
         CLC   OPER,=CL8'MODS'
         BNE   BADSTMT
         MVI   OLDNEED,1
         B     PARSEX
PARSEX   L     R9,PARSER
         BR    R9
POPT     MVI   MODERN,1
         LA    R1,=C'COPY'
         LA    R0,4
         BAL   R14,FIND
         LTR   R2,R2
         BZ    PARSEX
         MVI   COPYF,1
         B     PARSEX
PSUM     MVI   MODERN,1
         LA    R1,=C'FIELDS=NONE'
         LA    R0,11
         BAL   R14,FIND
         LTR   R2,R2
         BZ    BADSTMT
         MVI   SUMF,1
         B     PARSEX
PSORT    MVI   GFMT,X'FF'
         LA    R1,=C'FORMAT='
         LA    R0,7
         BAL   R14,FIND
         LTR   R2,R2
         BZ    PSORT1
         BAL   R14,FMT
         STC   R1,GFMT
PSORT1   LA    R1,=C'FIELDS='
         LA    R0,7
         BAL   R14,FIND
         LTR   R2,R2
         BZ    BADSTMT
         CLC   0(4,R2),=C'COPY'
         BNE   PSORT2
         MVI   COPYF,1
         MVI   MODERN,1
         B     PARSEX
PSORT2   CLC   OPER,=CL8'MERGE'
         BNE   PSORT2A
         MVI   OLDNEED,1           the old sort merges
         B     PARSEX
PSORT2A  DS    0H
         CLI   0(R2),C'('
         BNE   BADSTMT
         LA    R2,1(,R2)
         LA    R4,KEYS
PSORT3   BAL   R14,NUM
         BCTR  R1,0
         STH   R1,0(,R4)
         BAL   R14,COMMA
         BAL   R14,NUM
         STH   R1,2(,R4)
         AH    R1,0(,R4)
         BAL   R14,NEEDS
         BAL   R14,COMMA
         MVC   4(1,R4),GFMT
         CLI   GFMT,X'FF'
         BNE   PSORT4
         BAL   R14,FMT
         STC   R1,4(,R4)
         BAL   R14,COMMA
PSORT4   MVI   5(R4),0
         CLI   0(R2),C'A'
         BE    PSORT5
         MVI   5(R4),1
         CLI   0(R2),C'D'
         BNE   BADSTMT
PSORT5   LA    R2,1(,R2)
         LA    R4,8(,R4)
         LH    R1,NKEYS
         LA    R1,1(,R1)
         STH   R1,NKEYS
         CH    R1,=H'12'
         BH    BADSTMT
         CLI   0(R2),C','
         BNE   PARSEX
         LA    R2,1(,R2)
         B     PSORT3
POMIT    MVI   INCF,2
         B     PINCL1
PINCL    MVI   INCF,1
PINCL1   MVI   MODERN,1
         MVI   GFMT,X'FF'
         LA    R1,=C'FORMAT='
         LA    R0,7
         BAL   R14,FIND
         LTR   R2,R2
         BZ    PINCL2
         BAL   R14,FMT
         STC   R1,GFMT
PINCL2   LA    R1,=C'COND='
         LA    R0,5
         BAL   R14,FIND
         LTR   R2,R2
         BZ    BADSTMT
         CLI   0(R2),C'('
         BNE   BADSTMT
         LA    R2,1(,R2)
         LA    R4,CONDS
         USING CONDD,R4
PINCL3   XC    CONDD(CONDLEN),CONDD
         BAL   R14,NUM
         BCTR  R1,0
         STH   R1,CPOS
         BAL   R14,COMMA
         BAL   R14,NUM
         STH   R1,CLEN
         AH    R1,CPOS
         BAL   R14,NEEDS
         BAL   R14,COMMA
         MVC   CFMT,GFMT
         CLI   GFMT,X'FF'
         BNE   PINCL4
         BAL   R14,FMT
         STC   R1,CFMT
         BAL   R14,COMMA
PINCL4   LA    R1,OPS
PINCL5   CLI   0(R1),X'FF'
         BE    BADSTMT
         CLC   0(2,R2),0(R1)
         BE    PINCL6
         LA    R1,3(,R1)
         B     PINCL5
PINCL6   MVC   COP,2(R1)
         LA    R2,2(,R2)
         BAL   R14,COMMA
         CLC   0(2,R2),=C'C'''     the value
         BE    PINCLC
         CLC   0(2,R2),=C'X'''
         BE    PINCLX
         MVI   SIGN,0
         CLI   0(R2),C'-'
         BNE   *+12
         MVI   SIGN,1
         LA    R2,1(,R2)
         CLI   0(R2),C'+'
         BNE   *+8
         LA    R2,1(,R2)
         BAL   R14,NUM
         CLI   0(R2),C','
         BNE   PINCLN
         CLI   1(R2),C'0'
         BL    PINCLN
         BCTR  R1,0                another field
         STH   R1,CPOS2
         LA    R2,1(,R2)
         BAL   R14,NUM
         STH   R1,CLEN2
         AH    R1,CPOS2
         BAL   R14,NEEDS
         MVI   CTYPE,2
         MVC   CFMT2,CFMT
         CLI   0(R2),C','
         BNE   PINCL8
         LA    R15,FMTS            is a format behind it
PINCL7   CLI   0(R15),X'FF'
         BE    PINCL8
         CLC   1(2,R2),0(R15)
         BE    PINCL7A
         LA    R15,3(,R15)
         B     PINCL7
PINCL7A  MVC   CFMT2,2(R15)
         LA    R2,3(,R2)
         B     PINCL8
PINCLN   MVI   CTYPE,1             a number
         CVD   R1,DW
         CLI   SIGN,0
         BE    *+10
         MVN   DW+7(1),=X'0D'
         ZAP   CNUM,DW
         B     PINCL8
PINCLC   CLC   CLEN,=H'60'
         BH    BADSTMT
         LA    R2,2(,R2)           characters
         MVC   CCON,BLANKS
         LA    R1,CCON
         LA    R0,60
PINCLC1  CLI   0(R2),C''''
         BNE   PINCLC2
         LA    R2,1(,R2)
         CLI   0(R2),C''''
         BNE   PINCL8
PINCLC2  MVC   0(1,R1),0(R2)
         LA    R1,1(,R1)
         LA    R2,1(,R2)
         C     R2,TXTE
         BNL   BADSTMT
         BCT   R0,PINCLC1
         B     BADSTMT
PINCLX   CLC   CLEN,=H'60'
         BH    BADSTMT
         LA    R2,2(,R2)           hexadecimal
         LA    R1,CCON
         LA    R0,60
PINCLX1  CLI   0(R2),C''''
         BE    PINCLX2
         BAL   R14,HEX2
         STC   R15,0(,R1)
         LA    R1,1(,R1)
         BCT   R0,PINCLX1
         B     BADSTMT
PINCLX2  LA    R2,1(,R2)
PINCL8   LH    R1,NCONDS
         LA    R1,1(,R1)
         STH   R1,NCONDS
         CH    R1,=H'16'
         BH    BADSTMT
         CLI   0(R2),C','
         BNE   PARSEX
         MVI   CNEXT,1
         CLC   1(4,R2),=C'AND,'
         BE    PINCL9A
         CLC   1(2,R2),=X'506B'    &,
         BE    PINCL9B
         MVI   CNEXT,2
         CLC   1(3,R2),=C'OR,'
         BE    PINCL9C
         CLC   1(2,R2),=X'4F6B'    |,
         BNE   BADSTMT
PINCL9B  LA    R2,3(,R2)
         B     PINCL9
PINCL9C  LA    R2,4(,R2)
         B     PINCL9
PINCL9A  LA    R2,5(,R2)
PINCL9   LA    R4,CONDLEN(,R4)
         B     PINCL3
         DROP  R4
POUT     MVI   MODERN,1
         LA    R1,=C'FIELDS='
         LA    R0,7
         BAL   R14,FIND
         LTR   R2,R2
         BNZ   POUT1
         LA    R1,=C'BUILD='
         LA    R0,6
         BAL   R14,FIND
         LTR   R2,R2
         BZ    BADSTMT
POUT1    CLI   0(R2),C'('
         BNE   BADSTMT
         LA    R2,1(,R2)
         LA    R4,OUTS
         L     R5,=A(POOL)
         SR    R6,R6               the length of the record so far
POUT2    XC    0(8,R4),0(R4)
         CLC   0(2,R2),=C'C'''
         BE    POUTC
         CLC   0(2,R2),=C'X'''
         BE    POUTX
         CLI   0(R2),C'X'
         BNE   POUT3
         LA    R1,1                one blank
         B     POUTB
POUT3    BAL   R14,NUM
         CLI   0(R2),C'X'
         BE    POUTB
         CLI   0(R2),C':'
         BNE   POUT4
         LA    R2,1(,R2)           c: go to that column
         BCTR  R1,0
         CR    R1,R6
         BL    BADSTMT
         MVI   0(R4),2
         SR    R1,R6
         STH   R1,2(,R4)
         AR    R6,R1
         LA    R4,8(,R4)
         LH    R1,NOUTS
         LA    R1,1(,R1)
         STH   R1,NOUTS
         B     POUT2
POUT4    BCTR  R1,0                a field
         STH   R1,2(,R4)
         BAL   R14,COMMA
         BAL   R14,NUM
         STH   R1,4(,R4)
         AR    R6,R1
         AH    R1,2(,R4)
         BAL   R14,NEEDS
         B     POUT8
POUTB    LA    R2,1(,R2)           blanks
         MVI   0(R4),2
         STH   R1,2(,R4)
         AR    R6,R1
         B     POUT8
POUTC    LA    R2,2(,R2)
         MVI   0(R4),1
         ST    R5,4(,R4)
         SR    R1,R1
POUTC1   CLI   0(R2),C''''
         BNE   POUTC2
         LA    R2,1(,R2)
         CLI   0(R2),C''''
         BNE   POUTC3
POUTC2   MVC   0(1,R5),0(R2)
         LA    R5,1(,R5)
         LA    R1,1(,R1)
         LA    R2,1(,R2)
         C     R2,TXTE
         BL    POUTC1
         B     BADSTMT
POUTC3   STH   R1,2(,R4)
         AR    R6,R1
         B     POUT8
POUTX    LA    R2,2(,R2)
         MVI   0(R4),1
         ST    R5,4(,R4)
         SR    R1,R1
POUTX1   CLI   0(R2),C''''
         BE    POUTX2
         BAL   R14,HEX2
         STC   R15,0(,R5)
         LA    R5,1(,R5)
         LA    R1,1(,R1)
         B     POUTX1
POUTX2   LA    R2,1(,R2)
         B     POUTC3
POUT8    LA    R4,8(,R4)
POUT2A   LH    R1,NOUTS
         LA    R1,1(,R1)
         STH   R1,NOUTS
         CH    R1,=H'60'
         BH    BADSTMT
         C     R5,=A(POOL+1900)
         BH    BADSTMT
         CLI   0(R2),C','
         BNE   POUT9
         LA    R2,1(,R2)
         B     POUT2
POUT9    CLI   0(R2),C')'
         BNE   BADSTMT
         STH   R6,OUTL
         B     PARSEX
BADSTMT  MVC   LINE+1(30),=CL30'AOSS002E NOT UNDERSTOOD:'
         MVC   LINE+26(8),OPER
         L     R1,=A(TXT)
         MVC   LINE+35(80),0(R1)
         BAL   R9,SAY
         B     FAIL
*  helpers for the statements (R2 goes over the text)
FIND     L     R2,=A(TXT)          behind the word R1 (length R0)
         LR    R15,R0
         BCTR  R15,0
FIND1    LA    R5,0(R15,R2)
         C     R5,TXTE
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
NUM      SR    R1,R1               a number
         CLI   0(R2),C'0'
         BL    BADSTMT
NUM1     CLI   0(R2),C'0'
         BLR   R14
         MH    R1,=H'10'
         IC    R15,0(,R2)
         N     R15,=F'15'
         AR    R1,R15
         LA    R2,1(,R2)
         B     NUM1
NEEDS    CH    R1,NEED             a record must be so long
         BNHR  R14
         STH   R1,NEED
         BR    R14
COMMA    CLI   0(R2),C','
         BNE   BADSTMT
         LA    R2,1(,R2)
         BR    R14
FMT      LA    R15,FMTS            a format: its code in R1
FMT1     CLI   0(R15),X'FF'
         BE    BADSTMT
         CLC   0(2,R2),0(R15)
         BE    FMT2
         LA    R15,3(,R15)
         B     FMT1
FMT2     SR    R1,R1
         IC    R1,2(,R15)
         LA    R2,2(,R2)
         BR    R14
HEX2     SR    R15,R15             two hexadecimal digits
         LA    R0,2
HEX2A    SLL   R15,4
         SR    R3,R3
         IC    R3,0(,R2)
         CH    R3,=H'240'
         BNL   HEX2B
         SH    R3,=H'183'
         B     HEX2C
HEX2B    SH    R3,=H'240'
HEX2C    AR    R15,R3
         LA    R2,1(,R2)
         BCT   R0,HEX2A
         LA    R0,60               (the count of the caller is kept)
         BR    R14
*  the work: read all, choose, sort, write
WORK     OPEN  (SORTIN,INPUT)
         TM    SORTIN+48,X'10'
         BZ    NOIN
         MVC   INRECFM,SORTIN+36
         MVC   INLRECL,SORTIN+82
         CLC   OUTL,=H'0'
         BNE   *+10
         MVC   OUTL,INLRECL
         CLC   NOUTS,=H'0'
         BE    WORK0
         TM    INRECFM,X'C0'       OUTREC makes records of one length
         BO    WORK0
         TM    INRECFM,X'40'
         BZ    WORK0
         NI    INRECFM,X'3F'
         OI    INRECFM,X'80'
WORK0    GETMAIN VC,LA=SIZES,A=AREA
         L     R6,AREA             records go up from here
         L     R7,AREA+4
         AR    R7,R6               pointers come down from here
         ST    R7,TOP
         SR    R8,R8               how many records are kept
WORK1    GET   SORTIN
         LR    R2,R1               the record
         LH    R3,SORTIN+82        and its length
         TM    SORTIN+36,X'C0'
         BO    WORK2
         TM    SORTIN+36,X'40'
         BZ    WORK2
         LH    R3,0(,R2)           variable: from its first word
WORK2    L     R1,READN
         LA    R1,1(,R1)
         ST    R1,READN
         CH    R3,NEED             long enough for every field named
         BL    SHORT
         CLI   INCF,0
         BE    WORK3
         BAL   R9,CHOOSE           R15: 1 the conditions are true
         CLI   INCF,2
         BNE   *+8
         X     R15,=F'1'
         LTR   R15,R15
         BZ    WORK1
WORK3    LA    R1,3(R3,R6)         room for it and its two words?
         N     R1,=X'FFFFFFFE'
         LA    R0,1(,R8)
         SLL   R0,3
         LCR   R0,R0
         A     R0,TOP
         CR    R1,R0
         BH    FULL
         STH   R3,0(,R6)
         SH    R7,=H'4'
         ST    R6,0(,R7)
         LA    R0,2(,R6)
         LR    R14,R2
         LR    R15,R3
         LR    R6,R1
         LR    R1,R3
         MVCL  R0,R14
         LA    R8,1(,R8)
         B     WORK1
INEOD    CLOSE (SORTIN)
         ST    R8,KEPT
         LTR   R8,R8
         BZ    WRITE
*  the pointers stand last first: turned round they are array P
         L     R2,TOP
         LR    R3,R8
         SLL   R3,2
         SR    R2,R3
         ST    R2,PA
         LR    R4,R2
         SR    R4,R3
         ST    R4,QA               and Q is the room below it
         L     R5,TOP
         SH    R5,=H'4'
ORDER    CR    R2,R5
         BNL   ORDERED
         L     R0,0(,R2)
         L     R1,0(,R5)
         ST    R1,0(,R2)
         ST    R0,0(,R5)
         LA    R2,4(,R2)
         SH    R5,=H'4'
         B     ORDER
ORDERED  DS    0H
         CLI   COPYF,0
         BNE   SUM
         CLC   NKEYS,=H'0'
         BE    SUM
*  merge sort: runs of 1, 2, 4 .. from one array to the other
         LA    R9,1                the width
MSORT    CR    R9,R8
         BNL   SUM
         SR    R7,R7               where the pair of runs begins
         L     R6,QA               where it goes
MPAIR    CR    R7,R8
         BNL   MDONE
         LR    R2,R7               left: R2 to R3
         LA    R3,0(R9,R7)
         CR    R3,R8
         BNH   *+6
         LR    R3,R8
         LR    R4,R3               right: R4 to R5
         LA    R5,0(R9,R4)
         CR    R5,R8
         BNH   *+6
         LR    R5,R8
         LR    R7,R5
MLOOP    CR    R2,R3
         BNL   MRIGHT
         CR    R4,R5
         BNL   MLEFT
         L     R1,PA
         LR    R14,R2
         SLL   R14,2
         L     R14,0(R14,R1)
         LR    R15,R4
         SLL   R15,2
         L     R15,0(R15,R1)
         STM   R14,R15,TWO
         BAL   R1,COMPARE          left against right
         BH    MTAKER
MTAKEL   L     R1,TWO
         LA    R2,1(,R2)
         B     MPUT
MTAKER   L     R1,TWO+4
         LA    R4,1(,R4)
MPUT     ST    R1,0(,R6)
         LA    R6,4(,R6)
         B     MLOOP
MLEFT    L     R1,PA               only the left is left
         LR    R14,R2
         SLL   R14,2
         L     R1,0(R14,R1)
         LA    R2,1(,R2)
         B     MPUT
MRIGHT   CR    R4,R5
         BNL   MPAIR
         L     R1,PA
         LR    R14,R4
         SLL   R14,2
         L     R1,0(R14,R1)
         LA    R4,1(,R4)
         B     MPUT
MDONE    L     R1,PA               the arrays change places
         MVC   PA,QA
         ST    R1,QA
         SLL   R9,1
         B     MSORT
*  SUM FIELDS=NONE: of records with the same keys the first stays
SUM      CLI   SUMF,0
         BE    WRITE
         CLC   NKEYS,=H'0'
         BE    WRITE
         L     R2,PA
         LR    R3,R2               where the kept ones go
         LR    R4,R8
         MVC   TWO(4),0(R2)
         LA    R5,1
         B     SUM3
SUM1     MVC   TWO+4(4),0(R2)
         BAL   R1,COMPARE
         BE    SUM4                the same: it goes
         MVC   TWO(4),TWO+4
         LA    R5,1(,R5)
SUM3     MVC   0(4,R3),TWO
         LA    R3,4(,R3)
SUM4     LA    R2,4(,R2)
         BCT   R4,SUM1
         LR    R8,R5
         ST    R8,KEPT
*  the output
WRITE    OPEN  (SORTOUT,OUTPUT)
         TM    SORTOUT+48,X'10'
         BZ    NOOUT
         LTR   R8,R8
         BZ    WRITE9
         L     R7,PA
WRITE1   L     R2,0(,R7)
         LH    R3,0(,R2)           its length
         LA    R2,2(,R2)
         CLC   NOUTS,=H'0'
         BE    WRITE5
         L     R4,=A(OUTREC)       OUTREC: piece by piece
         LA    R5,OUTS
         LH    R6,NOUTS
WRITE2   LH    R1,2(,R5)
         CLI   0(R5),1
         BE    WRITE3
         BH    WRITE4
         LH    R14,4(,R5)          a field: position in 2, length in 4
         AR    R1,R2
         LR    R0,R4
         AR    R4,R14
         LR    R15,R14
         LR    R14,R1
         LR    R1,R15
         MVCL  R0,R14
         B     WRITE4B
WRITE3   L     R14,4(,R5)          a constant
         LR    R15,R1
         LR    R0,R4
         AR    R4,R1
         MVCL  R0,R14
         B     WRITE4B
WRITE4   LR    R0,R4               blanks
         AR    R4,R1
         SR    R14,R14
         L     R15,=X'40000000'
         MVCL  R0,R14
WRITE4B  LA    R5,8(,R5)
         BCT   R6,WRITE2
         L     R2,=A(OUTREC)
         LH    R3,OUTL
WRITE5   TM    SORTOUT+36,X'C0'    how the output wants it
         BO    WRITE7
         TM    SORTOUT+36,X'40'
         BO    WRITE7              variable: as it is
         LH    R1,SORTOUT+82       fixed: cut or filled with blanks
         CR    R3,R1
         BE    WRITE7
         L     R0,=A(PADREC)
         LR    R14,R2
         LR    R15,R3
         CR    R15,R1
         BNH   *+6
         LR    R15,R1
         ICM   R15,8,=C' '
         L     R2,=A(PADREC)
         MVCL  R0,R14
WRITE7   PUT   SORTOUT,(R2)
         L     R1,WROTE
         LA    R1,1(,R1)
         ST    R1,WROTE
         LA    R7,4(,R7)
         BCT   R8,WRITE1
WRITE9   CLOSE (SORTOUT)
         MVC   LINE+1(60),MDONEM
         L     R1,READN
         CVD   R1,DW
         MVC   LINE+21(8),=X'4020202020202120'
         ED    LINE+21(8),DW+4
         L     R1,WROTE
         CVD   R1,DW
         MVC   LINE+37(8),=X'4020202020202120'
         ED    LINE+37(8),DW+4
         BAL   R9,SAY
         CLOSE (SYSOUT)
         SR    R15,R15
EXIT     L     R13,SAVE+4
         L     R14,12(,R13)
         LM    R0,R12,20(R13)
         BR    R14
NOIN     MVC   LINE+1(40),=CL40'AOSS003E THERE IS NO SORTIN'
         B     FAILSAY
NOOUT    MVC   LINE+1(40),=CL40'AOSS004E THERE IS NO SORTOUT'
         B     FAILSAY
FULL     MVC   LINE+1(70),MFULL
         B     FAILSAY
SHORT    MVC   LINE+1(70),MSHORT
         L     R1,READN
         CVD   R1,DW
         MVC   LINE+16(8),=X'4020202020202120'
         ED    LINE+16(8),DW+4
FAILSAY  BAL   R9,SAY
FAIL     CLOSE (SYSOUT)
         LA    R15,16
         B     EXIT
SAY      TM    SYSOUT+48,X'10'
         BZ    SAY1
         PUT   SYSOUT,LINE
         B     SAY2
SAY1     MVC   WPL+4(100),LINE+1
         WTO   MF=(E,WPL)
SAY2     MVI   LINE,C' '
         MVC   LINE+1(120),LINE
         BR    R9
*  are the conditions true for the record R2? R15: 1 yes
CHOOSE   STM   R2,R8,CHSV
         LA    R4,CONDS
         USING CONDD,R4
         SR    R8,R8               what the ORs gave
         LA    R7,1                what this run of ANDs gives
CHOOSE1  LH    R5,CPOS
         AR    R5,R2               the field
         LH    R6,CLEN
         CLI   CTYPE,1
         BE    CHOOSEN
         CLI   CTYPE,2
         BE    CHOOSEF
         LA    R3,CCON             characters
CHOOSEC  BCTR  R6,0
         EX    R6,CHCLC
         B     CHOOSE5
CHCLC    CLC   0(0,R5),0(R3)
CHOOSEF  LH    R3,CPOS2
         AR    R3,R2
         CLI   CFMT,2
         BL    CHOOSEC             characters or binary: as they are
         LR    R1,R3
         LH    R0,CLEN2
         SR    R15,R15
         IC    R15,CFMT2
         BAL   R14,TONUM
         ZAP   PKB,PKA
         B     CHOOSEN1
CHOOSEN  ZAP   PKB,CNUM
CHOOSEN1 LR    R1,R5
         LR    R0,R6
         SR    R15,R15
         IC    R15,CFMT
         BAL   R14,TONUM
         CP    PKA,PKB
CHOOSE5  LA    R1,0                (the condition code must stay)
         IC    R1,COP
         EX    R1,CHBC
         SR    R7,R7               this one is false
         B     CHOOSE6
CHBC     BC    0,CHOOSE6
CHOOSE6  CLI   CNEXT,1
         BE    CHOOSE7             AND: the run goes on
         OR    R8,R7
         LA    R7,1
         CLI   CNEXT,0
         BE    CHOOSE9
CHOOSE7  LA    R4,CONDLEN(,R4)
         B     CHOOSE1
CHOOSE9  LR    R15,R8
         LM    R2,R8,CHSV
         BR    R9
         DROP  R4
*  the field R1 (length R0, format R15) as a number in PKA
TONUM    STM   R2,R3,TNSV
         LR    R2,R0
         BCTR  R2,0
         CH    R15,=H'3'
         BE    TONUMZ
         BH    TONUMP
         SR    R3,R3               binary, up to four bytes
         CH    R15,=H'2'
         BNE   TONUMB
         TM    0(R1),X'80'
         BZ    TONUMB
         BCTR  R3,0                with a sign
TONUMB   SLL   R3,8
         IC    R3,0(,R1)
         LA    R1,1(,R1)
         BCT   R0,TONUMB
         CVD   R3,DW
         ZAP   PKA,DW
         B     TONUM9
TONUMZ   EX    R2,TNPACK
         B     TONUM9
TONUMP   EX    R2,TNZAP
TONUM9   LM    R2,R3,TNSV
         BR    R14
TNPACK   PACK  PKA,0(0,R1)
TNZAP    ZAP   PKA,0(0,R1)
*  the records TWO and TWO+4 by the keys. Link R1; CC as CLC gives
COMPARE  STM   R2,R9,CMSV
         ST    R1,CMR
         L     R2,TWO
         L     R3,TWO+4
         LA    R2,2(,R2)
         LA    R3,2(,R3)
         LA    R4,KEYS
         LH    R5,NKEYS
COMP1    LH    R6,0(,R4)
         LA    R7,0(R6,R2)
         LA    R8,0(R6,R3)
         CLI   5(R4),0
         BE    COMP2
         XR    R7,R8               descending: the other way round
         XR    R8,R7
         XR    R7,R8
COMP2    LH    R6,2(,R4)
         CLI   4(R4),2
         BNL   COMP3
         BCTR  R6,0
         EX    R6,COMPCLC
         B     COMP5
COMPCLC  CLC   0(0,R7),0(R8)
COMP3    LR    R1,R8
         LR    R0,R6
         SR    R15,R15
         IC    R15,4(,R4)
         BAL   R14,TONUM
         ZAP   PKB,PKA
         LR    R1,R7
         LR    R0,R6
         SR    R15,R15
         IC    R15,4(,R4)
         BAL   R14,TONUM
         CP    PKA,PKB
COMP5    BNE   COMP9
         LA    R4,8(,R4)
         BCT   R5,COMP1
         CR    R4,R4               all the same
COMP9    L     R1,CMR
         LM    R2,R9,CMSV
         BR    R1
*  what SORTOUT does not say comes from SORTIN and OUTREC
OUTEXIT  CLI   36(R1),0
         BNE   *+10
         MVC   36(1,R1),INRECFM
         CLC   82(2,R1),=H'0'
         BNE   OUTEX1
         MVC   82(2,R1),OUTL
         TM    36(R1),X'C0'
         BO    OUTEX1
         TM    36(R1),X'40'
         BZ    OUTEX1
         CLC   NOUTS,=H'0'
         BNE   OUTEX1
         MVC   82(2,R1),INLRECL
OUTEX1   CLC   62(2,R1),=H'0'
         BNER  R14
         LH    R3,82(,R1)          a block size: about 6000 bytes
         TM    36(R1),X'10'
         BZ    OUTEX3
         TM    36(R1),X'C0'
         BO    OUTEX2
         TM    36(R1),X'40'
         BO    OUTEX2
         SR    R4,R4
         LH    R5,=H'6144'
         CR    R5,R3
         BL    OUTEX3
         DR    R4,R3
         MR    R4,R3
         LR    R3,R5
         B     OUTEX4
OUTEX2   LH    R3,=H'6144'
         B     OUTEX4
OUTEX3   TM    36(R1),X'40'
         BZ    OUTEX4
         TM    36(R1),X'C0'
         BO    OUTEX4
         LA    R3,4(,R3)
OUTEX4   STH   R3,62(,R1)
         BR    R14
         LTORG
FMTS     DC    C'CH',AL1(0),C'AQ',AL1(0),C'AC',AL1(0),C'BI',AL1(1)
         DC    C'FI',AL1(2),C'ZD',AL1(3),C'PD',AL1(4),X'FF'
OPS      DC    C'EQ',X'80',C'NE',X'70',C'GT',X'20',C'LT',X'40'
         DC    C'GE',X'B0',C'LE',X'D0',X'FF'
MDONEM   DC    CL60'AOSS000I RECORDS IN           , OUT           '
MFULL    DC    CL70'AOSS005E SORTIN DOES NOT FIT IN THE REGION: MAKE REX
               GION= LARGER'
MSHORT   DC    CL70'AOSS006E RECORD          IS SHORTER THAN A FIELD THX
               AT IS NAMED'
BLANKS   DC    CL60' '
SIZES    DC    A(65536),A(12*1024*1024)
AREA     DS    2F
SAVE     DS    18F
PARMAD   DS    F
PARSER   DS    F
TXTE     DS    F
TOP      DS    F
PA       DS    F
QA       DS    F
CMR      DS    F
READN    DC    F'0'
WROTE    DC    F'0'
KEPT     DC    F'0'
TWO      DS    2F
CHSV     DS    7F
CMSV     DS    8F
TNSV     DS    2F
DW       DS    D
PKA      DS    PL16
PKB      DS    PL16
NKEYS    DC    H'0'
NCONDS   DC    H'0'
NOUTS    DC    H'0'
OUTL     DC    H'0'
INLRECL  DC    H'0'
NEED     DC    H'0'
INRECFM  DC    X'00'
MODERN   DC    X'00'
COPYF    DC    X'00'
OLDNEED  DC    X'00'
WK1      DC    CL8'SORTWK01'
SUMF     DC    X'00'
INCF     DC    X'00'
GFMT     DC    X'FF'
SIGN     DC    X'00'
OPER     DS    CL8
CARD     DS    CL80
LINE     DC    CL121' '
WPL      DC    AL2(104),X'8000',CL100' ',X'0000',X'0020'
KEYS     DS    12XL8
OUTS     DS    60XL8
CONDS    DS    16XL(CONDLEN)
OEXL     DC    X'85',AL3(OUTEXIT)
SYSIN    DCB   DDNAME=SYSIN,DSORG=PS,MACRF=GM,EODAD=INEND,             X
               RECFM=FB,LRECL=80
SYSOUT   DCB   DDNAME=SYSOUT,DSORG=PS,MACRF=PM,RECFM=FBA,LRECL=121,    X
               BLKSIZE=121
SORTIN   DCB   DDNAME=SORTIN,DSORG=PS,MACRF=GL,EODAD=INEOD
SORTOUT  DCB   DDNAME=SORTOUT,DSORG=PS,MACRF=PM,EXLST=OEXL
TXT      DS    CL2000
POOL     DS    CL2000
OUTREC   DS    CL32760
PADREC   DS    CL32760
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
