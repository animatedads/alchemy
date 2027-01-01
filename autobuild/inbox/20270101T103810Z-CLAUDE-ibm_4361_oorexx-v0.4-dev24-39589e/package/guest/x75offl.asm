X75OFFL  TITLE 'X''75'' CARRIED OUT BY MVS, WITH AN IBM 3172 OFFLOAD'
***********************************************************************
* PROGRAMS FOR HERCULES CALL TCP/IP WITH THE PRIVATE INSTRUCTION X'75'.
* A SYSTEM/370 DOES NOT HAVE IT: OPERATION EXCEPTION. THIS JOB PUTS A
* FIRST HANDLER IN FRONT OF THE PROGRAM INTERRUPTION HANDLER OF MVS.
* WHEN THE INTERRUPTION IS THAT INSTRUCTION, THE HANDLER SENDS THE
* REQUEST TO AN IBM 3172 WITH OFFLOAD, PUTS THE ANSWER INTO THE
* REGISTERS AND STORAGE OF THE PROGRAM, AND THE PROGRAM GOES ON.
* EVERYTHING ELSE GOES TO MVS AS IT WAS. NO PROGRAM IS CHANGED.
*   PARM=ON,7C0   PUT IT IN. 7C0 IS THE OFFLOAD, UNKNOWN TO MVS.
*   PARM=OFF      TAKE IT OUT
* AT EVERY IPL: COMMND75 IN SYS1.PARMLIB STARTS THE PROCEDURE X75OFFL.
* THE UNIT IS DRIVEN WITH SIO AND TIO, DISABLED: IT ANSWERS AT ONCE.
* ARCHITECTURE: TOM DYER. CODE: CLAUDE (OPUS 5.6), 27 DECEMBER 2026;
* ONE WAY TO THE CHANNEL IN PLACE OF THREE, 1 JANUARY 2027.
***********************************************************************
X75OFFL  CSECT
         STM   14,12,12(13)
         BALR  12,0
         USING *,12
         ST    13,SAVE+4
         LA    13,SAVE
         L     2,0(1)
         LH    3,0(2)              PARM
         LA    2,2(2)
         LTR   3,3
         BZ    USAGE
         TESTAUTH FCTN=1           AUTHORIZED ALREADY, WHEN STARTED?
         LTR   15,15
         BZ    ISAUTH
         SR    0,0                 AUTHORIZE: TK5'S OWN SVC
         LA    1,1
         SVC   244
ISAUTH   DS    0H
         MODESET KEY=ZERO,MODE=SUP
         L     4,X'D0'(0,0)        OUR PAGES, IF THIS WAS DONE BEFORE
         CLC   0(2,2),=C'ON'
         BE    ON
         CLC   0(3,2),=C'OFF'
         BE    OFF
USAGE    MODESET KEY=NZERO,MODE=PROB
         WTO   'X75OFFL  PARM IS ON,UNIT OR OFF'
         LA    15,8
         B     LEAVE
*
ON       LTR   4,4
         BNZ   ALREADY
         C     3,=F'6'
         BL    USAGE
         MVC   UNIT+1(3),3(2)      THREE HEXADECIMAL DIGITS
         TR    UNIT+1(3),HEX-193
         PACK  DOUBLE(3),UNIT(5)
         LH    5,DOUBLE
         GETMAIN RC,LV=8192,SP=245,BNDRY=PAGE
         LTR   15,15
         BNZ   NOROOM
         LR    6,1                 R6: TWO PAGES, FIXED
         LRA   7,0(6)              R7: WHERE THE FIRST REALLY IS
         BNZ   NOROOM
         LRA   8,2048(6)
         LA    9,2048(7)
         CR    8,9
         BNE   NOROOM
         LA    8,2048(6)
         LA    8,2048(8)
         LRA   8,0(8)              R8: AND THE SECOND
         BNZ   NOROOM
         ST    8,BUFFER
         STH   5,DEVICE
         MVC   OLDPSW(8),X'68'(0)
         ST    8,CCWS
         MVI   CCWS,X'01'
         ST    8,CCWS+8
         MVI   CCWS+8,X'02'
         LR    0,6
         LA    1,HANDLEND-HANDLER
         LA    2,HANDLER
         LR    3,1
         MVCL  0,2
         ST    6,X'D0'(0,0)
         ST    7,X'6C'(0,0)        FROM HERE ON IT IS THERE
         MODESET KEY=NZERO,MODE=PROB
         WTO   'X75OFFL  X''75'' GOES TO THE 3172 OFFLOAD NOW'
