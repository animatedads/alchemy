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
GDDMTEST CSECT
         STM   R14,R12,12(R13)
         LR    R12,R15
         USING GDDMTEST,R12
         LA    R11,SAVE
         ST    R11,8(R13)
         ST    R13,4(R11)
         LR    R13,R11
         OPEN  (TDCB,OUTPUT)
         SR    R1,R1
         L     R15,=V(FSINIT)
         BALR  R14,R15
         LTR   R15,R15
         BNZ   FAILED
         SR    R1,R1
         L     R15,=V(GSCLR)
         BALR  R14,R15
         LTR   R15,R15
         BNZ   FAILED
         LA    R1,PCOL
         L     R15,=V(GSCOL)
         BALR  R14,R15
         LTR   R15,R15
         BNZ   FAILED
         LA    R1,P100
         L     R15,=V(GSMOVE)
         BALR  R14,R15
         LTR   R15,R15
         BNZ   FAILED
         LA    R1,P900
         L     R15,=V(GSLINE)
         BALR  R14,R15
         LTR   R15,R15
         BNZ   FAILED
         LA    R1,P999
         L     R15,=V(GSLINE)
         BALR  R14,R15
         LTR   R15,R15
         BNZ   FAILED
         LA    R1,P099
         L     R15,=V(GSLINE)
         BALR  R14,R15
         LTR   R15,R15
         BNZ   FAILED
         LA    R1,P100
         L     R15,=V(GSLINE)
         BALR  R14,R15
         LTR   R15,R15
         BNZ   FAILED
         LA    R1,PSEG1
         L     R15,=V(GSSEG)
         BALR  R14,R15
         LTR   R15,R15
         BNZ   FAILED
         LA    R1,PCOL
         L     R15,=V(GSCOL)
         BALR  R14,R15
         LTR   R15,R15
         BNZ   FAILED
         LA    R1,P100
         L     R15,=V(GSMOVE)
         BALR  R14,R15
         LTR   R15,R15
         BNZ   FAILED
         LA    R1,P999
         L     R15,=V(GSLINE)
         BALR  R14,R15
         LTR   R15,R15
         BNZ   FAILED
         SR    R1,R1
         L     R15,=V(GSSEND)
         BALR  R14,R15
         LTR   R15,R15
         BNZ   FAILED
         LA    R1,PGDDM
         L     R15,=V(GDDM)
         BALR  R14,R15
         LTR   R15,R15
         BNZ   FAILED
         LA    R1,PTEXT
         L     R15,=V(GSCHAR)
         BALR  R14,R15
         LTR   R15,R15
         BNZ   FAILED

* v0.2: arc, fill, markers, and >256-byte picture (80 extra lines)
         LA    R1,PARC
         L     R15,=V(GSARC)
         BALR  R14,R15
         LTR   R15,R15
         BNZ   FAILED
         LA    R1,PFILL
         L     R15,=V(GSFILL)
         BALR  R14,R15
         LTR   R15,R15
         BNZ   FAILED
         LA    R1,PMARK
         L     R15,=V(GSMARK)
         BALR  R14,R15
         LTR   R15,R15
         BNZ   FAILED
         LA    R1,PMARK2
         L     R15,=V(GSMARK)
         BALR  R14,R15
         LTR   R15,R15
         BNZ   FAILED
         LA    R6,80
BIGLOOP  LA    R1,P100
         L     R15,=V(GSMOVE)
         BALR  R14,R15
         LTR   R15,R15
         BNZ   FAILED
         LA    R1,P999
         L     R15,=V(GSLINE)
         BALR  R14,R15
         LTR   R15,R15
         BNZ   FAILED
         BCT   R6,BIGLOOP
         SR    R1,R1
         L     R15,=V(GSWAIT)
         BALR  R14,R15
         LTR   R15,R15
         BNZ   FAILED
         SR    R1,R1
         L     R15,=V(FSTERM)
         BALR  R14,R15
         LTR   R15,R15
         BNZ   FAILED
         PUT   TDCB,OKLINE
         CLOSE (TDCB)
         SR    R15,R15
         B     EXIT
FAILED   DS    0H
         PUT   TDCB,FAILLINE
         CLOSE (TDCB)
         LA    R15,8
EXIT     L     R13,4(R13)
         L     R14,12(R13)
         LM    R0,R12,20(R13)
         BR    R14
SAVE     DS    18F
PCOL     DC    A(COL2)
PSEG1    DC    A(SEG1)
SEG1     DC    F'1'
PGDDM    DC    A(CODE6),A(COL4)
CODE6    DC    F'6'
COL4     DC    F'4'
COL2     DC    F'2'
P100     DC    A(X100),A(Y100)
P900     DC    A(X900),A(Y100)
P999     DC    A(X900),A(Y900)
P099     DC    A(X100),A(Y900)
X100     DC    F'100'
Y100     DC    F'100'
X900     DC    F'900'
Y900     DC    F'900'
PARC     DC    A(AX),A(AY),A(ARAD)
AX       DC    F'500'
AY       DC    F'500'
ARAD     DC    F'300'
PFILL    DC    A(FX1),A(FY1),A(FX2),A(FY2)
FX1      DC    F'150'
FY1      DC    F'150'
FX2      DC    F'350'
FY2      DC    F'250'
PMARK    DC    A(MX),A(MY),A(MT0)
MX       DC    F'700'
MY       DC    F'700'
MT0      DC    F'0'
PMARK2   DC    A(MX2),A(MY2),A(MT2)
MX2      DC    F'300'
MY2      DC    F'750'
MT2      DC    F'2'
PTEXT    DC    A(TX),A(TY),A(TN),A(TEXT)
TX       DC    F'200'
TY       DC    F'500'
TN       DC    F'16'
TEXT     DC    C'GDDM ON TK5 LIVE'
OKLINE   DC    CL133' GDDMTEST ALL CALLS RC=0'
FAILLINE DC    CL133' GDDMTEST CALL FAILED'
TDCB     DCB   DDNAME=SYSOUT,DSORG=PS,MACRF=PM,RECFM=FBA,              X
               LRECL=133,BLKSIZE=133
         LTORG
         END   GDDMTEST
