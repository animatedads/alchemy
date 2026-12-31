*  IRXJCL: REXX in batch as z/OS has it.
*      //S1 EXEC PGM=IRXJCL,PARM='member arguments'
*      //SYSEXEC DD the library (or libraries) of the exec
*  The work is done by BREXX/370, which TK5 has in its link list
*  (Peter Jacob, Mike Grossmann; BREXX: Vasilis Vlachoudis). This
*  program finds the member in SYSEXEC, gives it to BREXX under the
*  ddname AOSRX and adds what BREXX wants and the JCL of z/OS does
*  not have: STDOUT and STDERR (SYSOUT), STDIN (DUMMY), RXLIB.
*  It ends with what the exec ends with; 20 when it cannot begin.
*  What SAY writes is under STDOUT, not under SYSTSPRT.
*  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 31 December 2026.
IRXJCL   CSECT
         SAVE  (14,12),,*
         LR    R12,R15
         USING IRXJCL,R12
         LR    R2,R1
         LA    R1,SAVEA
         ST    R13,4(,R1)
         ST    R1,8(,R13)
         LR    R13,R1
         L     R2,0(,R2)           the PARM
         LH    R3,0(,R2)
         LA    R2,2(,R2)
         LTR   R3,R3
         BNP   NONAME
SKIP     CLI   0(R2),C' '          blanks in front
         BNE   NAME
         LA    R2,1(,R2)
         BCT   R3,SKIP
         B     NONAME
NAME     LA    R4,MEMBER
         LA    R5,8
NAME1    CLI   0(R2),C' '
         BE    NAME2
         MVC   0(1,R4),0(R2)
         LA    R4,1(,R4)
         LA    R2,1(,R2)
         BCT   R3,*+8
         B     NAME2
         BCT   R5,NAME1
NAME2    OC    MEMBER,BLANKS       capitals
         LA    R4,MEMBER
         SR    R5,R5               how long the name is
NAME3    CLI   0(R4),C' '
         BE    NAME4
         LA    R4,1(,R4)
         LA    R5,1(,R5)
         CH    R5,=H'8'
         BL    NAME3
NAME4    STH   R5,TUMEM+4
         MVC   BTEXT(5),=C'AOSRX'  what BREXX gets: ddname, arguments
         LA    R6,5
         LTR   R3,R3
         BNP   ARGS9
         CH    R3,=H'90'
         BNH   *+8
         LA    R3,90
         MVI   BTEXT+5,C' '
         LR    R1,R3
         BCTR  R1,0
         EX    R1,ARGMVC
         LA    R6,6(R3,0)
ARGS9    STH   R6,BPARM
*  SYSEXEC among the DD statements of the step
         L     R4,540
         L     R4,12(,R4)
         LA    R4,24(,R4)
         SR    R0,R0
DD1      CLI   0(R4),0
         BE    NOEXEC
         CLC   4(8,R4),=CL8'SYSEXEC'
         BE    DD2
         IC    R0,0(,R4)
         AR    R4,R0
         B     DD1
DD2      ST    R4,TIOE
         OPEN  (EXDCB,(INPUT))
         TM    EXDCB+48,X'10'
         BZ    NOEXEC
         MVC   BLNAME,MEMBER
         BLDL  EXDCB,BLLIST
         LR    R7,R15
         SR    R5,R5
         IC    R5,BLNAME+11        in which library of SYSEXEC
         CLOSE (EXDCB)
         LTR   R7,R7
         BNZ   NOMEMBER
         L     R4,TIOE
         SR    R0,R0
         LTR   R5,R5
         BZ    DD4
DD3      IC    R0,0(,R4)
         AR    R4,R0
         BCT   R5,DD3
DD4      SR    R1,R1
         ICM   R1,7,12(R4)         its name and its volume
         MVC   DSN,16(R1)
         MVC   VOL,16+118(R1)
         SR    R1,R1               its device: a passed data set is
         ICM   R1,7,17(R4)         in no catalog
         MVC   UNIT,13(R1)
         LA    R4,DSN+43
         LA    R5,44
DD5      CLI   0(R4),C' '
         BNE   DD6
         BCTR  R4,0
         BCT   R5,DD5
DD6      STH   R5,TUDSN+4
         LA    R1,TUEXEC
         BAL   R10,ALLOC
         LTR   R15,R15
         BNZ   NOALLOC
*  what BREXX wants beside it, when the JCL has it not
         LA    R1,=CL8'STDOUT'
         BAL   R10,HASDD
         BE    W2
         MVC   TUDDS+6(8),=CL8'STDOUT'
         LA    R1,TUSYSO
         BAL   R10,ALLOC
W2       LA    R1,=CL8'STDERR'
         BAL   R10,HASDD
         BE    W3
         MVC   TUDDS+6(8),=CL8'STDERR'
         LA    R1,TUSYSO
         BAL   R10,ALLOC