DONE     SR    15,15
LEAVE    L     13,SAVE+4
         L     14,12(13)
         LM    0,12,20(13)
         BR    14
ALREADY  MODESET KEY=NZERO,MODE=PROB
         WTO   'X75OFFL  IT IS ALREADY THERE'
         B     DONE
NOROOM   MODESET KEY=NZERO,MODE=PROB
         WTO   'X75OFFL  NO FIXED STORAGE'
         LA    15,12
         B     LEAVE
OFF      LTR   4,4
         BZ    NOTTHERE
         CLC   EYE-HANDLER(8,4),EYE
         BNE   NOTTHERE
         MVC   X'6C'(4,0),OLDPSW+4-HANDLER(4)
         XC    X'D0'(4,0),X'D0'(0)
         MODESET KEY=NZERO,MODE=PROB
         WTO   'X75OFFL  TAKEN OUT'
         B     DONE
NOTTHERE MODESET KEY=NZERO,MODE=PROB
         WTO   'X75OFFL  IT IS NOT THERE'
         B     DONE
SAVE     DC    18F'0'
DOUBLE   DC    D'0'
UNIT     DC    C'00000'            0, THREE DIGITS, ONE FOR THE PACK
HEX      DC    X'FAFBFCFDFEFF'
         DC    41X'00'
         DC    X'F0F1F2F3F4F5F6F7F8F9'
         LTORG
***********************************************************************
* THE HANDLER. IT RUNS LIKE THE ONE OF MVS: KEY 0, DISABLED, WITHOUT
* TRANSLATION. SO ADDRESSES OF THE PROGRAM GO THROUGH LRA.
* STORAGE 23C IS WHERE THE HANDLER OF MVS PUTS A REGISTER FIRST; UNTIL
* THEN IT IS FREE. STORAGE C8 (8) AND D0 (4) MVS 3.8 DOES NOT USE.
***********************************************************************
         DS    0D
         DROP  12
HANDLER  ST    12,X'23C'(0,0)
         BALR  12,0
         USING *,12
         STM   0,11,REGS
         MVC   REGS+48(4),X'23C'(0)
         STM   13,15,REGS+52
         CLI   X'8F'(0),1          OPERATION EXCEPTION
         BNE   TOMVS
         L     11,X'2C'(0,0)
         LA    11,0(11)
         S     11,FOUR             R11: THE INSTRUCTION
         LRA   10,0(11)
         BNZ   TOMVS
         CLI   0(10),X'75'
         BNE   TOMVS
         MVC   INSTR(2),0(10)
         LRA   10,2(11)
         BNZ   TOMVS
         MVC   INSTR+2(2),0(10)
         SR    9,9                 R9: ITS STORAGE OPERAND
         LH    8,INSTR+2
         N     8,DISPL
         IC    9,INSTR+2
         SRL   9,4
         LTR   9,9
         BZ    BASE0
         SLL   9,2
         L     9,REGS(9)
BASE0    AR    9,8
         LA    9,0(9)
         L     5,BUFFER            R5: THE BLOCK, A REAL ADDRESS
         CLI   REGS+15,0           REGISTER 3: 0 TO THE NETWORK
         BNE   ANSWER
