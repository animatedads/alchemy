*  AOSSAYS: commands of TSO on z/OS that MVS 3.8j does not have.
*  Each of its names (ALTLIB, LISTDSD, NETSTAT ..) says in one line
*  that it is not here and what does that work on this system, in
*  place of COMMAND NOT FOUND. It ends with 12: nothing was done.
*  Architecture: Tom Dyer. Code: Claude (Fable 5.2).
AOSSAYS  CSECT
         STM   R14,R12,12(R13)
         LR    R12,R15
         USING AOSSAYS,R12
         LR    R10,R1
         ST    R13,SAVE+4
         LA    R13,SAVE
         L     R2,0(,R10)          the command as it was typed
         MVC   NAME,=CL8' '
         LA    R3,4(,R2)
         LA    R4,NAME
         LA    R5,8
         LA    R6,60
NAME0    CLI   0(R3),C' '          blanks in front
         BNE   NAME1
         LA    R3,1(,R3)
         BCT   R6,NAME0
NAME1    CLI   0(R3),C' '
         BE    NAME2
         MVC   0(1,R4),0(R3)
         OI    0(R4),X'40'
         LA    R3,1(,R3)
         LA    R4,1(,R4)
         BCT   R5,NAME1
NAME2    LA    R6,TABLE
LOOK     CLI   0(R6),X'FF'
         BE    FOUND               the last line fits every name
         CLC   0(8,R6),NAME
         BE    FOUND
         LA    R6,12(,R6)
         B     LOOK
FOUND    MVC   FW,8(R6)
         L     R6,FW
         MVC   LINE+4(L'TEXT),0(R6)
         MVC   LINE+13(8),NAME
         L     R3,4(,R10)
         L     R4,12(,R10)
         XC    ECB,ECB
         PUTLINE PARM=PTPB,UPT=(R3),ECT=(R4),ECB=ECB,                  X
               OUTPUT=(LINE,TERM,SINGLE,DATA),MF=(E,IOPL)
         L     R13,SAVE+4
         L     R14,12(,R13)
         LM    R0,R12,20(R13)
         LA    R15,12
         BR    R14
TABLE    DC    CL8'ALTLIB',AL4(TLIB),CL8'TSOLIB',AL4(TPGM)
         DC    CL8'PRINTDS',AL4(TPRT),CL8'ISRDDN',AL4(TDDN)
         DC    CL8'NETSTAT',AL4(TNET),CL8'PING',AL4(TNET)
         DC    CL8'OMVS',AL4(TOMVS)
         DC    X'FF',XL7'00',AL4(TRACF)
TEXT     DS    0CL100
TLIB     DC    CL100'AOSA010I          IS NOT HERE: CLISTS COME FROM THX
               E DD SYSPROC, LISTALC STATUS SHOWS IT'
TPGM     DC    CL100'AOSA010I          IS NOT HERE: PROGRAMS COME FROM X
               STEPLIB AND THE LINK LIST'
TPRT     DC    CL100'AOSA010I          IS NOT HERE: PRINTOFF PRINTS A DX
               ATA SET OR A MEMBER'
TDDN     DC    CL100'AOSA010I          IS NOT HERE: LISTALC STATUS SHOWX
               S WHAT IS ALLOCATED'
TNET     DC    CL100'AOSA010I          IS NOT HERE: TCP/IP IS DONE BY TX
               HE IBM 3172 OF THIS MACHINE, NOT BY MVS'
TOMVS    DC    CL100'AOSA010I          IS NOT HERE: THIS SYSTEM HAS NO X
               UNIX SERVICES'
TRACF    DC    CL100'AOSA010I          IS NOT HERE: THIS SYSTEM HAS RAKX
               F, ITS USERS AND PROFILES ARE IN SYS1.SECURE.CNTL'
LINE     DC    H'104',H'0',CL100' '
NAME     DS    CL8
SAVE     DS    18F
FW       DS    F
ECB      DS    F
IOPL     DS    4F
PTPB     PUTLINE MF=L
         LTORG
R0       EQU   0
R1       EQU   1
R2       EQU   2
R3       EQU   3
R4       EQU   4
R5       EQU   5
R6       EQU   6
R10      EQU   10
R12      EQU   12
R13      EQU   13
R14      EQU   14
R15      EQU   15
         END
