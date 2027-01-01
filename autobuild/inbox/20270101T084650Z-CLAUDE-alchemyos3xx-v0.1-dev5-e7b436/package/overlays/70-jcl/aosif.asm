*  AOSIF: the helper step of IF/THEN/ELSE. The converter in JES2
*  puts it where the IF statement stood, with the condition as its
*  PARM. It reads what the steps before it did from the step tables
*  of the job and ends with 0 (true), 1 (false) or 16 (the condition
*  is not understood). The steps of the THEN and the ELSE part are
*  given COND tests on it.
*    [step.[procstep.]]RC op number      op: = ¬= > < >= <= ¬> ¬<
*    [step.]ABEND [=TRUE|FALSE]              or EQ NE GT LT GE LE NG NL
*    [step.]ABENDCC = Sxxx | Uxxxx
*    step.RUN [=TRUE|FALSE]              NOT ¬   AND &   OR |   ( )
*  RC without a step is the highest code of the steps that ran.
*  Architecture: Tom Dyer. Code: Claude (Fable 5.2).
AOSIF    CSECT
         STM   R14,R12,12(R13)
         LR    R12,R15
         USING AOSIF,R12,R11
         LA    R11,4095(,R12)
         LA    R11,1(,R11)
         ST    R13,SAVE+4
         LA    R13,SAVE
         L     R2,0(,R1)
         LH    R3,0(,R2)
         LA    R2,2(,R2)
         LTR   R3,R3
         BNP   BAD
         CH    R3,=H'100'
         BH    BAD
         LR    R1,R3
         BCTR  R1,0
         EX    R1,TEXTM
         AR    R3,R2               the end of the condition
         L     R4,X'21C'
         L     R4,X'B4'(,R4)
         L     R4,JSCBJCT-IEZJSCB(,R4)
         LA    R4,16(,R4)
         ST    R4,JCTAD
         LA    R9,STK
         BAL   R14,EXPR
         BAL   R14,GETTOK
         LTR   R0,R0
         BNZ   BAD
         LTR   R5,R5
         BZ    FALSE
         MVC   WPL+4(16),=CL16'AOSIF010I TRUE:'
         SR    R15,R15
         B     TELL
FALSE    MVC   WPL+4(16),=CL16'AOSIF010I FALSE:'
         LA    R15,1
         B     TELL
BAD      MVC   WPL+4(16),=CL16'AOSIF011E WHAT:'
         LA    R15,16
TELL     LR    R2,R15
         WTO   MF=(E,WPL)
         LR    R15,R2
         L     R13,SAVE+4
         L     R14,12(,R13)
         LM    R0,R12,20(R13)
         BR    R14
TEXTM    MVC   WPL+20(0),0(R2)
*  expr: term OR term ..        the result is in R5
EXPR     ST    R14,0(,R9)
         LA    R9,4(,R9)
         BAL   R14,TERM
EXPR1    BAL   R14,GETTOK
         CH    R0,=H'7'
         BNE   EXPR9
         ST    R5,0(,R9)
         LA    R9,4(,R9)
         BAL   R14,TERM
         SH    R9,=H'4'
         O     R5,0(,R9)
         B     EXPR1
EXPR9    L     R2,PREV
         SH    R9,=H'4'
         L     R14,0(,R9)
         BR    R14
*  term: factor AND factor ..
TERM     ST    R14,0(,R9)
         LA    R9,4(,R9)
         BAL   R14,FACTOR
TERM1    BAL   R14,GETTOK
         CH    R0,=H'6'
         BNE   EXPR9
         ST    R5,0(,R9)
         LA    R9,4(,R9)
         BAL   R14,FACTOR
         SH    R9,=H'4'
         N     R5,0(,R9)
         B     TERM1
*  factor: NOT factor, ( expr ), or one test
FACTOR   ST    R14,0(,R9)
         LA    R9,4(,R9)
         LA    R0,STK+L'STK-16
         CR    R9,R0
         BNL   BAD
         BAL   R14,GETTOK
         CH    R0,=H'5'
         BNE   FACTOR1
         BAL   R14,FACTOR
         X     R5,=F'1'
         B     FACTOR9
FACTOR1  CH    R0,=H'1'
         BNE   FACTOR2
         BAL   R14,EXPR
         BAL   R14,GETTOK
         CH    R0,=H'2'
         BNE   BAD
         B     FACTOR9
FACTOR2  CH    R0,=H'3'
         BNE   BAD
         BAL   R14,REL
FACTOR9  SH    R9,=H'4'
         L     R14,0(,R9)
         BR    R14
*  one test: [step.[procstep.]]keyword [op value]
REL      ST    R14,0(,R9)
         LA    R9,4(,R9)
         MVC   P1(24),BLANKS
         LA    R1,WORD
         LA    R6,P1
         LR    R7,R6
         SR    R8,R8               how many parts less one
         LH    R0,WLEN
REL1     CLI   0(R1),C'.'
         BNE   REL2
         LA    R8,1(,R8)
         CH    R8,=H'2'
         BH    BAD
         LA    R6,8(,R6)
         LR    R7,R6
         B     REL3
