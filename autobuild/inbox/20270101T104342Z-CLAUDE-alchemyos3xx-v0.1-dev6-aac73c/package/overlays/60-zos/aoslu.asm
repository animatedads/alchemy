*  LISTUSER (LU) with no operand, as on z/OS: who am I. It shows
*  what the session itself knows of its user: the name, the group,
*  the attributes and the day of the logon, from the security block
*  that RAKF made at logon (measured on the running system: the name
*  at X'15', the group at X'1E', the attributes at X'26', the day at
*  X'28'). A LISTUSER with an operand goes unchanged to the LISTUSER
*  of RAKF, which is kept as SYS2.CMDLIB(AOSLU).
*  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 31 December 2026.
LISTUSER CSECT
         STM   R14,R12,12(R13)
         LR    R12,R15
         USING LISTUSER,R12
         LR    R10,R1
         ST    R13,SAVE+4
         LA    R13,SAVE
         L     R2,0(,R10)          the command as it was typed
         LH    R6,0(,R2)
         LA    R6,0(R6,R2)         where it ends
         LA    R5,4(,R2)           over blanks, the name, blanks
BLANK0   CR    R5,R6
         BNL   OWN
         CLI   0(R5),C' '
         BNE   CNAME
         LA    R5,1(,R5)
         B     BLANK0
CNAME    CR    R5,R6
         BNL   OWN
         CLI   0(R5),C' '
         BE    BLANK1
         LA    R5,1(,R5)
         B     CNAME
BLANK1   CR    R5,R6
         BNL   OWN
         CLI   0(R5),C' '
         BNE   PASS                an operand: RAKF answers
         LA    R5,1(,R5)
         B     BLANK1
OWN      L     R4,X'224'           this address space
         L     R4,X'6C'(,R4)
         L     R4,X'C8'(,R4)       its security block
         LTR   R4,R4
         BZ    NONE
         CLC   0(4,R4),=C'ACEE'
         BNE   NONE
         MVC   LINE+4(80),BLANKS
         MVC   LINE+4(5),=C'USER='
         MVC   LINE+9(8),X'15'(R4)
         MVC   LINE+19(14),=C'DEFAULT-GROUP='
         MVC   LINE+33(8),X'1E'(R4)
         BAL   R9,SAY
         MVC   LINE+4(80),BLANKS
         MVC   LINE+5(11),=C'ATTRIBUTES='
         LA    R5,LINE+16
         TM    X'26'(R4),X'80'
         BZ    A2
         MVC   0(8,R5),=C'SPECIAL '
         LA    R5,8(,R5)
A2       TM    X'26'(R4),X'20'
         BZ    A3
         MVC   0(11,R5),=C'OPERATIONS '
         LA    R5,11(,R5)
A3       TM    X'26'(R4),X'10'
         BZ    A4
         MVC   0(8,R5),=C'AUDITOR '
         LA    R5,8(,R5)
A4       LA    R1,LINE+16
         CR    R5,R1
         BNE   *+10
         MVC   0(4,R5),=C'NONE'
         BAL   R9,SAY
         MVC   LINE+4(80),BLANKS
         MVC   LINE+5(12),=C'LAST-ACCESS='
         UNPK  DAY(5),X'29'(3,R4)  yyddd
         OI    DAY+4,X'F0'
         MVC   LINE+17(2),DAY
         MVI   LINE+19,C'.'
         MVC   LINE+20(3),DAY+2
         BAL   R9,SAY
         MVC   LINE+4(80),BLANKS
         MVC   LINE+5(6),=C'GROUP='
         MVC   LINE+11(8),X'1E'(R4)
         BAL   R9,SAY
         MVC   LINE+4(80),MORE
         BAL   R9,SAY
         SR    R7,R7
         B     OUT
NONE     MVC   LINE+4(80),NOACEE
         BAL   R9,SAY
         LA    R7,8
         B     OUT
PASS     LR    R1,R10
         LINK  EP=AOSLU
         LR    R7,R15
OUT      L     R13,SAVE+4
         L     R14,12(,R13)
         LR    R15,R7
         LM    R0,R12,20(R13)
         BR    R14
SAY      L     R2,4(,R10)
         L     R3,12(,R10)
         XC    ECB,ECB
         PUTLINE PARM=PTPB,UPT=(R2),ECT=(R3),ECB=ECB,                  X
               OUTPUT=(LINE,TERM,SINGLE,DATA),MF=(E,IOPL)
         BR    R9
SAVE     DS    18F
ECB      DS    F
IOPL     DS    4F
DAY      DS    CL5,C
LINE     DC    H'84',H'0',CL80' '
BLANKS   DC    CL80' '
MORE     DC    CL80' AOSA012I THIS IS WHAT THE SESSION KNOWS. THE REST X
               IS WITH RAKF: LISTUSER name'
NOACEE   DC    CL80'AOSA013I THIS SESSION HAS NO USER OF RAKF'
PTPB     PUTLINE MF=L
         LTORG
R0       EQU   0
R1       EQU   1
R2       EQU   2
R3       EQU   3
R4       EQU   4
R5       EQU   5
R6       EQU   6
R7       EQU   7
R9       EQU   9
R10      EQU   10
R12      EQU   12
R13      EQU   13
R14      EQU   14
R15      EQU   15
         END   LISTUSER