***********************************************************************
* TO THE NETWORK: REGISTER 1 BYTES, FUNCTION AND VALUES IN 7, 8, 9
***********************************************************************
         L     7,REGS+4
         LTR   7,7
         BNM   LENGTH1
         SR    7,7
LENGTH1  C     7,MOST
         BNH   LENGTH2
         L     7,MOST
LENGTH2  MVI   HELD,0              THE BLOCK IS USED FOR SOMETHING NEW
         XC    0(32,5),0(5)
         MVC   4(4,5),X'224'(0)     OWNER: ADDRESS SPACE
         MVC   8(4,5),X'21C'(0)     TASK
         MVI   0(5),1
         MVC   16(12,5),REGS+28
         ST    7,28(5)
         LA    6,32(5)             TO THE BLOCK
         MVI   STORE,0
         BAL   14,COPY
         LA    7,32(7)
         BAL   14,EXCHANGE
         MVC   REGS+56(4),4(5)     REGISTER 14: WHICH CONVERSATION
         MVC   REGS+16(4),8(5)
         B     GOOD
***********************************************************************
* THE ANSWER. IT CAME BACK WITH THE REQUEST, SO IT IS STILL IN THE
* BLOCK WHEN NOBODY ELSE HAS BEEN HERE: NO SECOND WAY TO THE CHANNEL.
* OTHERWISE ASK FOR IT. IT STAYS IN THE BLOCK UNTIL THE NEXT REQUEST,
* SO AFTER A PAGE FAULT THE INSTRUCTION FINDS IT AGAIN. NOBODY SAYS
* THAT IT HAS BEEN TAKEN: THE CONTROLLER FORGETS OLD ANSWERS ITSELF.
***********************************************************************
ANSWER   CLI   HELD,1
         BNE   ASK
         CLC   4(4,5),REGS+56      THIS CONVERSATION?
         BE    GIVE
ASK      MVI   HELD,0
         XC    0(32,5),0(5)
         MVC   4(4,5),X'224'(0)     OWNER: ADDRESS SPACE
         MVC   8(4,5),X'21C'(0)     TASK
         MVI   0(5),2
         MVC   12(4,5),REGS+56
         LA    7,32
         BAL   14,EXCHANGE
GIVE     CLI   3(5),0
         BNE   UNKNOWN
         L     7,12(5)
         LA    6,32(5)
         MVI   STORE,1
         BAL   14,COPY
         MVC   REGS+4(4),12(5)
         MVC   REGS+16(4),8(5)
GOOD     XC    REGS+60(4),REGS+60
         MVC   REGS(4),FOUR
RESUME   LM    13,15,REGS+52
         LM    0,12,REGS
         LPSW  X'28'(0)
UNKNOWN  MVC   REGS+60(4),FOUR
         B     RESUME
***********************************************************************
* ONE REQUEST AND ITS ANSWER.  R7: BYTES OF THE REQUEST
***********************************************************************
EXCHANGE STH   7,CCWS+6
         LR    1,12
         LA    1,CCWS
         ST    1,X'48'(0,0)
         LH    1,DEVICE
         SIO   0(1)
         BC    1,TOMVS             NO SUCH UNIT: AS IF WE WERE NOT HERE
         BC    4,ENDED
WAITING  TIO   0(1)
         BC    2,WAITING
         BC    1,TOMVS
         BC    8,CHECKED
ENDED    TM    X'44'(0),X'B3'
         BNZ   TOMVS
CHECKED  MVI   HELD,1              AN ANSWER IS IN THE BLOCK
         BR    14
***********************************************************************
* COPY R7 BYTES BETWEEN R9, AN ADDRESS OF THE PROGRAM, AND R6, A REAL
* ONE. FIRST ALL PAGES ARE LOOKED AT. ONE THAT IS NOT THERE BECOMES THE
* PAGE FAULT OF THIS INSTRUCTION, AND MVS CARRIES IT OUT AGAIN LATER.
***********************************************************************
COPY     ST    14,COPYRET
         ST    7,COPYLEN
         LTR   7,7
         BZ    COPY9
         LR    2,9                 LOOK
         LR    3,9
         AR    3,7
         BCTR  3,0                 THE LAST BYTE