W3       LA    R1,=CL8'STDIN'
         BAL   R10,HASDD
         BE    W4
         LA    R1,TUNULL
         BAL   R10,ALLOC
W4       LA    R1,=CL8'RXLIB'
         BAL   R10,HASDD
         BE    W5
         LA    R1,TURXL
         BAL   R10,ALLOC
W5       LA    R1,BPLIST
         LINK  EP=BREXX
         LR    R6,R15
         B     OUT
NONAME   WTO   'AOSR001I IRXJCL: THE PARM NAMES NO EXEC',ROUTCDE=11
         B     OUT20
NOEXEC   WTO   'AOSR002I IRXJCL: THERE IS NO DD STATEMENT SYSEXEC THAT X
               CAN BE READ',ROUTCDE=11
         B     OUT20
NOMEMBER MVC   WM3+8+22(8),MEMBER
WM3      WTO   'AOSR003I IRXJCL: EXEC ........ IS NOT IN SYSEXEC',     X
               ROUTCDE=11
         B     OUT20
NOALLOC  UNPK  WK(9),RB+4(5)
         TR    WK(8),HEXT
         MVC   WM4+8+42(8),WK
WM4      WTO   'AOSR004I IRXJCL: NO EXEC, ALLOCATION SAYS ........',   X
               ROUTCDE=11
OUT20    LA    R6,20
OUT      L     R13,4(,R13)
         LR    R15,R6
         RETURN (14,12),RC=(15)
ARGMVC   MVC   BTEXT+6(0),0(R2)
*  is there a DD statement of this name (R1)? Equal: yes
HASDD    L     R4,540
         L     R4,12(,R4)
         LA    R4,24(,R4)
         SR    R0,R0
HASDD1   CLI   0(R4),0
         BE    HASDDN
         CLC   4(8,R4),0(R1)
         BER   R10
         IC    R0,0(,R4)
         AR    R4,R0
         B     HASDD1
HASDDN   LTR   R10,R10             not equal
         BR    R10
*  allocate by the list of text units at R1. R15: 0 done
ALLOC    ST    R1,RBTU
         LA    R1,RBP
         SVC   99
         BR    R10
SAVEA    DS    18F
TIOE     DS    F
RBP      DC    X'80',AL3(RB)
RB       DC    AL1(20,1),H'0',H'0',H'0'
RBTU     DC    A(0),A(0),F'0'
TUEXEC   DC    A(TUDSN),A(TUMEM),A(TUSHR),A(TUVOL),A(TUUNIT)
         DC    X'80',AL3(TUDDX)
TUSYSO   DC    A(TUSOUT),A(TURECFM),A(TULRECL),A(TUBLK)
         DC    X'80',AL3(TUDDS)
TUNULL   DC    A(TUDUMMY),X'80',AL3(TUDDI)
TURXL    DC    A(TUDSR),A(TUSHR),X'80',AL3(TUDDR)
TUDSN    DC    X'0002',AL2(1),AL2(44)
DSN      DC    CL44' '
TUMEM    DC    X'0003',AL2(1),AL2(8)
MEMBER   DC    CL8' '
TUVOL    DC    X'0010',AL2(1),AL2(6)
VOL      DC    CL6' '
TUUNIT   DC    X'0015',AL2(1),AL2(3)
UNIT     DC    CL3' '
WK       DC    CL9' '
HEXT     DC    240X'00',C'0123456789ABCDEF'
TUSHR    DC    X'0004',AL2(1),AL2(1),X'08'
TUDDX    DC    X'0001',AL2(1),AL2(5),C'AOSRX'
TUDDS    DC    X'0001',AL2(1),AL2(8),CL8'STDOUT'
TUDDI    DC    X'0001',AL2(1),AL2(5),C'STDIN'
TUDDR    DC    X'0001',AL2(1),AL2(5),C'RXLIB'
TUSOUT   DC    X'0018',AL2(0)
TUDUMMY  DC    X'0024',AL2(0)
TURECFM  DC    X'0049',AL2(1),AL2(1),X'90'
TULRECL  DC    X'0042',AL2(1),AL2(2),AL2(140)
TUBLK    DC    X'0030',AL2(1),AL2(2),AL2(5600)
TUDSR    DC    X'0002',AL2(1),AL2(11),C'BREXX.RXLIB'
BLLIST   DC    H'1',H'12'
BLNAME   DC    CL8' ',XL4'00'
BPLIST   DC    X'80',AL3(BPARM)
BPARM    DC    H'0'
BTEXT    DC    CL100' '
BLANKS   DC    CL8' '
EXDCB    DCB   DDNAME=SYSEXEC,DSORG=PO,MACRF=R
         LTORG
R0       EQU   0
R1       EQU   1
R2       EQU   2
R3       EQU   3
R4       EQU   4
R5       EQU   5
R6       EQU   6
R7       EQU   7
R10      EQU   10
R12      EQU   12
R13      EQU   13
R15      EQU   15
         END   IRXJCL