REL2     LA    R15,8(,R6)
         CR    R7,R15
         BNL   BAD
         MVC   0(1,R7),0(R1)
         LA    R7,1(,R7)
REL3     LA    R1,1(,R1)
         BCT   R0,REL1
         STH   R8,QN
         MVC   KW,P1
         LTR   R8,R8
         BZ    REL4
         MVC   KW,P2
         MVC   Q1,P1
         CH    R8,=H'1'
         BE    REL4
         MVC   KW,P3
         MVC   Q2,P2
REL4     BAL   R14,SCAN
         MVI   OPM,0
         BAL   R14,GETTOK
         CH    R0,=H'4'
         BE    REL5
         L     R2,PREV
         B     REL6
REL5     STC   R1,OPM
         BAL   R14,GETTOK
         CH    R0,=H'3'
         BNE   BAD
REL6     CLC   KW,=CL8'RC'
         BE    RELRC
         SR    R7,R7
         CLC   KW,=CL8'ABEND'
         BNE   REL7
         IC    R7,FAB
         B     RELBOOL
REL7     CLC   KW,=CL8'RUN'
         BNE   REL8
         IC    R7,FRAN
         B     RELBOOL
REL8     CLC   KW,=CL8'ABENDCC'
         BNE   BAD
         CLI   OPM,0
         BE    BAD
         L     R1,JCTAD
         L     R6,JCTACODE-JCT(,R1)
         SR    R7,R7
         LA    R1,WORD+1
         LH    R0,WLEN
         BCTR  R0,0
         LTR   R0,R0
         BNP   BAD
         CLI   WORD,C'U'
         BE    RELCCU
         CLI   WORD,C'S'
         BNE   BAD
         SRL   R6,12               the system code
RELCCS   SLL   R7,4
         IC    R15,0(,R1)
         N     R15,=F'255'
         CH    R15,=H'240'
         BNL   RELCCS1
         SH    R15,=H'183'         A is 10
         B     RELCCS2
RELCCS1  SH    R15,=H'240'
RELCCS2  AR    R7,R15
         LA    R1,1(,R1)
         BCT   R0,RELCCS
         B     RELCC
RELCCU   MH    R7,=H'10'
         IC    R15,0(,R1)
         N     R15,=F'15'
         AR    R7,R15
         LA    R1,1(,R1)
         BCT   R0,RELCCU
RELCC    N     R6,=X'00000FFF'
         SR    R5,R5
         CLI   FAB,0
         BE    RELCC1
         CR    R6,R7
         BNE   RELCC1
         LA    R5,1
RELCC1   CLI   OPM,X'70'
         BNE   REL9
         X     R5,=F'1'
         B     REL9
RELBOOL  LR    R5,R7
         CLI   OPM,0
         BE    REL9
         LA    R6,1
         CLC   WORD(8),=CL8'TRUE'
         BE    RELBOOL1
         SR    R6,R6
         CLC   WORD(8),=CL8'FALSE'
         BNE   BAD
RELBOOL1 SR    R5,R5
         CR    R7,R6
         BNE   *+8
         LA    R5,1
         CLI   OPM,X'70'
         BNE   REL9
         X     R5,=F'1'
         B     REL9
RELRC    CLI   OPM,0
         BE    BAD
         SR    R6,R6               the number
         LA    R1,WORD
         LH    R0,WLEN
RELRC1   CLI   0(R1),C'0'
         BL    BAD
         MH    R6,=H'10'
         IC    R15,0(,R1)
         N     R15,=F'15'
         AR    R6,R15
         LA    R1,1(,R1)
         BCT   R0,RELRC1
         SR    R5,R5
         L     R7,MAXRC
         LTR   R7,R7
         BNM   RELRC2
         CLC   QN,=H'0'            that step did not run: false
         BNE   REL9
         SR    R7,R7               no step ran yet: 0
RELRC2   SR    R1,R1
         IC    R1,OPM
         CR    R7,R6
         EX    R1,RELBC
         B     REL9
RELBC    BC    0,RELTRUE
RELTRUE  LA    R5,1
REL9     SH    R9,=H'4'
         L     R14,0(,R9)
         BR    R14
*  what the steps before this one did (Q1, Q2, QN say which)
SCAN     MVC   MAXRC,=F'-1'
         MVI   FRAN,0
         MVI   FAB,0
         L     R1,JCTAD
         L     R6,JCTSDKAD-JCT(,R1)
SCAN1    SRL   R6,8
         LTR   R6,R6
         BZR   R14
         LA    R6,16(,R6)
         USING SCT,R6
         TM    172(R6),X'C0'
         BZR   R14                 not yet reached
         BO    SCAN2               it ran
         TM    172(R6),X'80'
         BOR   R14                 this step itself
         B     SCAN8               passed over
SCAN2    CLC   QN,=H'0'
         BNE   SCAN3
         TM    SCTABCND,SCTABEND
         BO    SCAN6
         CLC   SCTSNAME(5),=C'AOSIF'
         BE    SCAN8
         B     SCAN5
