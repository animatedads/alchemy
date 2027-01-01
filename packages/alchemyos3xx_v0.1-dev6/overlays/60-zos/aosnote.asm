*  AOSNOTE: a step that says why it cannot do what was asked, and
*  ends with 12. The procedures of compilers that z/OS has and this
*  system has not (IGYWCLG, Enterprise COBOL) run it, so that a job
*  made for z/OS ends with a line that says what to use here, and
*  not with PROCEDURE NOT FOUND. The line is the PARM.
*  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 31 December 2026.
AOSNOTE  CSECT
         SAVE  (14,12),,*
         LR    R12,R15
         USING AOSNOTE,R12
         L     R2,0(,R1)
         LH    R3,0(,R2)
         LTR   R3,R3
         BNP   OUT
         CH    R3,=H'100'
         BNH   *+8
         LA    R3,100
         BCTR  R3,0
         EX    R3,MOVE
         WTO   MF=(E,LINE)
OUT      RETURN (14,12),RC=12
MOVE     MVC   LINE+13(0),2(R2)
LINE     DC    AL2(113),X'8000',C'AOSN001I ',CL100' ',X'0000',X'0020'
         LTORG
R1       EQU   1
R2       EQU   2
R3       EQU   3
R12      EQU   12
R15      EQU   15
         END   AOSNOTE