LOOK     LRA   10,0(2)
         BNZ   MISSING
         BAL   14,KEY
         N     2,BLOCK             THE NEXT 2 KB
         LA    2,2048(2)
         CR    2,3
         BNH   LOOK
         LR    2,9                 MOVE
MOVE     LRA   10,0(2)
         LA    4,2048
         LR    1,2
         N     1,INBLOCK
         SR    4,1                 LEFT IN THIS 2 KB
         CR    4,7
         BNH   MOVE1
         LR    4,7
MOVE1    AR    2,4
         SR    7,4
MOVE2    LA    1,256
         CR    1,4
         BNH   MOVE3
         LR    1,4
MOVE3    BCTR  1,0
         CLI   STORE,0
         BNE   MOVE4
         EX    1,FROMPGM
         B     MOVE5
MOVE4    EX    1,TOPGM
MOVE5    LA    1,1(1)
         AR    6,1
         AR    10,1
         SR    4,1
         BP    MOVE2
         LTR   7,7
         BP    MOVE
COPY9    L     7,COPYLEN
         L     14,COPYRET
         BR    14
FROMPGM  MVC   0(0,6),0(10)
TOPGM    MVC   0(0,10),0(6)
*  MAY THE PROGRAM DO THAT? R10: REAL ADDRESS
KEY      LR    1,10
         N     1,BLOCK
         SR    0,0
         ISK   0,1
         IC    4,X'29'(0,0)        KEY OF THE PROGRAM, IN THE LEFT HALF
         N     4,LEFTHALF
         BCR   8,14                KEY 0 MAY EVERYTHING
         LR    1,0
         N     1,LEFTHALF
         CR    1,4
         BCR   8,14
         CLI   STORE,0
         BNE   PROTECT
         N     0,FETCHBIT
         BCR   8,14
PROTECT  MVI   X'8F'(0),4          PROTECTION EXCEPTION
         B     TOMVS
MISSING  BC    1,TOOLONG
         BC    4,SEGMENT
         MVI   X'8F'(0),X'11'      PAGE TRANSLATION
         B     FAULT
SEGMENT  MVI   X'8F'(0),X'10'      SEGMENT TRANSLATION
         B     FAULT
TOOLONG  MVI   X'8F'(0),X'10'
FAULT    ST    2,X'90'(0,0)        THE ADDRESS THAT IS NOT THERE
         L     1,X'2C'(0,0)
         S     1,FOUR
         ST    1,X'2C'(0,0)        CARRY IT OUT AGAIN
*  TO THE HANDLER OF MVS, WITH EVERYTHING AS IT WAS
TOMVS    MVC   X'C8'(8,0),OLDPSW
         LM    13,15,REGS+52
         LM    0,12,REGS
         LPSW  X'C8'(0)
*
EYE      DC    CL8'X75OFFL'
OLDPSW   DC    2F'0'               THE NEW PSW MVS HAD
CCWS     CCW   X'01',0,X'60',32
         CCW   X'02',0,X'20',4096
REGS     DC    16F'0'
BUFFER   DC    F'0'
COPYRET  DC    F'0'
COPYLEN  DC    F'0'
FOUR     DC    F'4'
MOST     DC    F'4064'
DISPL    DC    X'00000FFF'
BLOCK    DC    X'00FFF800'
INBLOCK  DC    X'000007FF'
LEFTHALF DC    X'000000F0'
FETCHBIT DC    X'00000008'
DEVICE   DC    H'0'
INSTR    DC    XL4'0'
STORE    DC    X'00'
HELD     DC    X'00'               1: THE BLOCK HOLDS AN ANSWER
HANDLEND DS    0D
         END   X75OFFL