SCAN3    CLC   QN,=H'1'
         BNE   SCAN4
         CLC   SCTSNAME,Q1
         BE    SCAN5
         CLC   SCTSCLPC,Q1
         BE    SCAN5
         B     SCAN8
SCAN4    CLC   SCTSCLPC,Q1
         BNE   SCAN8
         CLC   SCTSNAME,Q2
         BNE   SCAN8
SCAN5    MVI   FRAN,1
         TM    SCTABCND,SCTABEND
         BO    SCAN6
         SR    R1,R1
         ICM   R1,3,SCTSEXEC
         C     R1,MAXRC
         BNH   SCAN8
         ST    R1,MAXRC
         B     SCAN8
SCAN6    MVI   FAB,1
         MVI   FRAN,1
SCAN8    L     R6,SCTANSCT
         B     SCAN1
         DROP  R6
*  the next word or sign. R0: 0 end 1 ( 2 ) 3 word 4 op (R1) 5 NOT
*  6 AND 7 OR
GETTOK   CR    R2,R3
         BNL   GTEND
         CLI   0(R2),C' '
         BNE   GT1
         LA    R2,1(,R2)
         B     GETTOK
GTEND    ST    R2,PREV
         SR    R0,R0
         BR    R14
GT1      ST    R2,PREV
         LA    R0,1
         CLI   0(R2),C'('
         BE    GTONE
         LA    R0,2
         CLI   0(R2),C')'
         BE    GTONE
         LA    R0,6
         CLI   0(R2),X'50'
         BE    GTONE
         LA    R0,7
         CLI   0(R2),X'4F'
         BE    GTONE
         LA    R0,4
         CLI   0(R2),X'5F'         the not sign
         BNE   GT3
         LA    R1,X'70'
         CLI   1(R2),C'='
         BE    GTTWO
         LA    R1,X'D0'
         CLI   1(R2),C'>'
         BE    GTTWO
         LA    R1,X'B0'
         CLI   1(R2),C'<'
         BE    GTTWO
         LA    R0,5
         B     GTONE
GT3      LA    R1,X'80'
         CLI   0(R2),C'='
         BE    GTONE
         CLI   0(R2),C'>'
         BNE   GT4
         LA    R1,X'B0'
         CLI   1(R2),C'='
         BE    GTTWO
         LA    R1,X'20'
         B     GTONE
GT4      CLI   0(R2),C'<'
         BNE   GT5
         LA    R1,X'D0'
         CLI   1(R2),C'='
         BE    GTTWO
         LA    R1,X'40'
         B     GTONE
GTTWO    LA    R2,1(,R2)
GTONE    LA    R2,1(,R2)
         BR    R14
GT5      MVC   WORD,BLANKS         a word
         LA    R15,WORD
         SR    R0,R0
GT6      CR    R2,R3
         BNL   GT8
         CLI   0(R2),C'A'
         BNL   GT7
         CLI   0(R2),C'.'
         BE    GT7
         CLI   0(R2),C'$'
         BE    GT7
         CLI   0(R2),C'#'
         BE    GT7
         CLI   0(R2),C'@'
         BNE   GT8
GT7      CH    R0,=H'26'
         BNL   BAD
         MVC   0(1,R15),0(R2)
         LA    R15,1(,R15)
         LA    R2,1(,R2)
         AH    R0,=H'1'
         B     GT6
GT8      LTR   R0,R0
         BZ    BAD
         STH   R0,WLEN
         LA    R15,WORDS
GT9      CLI   0(R15),X'FF'
         BE    GT10
         CLC   WORD(4),0(R15)
         BE    GT11
         LA    R15,6(,R15)
         B     GT9
GT10     LA    R0,3
         BR    R14
GT11     SR    R0,R0
         IC    R0,4(,R15)
         SR    R1,R1
         IC    R1,5(,R15)
         BR    R14
         LTORG
WORDS    DC    CL4'AND',AL1(6,0),CL4'OR',AL1(7,0),CL4'NOT',AL1(5,0)
         DC    CL4'EQ',AL1(4),X'80',CL4'NE',AL1(4),X'70'
         DC    CL4'GT',AL1(4),X'20',CL4'LT',AL1(4),X'40'
         DC    CL4'GE',AL1(4),X'B0',CL4'LE',AL1(4),X'D0'
         DC    CL4'NG',AL1(4),X'D0',CL4'NL',AL1(4),X'B0'
         DC    X'FF'
BLANKS   DC    CL28' '
WPL      DC    AL2(124),X'8000',CL120' ',X'0000',X'0020'
SAVE     DS    18F
STK      DS    CL256
JCTAD    DS    F
PREV     DS    F
MAXRC    DS    F
QN       DS    H
WLEN     DS    H
FRAN     DS    X
FAB      DS    X
OPM      DS    X
WORD     DS    CL28
P1       DS    CL8
P2       DS    CL8
P3       DS    CL8
KW       DS    CL8
Q1       DS    CL8
Q2       DS    CL8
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
         IEZJSCB
JCT      DSECT
         IEFAJCTB
SCT      DSECT
         IEFASCTB
         END
