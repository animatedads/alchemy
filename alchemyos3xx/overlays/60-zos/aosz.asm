*  AOSZ: the displays an operator of z/OS types, answered on MVS 3.8j
*  with what this system really has: D IPLINFO, D SYMBOLS, D PARMLIB,
*  D PROG,APF, D PROG,LNKLST, D SMF, D XCF, D GRS.
*  For what MVS 3.8j does not have
*  (SMS, WLM, OMVS, TCPIP, IOS, LOGGER) it says so in one line, in
*  place of IEE305I COMMAND INVALID.
*  A routine of 300 bytes in common storage is called for every
*  command (subsystem AOZH, function 10). It changes nothing: a
*  display in its list is handed to this task as F AOSZ,text, with
*  the console that asked, and MVS is told the command is done.
*  P AOSZ takes the routine out again.
*  Architecture: Tom Dyer. Code: Claude (Fable 5.2).
AOSZ     CSECT
         STM   R14,R12,12(R13)
         LR    R12,R15
         USING AOSZ,R12,R11
         LA    R11,4095(R12)
         LA    R11,1(R11)
         ST    R13,SAVE+4
         LA    R13,SAVE
         EXTRACT COMMAD,'S',FIELDS=(COMM)
         MODESET KEY=ZERO,MODE=SUP
         L     R7,COMMAD
         L     R8,4(R7)
         LTR   R8,R8
         BZ    NOCIB
         QEDIT ORIGIN=4(R7),BLOCK=(R8)
NOCIB    QEDIT ORIGIN=4(R7),CIBCTR=5
         ENQ   (QNAME,RNAME,E,4,SYSTEM),RET=USE
         LTR   R15,R15
         BZ    ALONE
         WTO   'AOSZ003I AOSZ IS THERE ALREADY'
         B     LEAVE
ALONE    BAL   R10,HOOK
         WTO   'AOSZ001I DISPLAYS OF Z/OS ARE ANSWERED HERE NOW'
LOOP     L     R7,COMMAD
         L     R1,0(R7)
         WAIT  ECB=(R1)
NEXTCIB  L     R7,COMMAD
         L     R8,4(R7)
         LTR   R8,R8
         BZ    LOOP
         CLI   CIBVERB-CIB(R8),CIBSTOP
         BE    STOP
         CLI   CIBVERB-CIB(R8),CIBMODFY
         BNE   FREECIB
         MVC   CONID,CIBCONID-CIB(R8)
         MVC   CMD,BLANKS
         LH    R3,CIBDATLN-CIB(R8)
         LTR   R3,R3
         BNP   FREECIB
         CH    R3,=H'100'
         BNH   *+8
         LA    R3,100
         BCTR  R3,0
         EX    R3,CMDM
         OC    CMD,BLANKS
         ST    R8,CIBAD
         BAL   R10,ANSWER
         L     R8,CIBAD
FREECIB  L     R7,COMMAD
         QEDIT ORIGIN=4(R7),BLOCK=(R8)
         B     NEXTCIB
CMDM     MVC   CMD(0),CIBDATA-CIB(R8)
STOP     QEDIT ORIGIN=4(R7),BLOCK=(R8)
         L     R4,SSCTAD
         XC    16(4,R4),16(R4)     the subsystems are not there
         L     R4,SSCTAD2
         XC    16(4,R4),16(R4)
         WTO   'AOSZ002I DISPLAYS OF Z/OS ARE NOT ANSWERED ANY MORE'
LEAVE    MODESET KEY=NZERO,MODE=PROB
         L     R13,SAVE+4
         LM    R14,R12,12(R13)
         SR    R15,R15
         BR    R14
*  the routine goes into common storage, behind a subsystem of ours
HOOK     L     R2,16
         L     R2,CVTJESCT-CVT(,R2)
         L     R3,24(,R2)          the first subsystem
         ST    R3,FIRSTS
         SR    R4,R4
         SR    R9,R9
HOOK1    CLC   8(4,R3),=C'AOZH'
         BNE   *+6
         LR    R4,R3               from an earlier start
         CLC   8(4,R3),=C'AOZJ'
         BNE   *+6
         LR    R9,R3
         LR    R5,R3
         L     R3,4(,R3)
         LTR   R3,R3
         BNZ   HOOK1
         GETMAIN RU,LV=296+HOOKLEN+292+CAPROOM,SP=241
         LR    R6,R1
         LR    R0,R6
         L     R1,=A(296+HOOKLEN+292+CAPROOM)
         SR    R15,R15
         MVCL  R0,R14              zeros
         LA    R0,296(,R6)
         L     R1,=A(HOOKLEN)
         LA    R14,HOOKR
         LR    R15,R1
         MVCL  R0,R14
         MVC   26(2,R6),=H'2'      two functions:
         MVI   28+9(R6),1          function 10, commands
         MVI   28+8(R6),2          function 9, messages: behind JES2,
         LA    R0,296(,R6)         which has put the job to the line
         ST    R0,284(,R6)
         L     R0,=A(296+HOOKW-HOOKR)
         AR    R0,R6
         ST    R0,288(,R6)
         L     R8,=A(296+HOOKLEN)  the second subsystem, for JES2
         AR    R8,R6
         MVC   26(2,R8),=H'1'
         MVI   28+9(R8),1
         LA    R0,296+HOOKJ-HOOKR(,R6)
         ST    R0,284(,R8)
         LA    R0,292(,R8)         behind it: the answers of JES2 that
         L     R1,=A(296+CAPA-HOOKR)   are caught for AOSZ
         AR    R1,R6
         ST    R0,0(,R1)
         LA    R1,24(,R6)          the vector tables
         LA    R2,24(,R8)
         LTR   R4,R4
         BZ    HOOK3
         L     R3,20(,R4)
         L     R14,=A(296+IPLT-HOOKR)
         LA    R15,0(R14,R3)
         AR    R14,R6
         MVC   0(8,R14),0(R15)     when this IPL began
         ST    R6,20(,R4)
         ST    R1,16(,R4)
         LTR   R9,R9
         BZ    HOOK4
         ST    R2,16(,R9)
         B     HOOK5
HOOK3    TIME  DEC
         L     R14,=A(296+IPLT-HOOKR)
         AR    R14,R6
         ST    R0,0(,R14)
         ST    R1,4(,R14)
         LR    R4,R6
         MVC   0(4,R4),=C'SSCT'
         MVC   8(4,R4),=C'AOZH'
         LA    R1,24(,R6)
         ST    R1,16(,R4)
         ST    R6,20(,R4)
         ST    R4,4(,R5)           the last in the chain
HOOK4    LR    R9,R8               and one at the head: it sees a
         MVC   0(4,R9),=C'SSCT'    command before JES2 does
         MVC   8(4,R9),=C'AOZJ'
         LA    R2,24(,R8)
         ST    R2,16(,R9)
         L     R3,FIRSTS           it becomes the first of all
         ST    R3,4(,R9)
         L     R2,16
         L     R2,CVTJESCT-CVT(,R2)
         ST    R9,24(,R2)
HOOK5    ST    R4,SSCTAD
         ST    R9,SSCTAD2
         ST    R6,BLOCKAD
         BR    R10
*
ANSWER   LA    R8,CMD              the operand behind D or DISPLAY
ANS1     CLI   0(R8),C' '
         BE    ANS2
         LA    R8,1(,R8)
         B     ANS1
ANS2     LA    R8,1(,R8)
         LA    R1,ATAB
ANS3     CLI   0(R1),X'FF'
         BE    ANSNOT
         SR    R2,R2
         IC    R2,0(,R1)
         EX    R2,ANSC
         BE    ANS4
         LA    R1,16(,R1)
         B     ANS3
ANSC     CLC   0(0,R8),4(R1)
ANS4     L     R15,12(,R1)
         BR    R15
ANSNOT   MVC   LBUF(L'M011),M011
         MVC   LBUF+L'M011(40),0(R8)
         B     OUT
*  one line from LBUF to the console that asked
OUT      LA    R1,LBUF+L'LBUF-1
OUT1     CLI   0(R1),C' '
         BNE   OUT2
         BCTR  R1,0
         B     OUT1
OUT2     LA    R0,LBUF-1
         SR    R1,R0               its length
         LA    R15,4(,R1)
         STH   R15,WPL
         XC    WPL+2(2),WPL+2
         BCTR  R1,0
         EX    R1,OUTM
         SR    R0,R0
         CLI   CONID,0
         BE    OUT3
         MVI   WPL+2,X'60'         to that console, as an answer
         IC    R0,CONID
OUT3     LA    R1,WPL
         SVC   35
         MVC   LBUF,BLANKS
         BR    R10
OUTM     MVC   WPL+4(0),LBUF
*  the first line: number, time, title (R1: 8 and 24 characters)
HEAD     MVC   LBUF(8),0(R1)
         MVC   LBUF+18(24),8(R1)
         TIME  DEC
         ST    R0,FW
         LA    R1,LBUF+9
         B     CLOCK
CLOCK    UNPK  DW(7),FW(4)         hhmmss at R1 as hh.mm.ss
         MVC   0(2,R1),DW
         MVI   2(R1),C'.'
         MVC   3(2,R1),DW+2
         MVI   5(R1),C'.'
         MVC   6(2,R1),DW+4
         BR    R14
*
IPLINFO  ST    R10,BACK
         LA    R1,H254
         BAL   R14,HEAD
         BAL   R10,OUT
         L     R6,BLOCKAD
         A     R6,=A(296+IPLT-HOOKR-288)
         MVC   LBUF(L'I1),I1
         MVC   FW,288(R6)
         LA    R1,LBUF+17
         BAL   R14,CLOCK
         UNPK  Z5,293(3,R6)        yyddd
         OI    Z5+4,X'F0'
         PACK  DW,Z5(2)
         CVB   R2,DW
         PACK  DW,Z5+2(3)
         CVB   R3,DW
         LA    R4,1
         LA    R5,MDAYS
IPL1     SR    R1,R1
         IC    R1,0(,R5)
         CH    R4,=H'2'
         BNE   IPL2
         LR    R0,R2
         N     R0,=F'3'
         BNZ   IPL2
         LA    R1,1(,R1)           29 days
IPL2     CR    R3,R1
         BNH   IPL3
         SR    R3,R1
         LA    R4,1(,R4)
         LA    R5,1(,R5)
         CH    R4,=H'12'
         BL    IPL1
IPL3     CVD   R4,DW
         OI    DW+7,X'0F'
         UNPK  LBUF+29(2),DW
         CVD   R3,DW
         OI    DW+7,X'0F'
         UNPK  LBUF+32(2),DW
         MVC   LBUF+35(2),=C'20'
         CLC   Z5(2),=C'70'
         BL    *+10
         MVC   LBUF+35(2),=C'19'
         MVC   LBUF+37(2),Z5
         BAL   R10,OUT
         MVC   LBUF(L'I2),I2
         BAL   R10,OUT
         MVC   LBUF(L'I3),I3
         BAL   R10,OUT
         MVC   LBUF(I4L),I4
         L     R2,16
         L     R2,CVTSYSAD-CVT(,R2)
         MVC   LBUF+23(3),13(R2)
         MVC   LBUF+37(3),13(R2)
         MVC   LBUF+49(6),28(R2)
         BAL   R10,OUT
         L     R10,BACK
         BR    R10
*
SYMBOLS  ST    R10,BACK
         MVC   LBUF(L'S0),S0
         BAL   R10,OUT
         BAL   R14,WHO
         MVC   LBUF(L'S1),S1
         MVC   LBUF+30(2),SYSN+2
         MVI   LBUF+32,C'"'
         BAL   R10,OUT
         MVC   LBUF(L'S2),S2
         MVC   LBUF+30(4),SYSN
         LA    R1,LBUF+30
         BAL   R14,QUOTE
         BAL   R10,OUT
         MVC   LBUF(L'S3),S3
         MVC   LBUF+30(8),PLEXN
         LA    R1,LBUF+30
         BAL   R14,QUOTE
         BAL   R10,OUT
         MVC   LBUF(L'S4),S4
         L     R2,16
         L     R2,CVTSYSAD-CVT(,R2)
         MVC   LBUF+30(6),28(R2)
         LA    R1,LBUF+30
         BAL   R14,QUOTE
         BAL   R10,OUT
         L     R10,BACK
         BR    R10
QUOTE    CLI   0(R1),C' '          the closing mark behind the word
         BE    QUOTE1
         LA    R1,1(,R1)
         B     QUOTE
QUOTE1   MVI   0(R1),C'"'
         BR    R14
*  who am I, and is this machine in a sysplex
WHO      L     R2,16
         L     R2,CVTSMCA-CVT(,R2)
         MVC   SYSN,SMCASID-SMCABASE(R2)
         MVC   PLEXN,=CL8'LOCAL'
         XC    MASK,MASK
         ST    R14,WHOR14
         ESTAE WHOX,CT             another machine has no such order
         XC    BLOCK(48),BLOCK
         MVC   BLOCK(8),=CL8'SYSPLEX'
         LA    R1,BLOCK
         DC    X'8310',S(X'C01')   who is there
         BC    1,WHO1
         MVC   PLEXN,=CL8'AOSPLEX'
         MVC   MASK,BLOCK+28
WHO1     ESTAE 0
         L     R14,WHOR14
         BR    R14
         DROP  R12,R11
WHOX     LA    R2,12               the order is not known: go on
         USING WHOX,R15
         USING SDWA,R1
         CR    R0,R2
         BE    WHOXN
         L     R3,WHOA
         SETRP RC=4,RETADDR=(R3),RETREGS=YES,FRESDWA=YES
         BR    R14
WHOXN    SR    R15,R15
         BR    R14
WHOA     DC    A(WHO1)
         DROP  R15,R1
         USING AOSZ,R12,R11
*
PARMLIB  ST    R10,BACK
         LA    R1,H251
         BAL   R14,HEAD
         BAL   R10,OUT
         MVC   LBUF(L'P1),P1
         BAL   R10,OUT
         MVC   LBUF(L'P2),P2
         BAL   R10,OUT
         MVC   LBUF(L'P3),P3
         BAL   R10,OUT
         MVC   LBUF(L'P4),P4
         MVC   CAMDSN,=CL44'SYS1.PARMLIB'
         LOCATE CAMLOC
         LTR   R15,R15
         BNZ   *+10
         MVC   LBUF+15(6),CAMAREA+6
         BAL   R10,OUT
         L     R10,BACK
         BR    R10
*
PROG     ST    R10,BACK
         CLC   0(8,R8),=C'PROG,APF'
         BNE   PROGL
         LA    R1,H450
         BAL   R14,HEAD
         BAL   R10,OUT
         MVC   LBUF(L'A1),A1
         BAL   R10,OUT
         MVC   LBUF(L'A2),A2
         BAL   R10,OUT
         L     R2,16
         L     R2,CVTAUTHL-CVT(,R2)
         LH    R3,0(,R2)           how many
         LA    R2,2(,R2)
         LA    R4,1
PROG1    LTR   R3,R3
         BNP   PROG9
         CVD   R4,DW
         MVC   LBUF(6),=X'402020202120'
         ED    LBUF(6),DW+5
         MVC   LBUF+7(6),1(R2)
         SR    R1,R1
         IC    R1,0(,R2)
         SH    R1,=H'7'
         BM    PROG2
         EX    R1,PROGM
PROG2    BAL   R10,OUT
         SR    R1,R1
         IC    R1,0(,R2)
         LA    R2,1(R1,R2)
         LA    R4,1(,R4)
         BCT   R3,PROG1
PROG9    L     R10,BACK
         BR    R10
PROGM    MVC   LBUF+14(0),7(R2)
PROGL    CLC   0(11,R8),=C'PROG,LNKLST'
         BE    PROGL1
         L     R10,BACK
         B     ANSNOT
PROGL1   OPEN  (PDCB,INPUT)        the member that made the link list
         TM    PDCB+48,X'10'
         BZ    PROGN
         FIND  PDCB,LNKNAME,D
         LTR   R15,R15
         BNZ   PROGC
         LA    R1,H470
         BAL   R14,HEAD
         BAL   R10,OUT
         MVC   LBUF(L'L1),L1
         BAL   R10,OUT
         MVC   LBUF(L'L2),L2
         BAL   R10,OUT
         LH    R0,PDCB+62
         ST    R0,PBUFL
         GETMAIN R,LV=(0)
         ST    R1,PBUF
         LA    R4,1
         MVI   ENDED,0
PROGR    L     R6,PBUF
         READ  PDECB,SF,PDCB,(R6),'S'
         CHECK PDECB
         LH    R5,PDCB+62
         L     R1,PDECB+16
         SH    R5,14(,R1)          so many bytes came
PROGR1   CH    R5,=H'80'
         BL    PROGR
         CLI   ENDED,0
         BNE   PROGR2
         BAL   R9,CARD
PROGR2   LA    R6,80(,R6)
         SH    R5,=H'80'
         B     PROGR1
PEOD     L     R0,PBUFL
         L     R1,PBUF
         FREEMAIN R,LV=(0),A=(1)
PROGC    CLOSE (PDCB)
         B     PROG9
PROGN    MVC   LBUF(M012L),M012
         BAL   R10,OUT
         B     PROG9
*  the names on one card: name, or name(volume), commas between
CARD     LR    R7,R6
         LA    R3,71(,R6)
CARD1    CR    R7,R3
         BNLR  R9
         CLI   0(R7),C' '
         BE    CARDS
         CLI   0(R7),C','
         BE    CARDS
         LR    R2,R7
CARD2    CR    R7,R3
         BNL   CARD3
         CLI   0(R7),C' '
         BE    CARD3
         CLI   0(R7),C','
         BE    CARD3
         CLI   0(R7),C'('
         BE    CARD3
         LA    R7,1(,R7)
         B     CARD2
CARD3    LR    R1,R7
         SR    R1,R2
         MVC   CAMDSN,BLANKS
         BCTR  R1,0
         EX    R1,CARDM
         MVC   VOL6,BLANKS
         CLI   0(R7),C'('
         BNE   CARD5
         LA    R7,1(,R7)
         LA    R1,VOL6
CARD4    CLI   0(R7),C')'
         BE    CARD4A
         MVC   0(1,R1),0(R7)
         LA    R1,1(,R1)
         LA    R7,1(,R7)
         CR    R7,R3
         BL    CARD4
CARD4A   LA    R7,1(,R7)
         B     CARD6
CARD5    LOCATE CAMLOC
         LTR   R15,R15
         BNZ   CARD6
         MVC   VOL6,CAMAREA+6
CARD6    CVD   R4,DW
         MVC   LBUF(6),=X'402020202120'
         ED    LBUF(6),DW+5
         MVI   LBUF+9,C'A'
         MVC   LBUF+12(6),VOL6
         MVC   LBUF+19(44),CAMDSN
         BAL   R10,OUT
         LA    R4,1(,R4)
         CLI   0(R7),C','
         BE    CARD1
         MVI   ENDED,1             no comma: that was the last
         BR    R9
CARDS    LA    R7,1(,R7)
         B     CARD1
CARDM    MVC   CAMDSN(0),0(R2)
*
SMF      ST    R10,BACK
         LA    R1,H974
         BAL   R14,HEAD
         BAL   R10,OUT
         MVC   LBUF(L'F1),F1
         BAL   R10,OUT
         L     R2,16
         L     R2,CVTSMCA-CVT(,R2)
         USING SMCABASE,R2
         MVC   LBUF(L'F2),F2
         MVC   LBUF+11(1),SMCAXORY
         MVC   LBUF+18(6),SMCAPDEV
         BAL   R10,OUT
         MVC   LBUF(L'F3),F3
         MVI   LBUF+11,C'X'
         CLI   SMCAXORY,C'X'
         BNE   *+8
         MVI   LBUF+11,C'Y'
         MVC   LBUF+18(6),SMCAADEV
         BAL   R10,OUT
         DROP  R2
         L     R10,BACK
         BR    R10
*
XCF      CLC   3(7,R8),=C',COUPLE'
         BE    NOCOUPLE
         ST    R10,BACK
         LA    R1,H334
         BAL   R14,HEAD
         BAL   R10,OUT
         BAL   R9,MEMBERS
         L     R10,BACK
         BR    R10
MEMBERS  BAL   R14,WHO             one line with the systems
         MVC   LBUF(L'X1),X1
         MVC   LBUF+9(8),PLEXN
         LA    R1,LBUF+9
MEMB0    CLI   0(R1),C' '
         BE    MEMB0A
         LA    R1,1(,R1)
         B     MEMB0
MEMB0A   MVI   0(R1),C':'
         LA    R5,LBUF+21
         L     R4,MASK
         LTR   R4,R4
         BNZ   MEMB1
         MVC   0(4,R5),SYSN        alone
         B     MEMB9
MEMB1    LA    R3,1
MEMB2    LR    R1,R4
         N     R1,=F'1'
         BZ    MEMB4
         ST    R3,KEY
         XC    BLOCK(48),BLOCK
         MVC   BLOCK(8),=CL8'SYSPLEX'
         LA    R1,KEY
         ST    R1,BLOCK+8
         MVC   BLOCK+12(2),=H'4'
         LA    R1,DATA
         ST    R1,BLOCK+16
         MVC   BLOCK+20(4),=F'16'
         MVC   DATA(4),=C'?   '
         LA    R1,BLOCK
         DC    X'8310',S(X'C22')   his name
         MVC   0(4,R5),DATA
         LA    R5,9(,R5)
MEMB4    LA    R3,1(,R3)
         SRL   R4,1
         LTR   R4,R4
         BNZ   MEMB2
MEMB9    BAL   R10,OUT
         BR    R9
*
GRS      ST    R10,BACK
         LA    R1,H343
         BAL   R14,HEAD
         BAL   R10,OUT
         BAL   R14,WHO
         L     R4,MASK
         LTR   R4,R4
         BNZ   GRS1
         MVC   LBUF(L'G1),G1
         MVC   LBUF+1(4),SYSN
         BAL   R10,OUT
         B     GRS9
GRS1     BAL   R9,MEMBERS
         MVC   WPL(4),=X'00140000' what AOSXCF says of the locks
         MVC   WPL+4(16),=CL16'F AOSXCF,STATUS'
         SR    R0,R0
         IC    R0,CONID
         LA    R1,WPL
         SVC   34
GRS9     L     R10,BACK
         BR    R10
*
*  D JES2,word: what a display of JES2 on z/OS was written into
JES      CLC   5(6,R8),=C'MEMBER'
         BE    JESMEM
         MVC   LBUF(N9L),N9
         MVC   LBUF+12(8),5(R8)
         B     OUT
JESMEM   ST    R10,BACK
         BAL   R14,WHO
         L     R4,MASK
         LTR   R4,R4
         BNZ   JESMEM1
         MVC   DATA(4),SYSN        alone
         BAL   R9,JESLINE
         B     JESMEM9
JESMEM1  LA    R3,1
JESMEM2  LR    R1,R4
         N     R1,=F'1'
         BZ    JESMEM3
         BAL   R14,RDNAME
         BAL   R9,JESLINE
JESMEM3  LA    R3,1(,R3)
         SRL   R4,1
         LTR   R4,R4
         BNZ   JESMEM2
JESMEM9  L     R10,BACK
         BR    R10
JESLINE  MVC   LBUF(L'J673),J673
         MVC   LBUF+16(4),DATA
         BAL   R10,OUT
         BR    R9
*  the name of the member R3 of the sysplex, into DATA
RDNAME   ST    R3,KEY
         XC    BLOCK(48),BLOCK
         MVC   BLOCK(8),=CL8'SYSPLEX'
         LA    R1,KEY
         ST    R1,BLOCK+8
         MVC   BLOCK+12(2),=H'4'
         LA    R1,DATA
         ST    R1,BLOCK+16
         MVC   BLOCK+20(4),=F'16'
         MVC   DATA(4),=C'?   '
         LA    R1,BLOCK
         DC    X'8310',S(X'C22')   his name
         BR    R14
NOSMS    MVC   LBUF(N1L),N1
         B     OUT
NOWLM    MVC   LBUF(N2L),N2
         B     OUT
NOOMVS   MVC   LBUF(L'N3),N3
         B     OUT
NOTCPIP  MVC   LBUF(N4L),N4
         B     OUT
NOIOS    MVC   LBUF(N5L),N5
         B     OUT
NOLOGGER MVC   LBUF(L'N6),N6
         B     OUT
*  D J,name: is the job or the task there, and in which address
*  space. From the table of the address spaces: the name of a job
*  at X'AC' of its block, of a started task or a TSO user at X'B0'.
DJOB     ST    R10,BACK
         MVC   DJN,BLANKS
         LA    R1,2(,R8)
         LA    R2,DJN
         LA    R0,8
DJ1      CLI   0(R1),C' '
         BNH   DJ2
         CLI   0(R1),C','
         BE    DJ2
         MVC   0(1,R2),0(R1)
         LA    R1,1(,R1)
         LA    R2,1(,R2)
         BCT   R0,DJ1
DJ2      LA    R1,H115
         BAL   R14,HEAD
         BAL   R10,OUT
         L     R2,16
         L     R2,X'22C'(,R2)      the address spaces
         L     R3,X'204'(,R2)
         LA    R4,X'210'(,R2)
         MVI   DJFOUND,0
DJ3      TM    0(R4),X'80'         not in use
         BO    DJ8
         L     R5,0(,R4)
         MVI   DJKIND,C'J'
         L     R6,X'AC'(,R5)
         LTR   R6,R6
         BNZ   DJ4
         MVI   DJKIND,C'S'
         L     R6,X'B0'(,R5)
         LTR   R6,R6
         BZ    DJ8
DJ4      CLC   0(8,R6),DJN
         BNE   DJ8
         MVC   LBUF+1(8),DJN
         MVC   LBUF+11(1),DJKIND
         MVC   LBUF+14(2),=C'A='
         LH    R1,X'24'(,R5)       the number of the address space
         LA    R15,4
         LA    R14,LBUF+19
DJ5      LR    R0,R1
         N     R0,=F'15'
         CH    R0,=H'9'
         BH    DJ6
         A     R0,=F'240'
         B     DJ7
DJ6      A     R0,=F'183'
DJ7      STC   R0,0(,R14)
         SRL   R1,4
         BCTR  R14,0
         BCT   R15,DJ5
         BAL   R10,OUT
         MVI   DJFOUND,1
DJ8      LA    R4,4(,R4)
         BCT   R3,DJ3
         CLI   DJFOUND,0
         BNE   DJ9
         MVC   LBUF+1(8),DJN
         MVC   LBUF+10(9),=C'NOT FOUND'
         BAL   R10,OUT
DJ9      L     R10,BACK
         BR    R10
*  D ASM: the page data sets, from the table of the paging supervisor
*  (measured on the running system: lines of 64 bytes behind a head
*  of 80, the kind at 8, not in use at 9, slots at 16, free slots at
*  20, the device at 44; the names in a list of 44 characters each)
ASM      ST    R10,BACK
         LA    R1,H200
         BAL   R14,HEAD
         BAL   R10,OUT
         MVC   LBUF(L'PG1),PG1
         BAL   R10,OUT
         L     R2,16
         L     R2,X'2C0'(,R2)      the paging supervisor
         L     R2,8(,R2)           its table of page data sets
         L     R3,4(,R2)           so many lines
         L     R4,24(,R2)          the names
         LA    R5,80(,R2)          the first line
         LTR   R3,R3
         BNP   ASM90
ASM10    CLI   8(R5),0             no kind: an empty line
         BE    ASM80
         TM    9(R5),X'80'         not in use
         BO    ASM80
         L     R6,16(,R5)          slots
         LTR   R6,R6
         BNP   ASM80
         MVC   LBUF+1(6),=C'LOCAL '
         TM    8(R5),X'80'
         BZ    *+10
         MVC   LBUF+1(6),=C'PLPA  '
         TM    8(R5),X'40'
         BZ    *+10
         MVC   LBUF+1(6),=C'COMMON'
         TM    8(R5),X'20'
         BZ    *+10
         MVC   LBUF+1(6),=C'DUPLEX'
         LR    R1,R6
         S     R1,20(,R5)          less the free ones
         M     R0,=F'100'
         DR    R0,R6
         CVD   R1,DW
         MVC   LBUF+9(4),=X'40202120'
         ED    LBUF+9(4),DW+6
         MVI   LBUF+13,C'%'
         MVC   LBUF+17(2),=C'OK'
         L     R1,44(,R5)          the device
         LTR   R1,R1
         BZ    ASM20
         MVI   LBUF+21,C'0'
         MVC   LBUF+22(3),13(R1)
ASM20    MVC   LBUF+27(44),0(R4)
         BAL   R10,OUT
ASM80    LA    R5,64(,R5)
         LA    R4,44(,R4)
         BCT   R3,ASM10
ASM90    MVC   LBUF(L'PG2),PG2
         BAL   R10,OUT
         L     R10,BACK
         BR    R10
NOCOUPLE MVC   LBUF(N8L),N8
         B     OUT
         LTORG
*  the routine for common storage. R1: the request, R13: a save area
         DROP  R12,R11             in common storage only R10 is a base
         DS    0D
HOOKR    STM   R14,R12,12(R13)
         LR    R10,R15
         USING HOOKR,R10
         LR    R2,R1
         CLC   6(2,R2),HTEN        commands only
         BNE   HEXIT
         L     R3,16(,R2)
         L     R4,4(,R3)           the command: length, flags, text
         LH    R5,0(,R4)           the length of the whole buffer
         SH    R5,HFOUR+2
         BNP   HEXIT
         CH    R5,H100
         BNH   *+8
         LH    R5,H100
         LA    R6,4(,R4)
HTRIM    LA    R14,0(R5,R6)        without the blanks behind
         BCTR  R14,0
         CLI   0(R14),C' '
         BH    HTRIMMED
         BCT   R5,HTRIM
         B     HEXIT
HTRIMMED DS    0H
         LA    R7,2
         CLC   0(2,R6),HD
         BE    HOPER
         LA    R7,8
         CLC   0(8,R6),HDISP
         BNE   HEXIT
HOPER    CR    R5,R7
         BNH   HEXIT
         LA    R8,0(R7,R6)         its operand
         CLC   0(2,R8),HJC         D J,name: one job, as on z/OS
         BNE   HLOOK0              (D J,L is the list of this system)
         LA    R15,0(R5,R6)
         LA    R14,3(,R8)
         CR    R14,R15
         BH    HLOOK0
         CLI   2(R8),C'L'
         BNE   HMINE
         CR    R14,R15
         BNL   HLOOK0
         CLI   0(R14),C' '
         BE    HLOOK0
         CLI   0(R14),C','
         BNE   HMINE
HLOOK0   LA    R9,HTAB
HLOOK    CLI   0(R9),0
         BE    HEXIT
         SR    R1,R1
         IC    R1,0(,R9)
         LA    R14,0(R1,R7)
         CR    R14,R5
         BH    HNEXT
         BCTR  R1,0
         EX    R1,HCLC
         BNE   HNEXT
         LA    R14,1(R1,R8)        what stands behind it
         LA    R15,0(R5,R6)
         CR    R14,R15
         BNL   HMINE
         CLI   0(R14),C' '
         BE    HMINE
         CLI   0(R14),C','
         BE    HMINE
HNEXT    LA    R9,9(,R9)
         B     HLOOK
HMINE    GETMAIN R,LV=160
         LR    R9,R1
         MVC   4(7,R9),HF
         LR    R1,R5
         BCTR  R1,0
         EX    R1,HMVC
         LA    R1,11(,R5)
         STH   R1,0(,R9)
         XC    2(2,R9),2(R9)
         L     R0,8(,R3)           the console that asked
         LR    R1,R9
         SVC   34
         FREEMAIN R,LV=160,A=(R9)
         MVC   12(4,R2),HFOUR      MVS: this command is done
HEXIT    LM    R14,R12,12(R13)
         SR    R15,R15
         BR    R14
HCLC     CLC   0(0,R8),1(R9)
HMVC     MVC   11(0,R9),0(R6)
HFOUR    DC    F'4'
HTEN     DC    H'10'
H100     DC    H'126'
HD       DC    C'D '
HDISP    DC    C'DISPLAY '
HF       DC    C'F AOSZ,'
HJC      DC    C'J,'
HTAB     DC    AL1(7),CL8'IPLINFO',AL1(7),CL8'SYMBOLS'
         DC    AL1(4),CL8'JES2'
         DC    AL1(7),CL8'PARMLIB',AL1(4),CL8'PROG'
         DC    AL1(3),CL8'ASM',AL1(3),CL8'SMF',AL1(3),CL8'GRS'
         DC    AL1(3),CL8'XCF',AL1(3),CL8'SMS',AL1(3),CL8'WLM'
         DC    AL1(4),CL8'OMVS',AL1(5),CL8'TCPIP',AL1(3),CL8'IOS'
         DC    AL1(6),CL8'LOGGER',AL1(0)
*  the second routine, called before JES2 sees the command: a
*  display of JES2 on z/OS that this JES2 does not have is written
*  again as one it has, or as D JES2,word, which AOSZ answers
         DS    0D
HOOKJ    STM   R14,R12,12(R13)
         LR    R10,R15
         USING HOOKJ,R10
         LR    R2,R1
         CLC   6(2,R2),JTEN
         BNE   JEXIT
         L     R3,16(,R2)
         L     R4,4(,R3)
         LH    R5,0(,R4)
         SH    R5,JFOUR
         BNP   JEXIT
         CH    R5,J100
         BNH   *+8
         LH    R5,J100
         LA    R6,4(,R4)
JTRIM    LA    R14,0(R5,R6)
         BCTR  R14,0
         CLI   0(R14),C' '
         BH    JTRIMMED
         BCT   R5,JTRIM
         B     JEXIT
JTRIMMED CLI   0(R6),C'$'
         BNE   JEXIT
         CH    R5,JFIVE            $xJ'name' of z/OS is $x'name' here:
         BL    JNOJ                the J is taken out
         CLC   2(2,R6),JJQ
         BNE   JNOJ
         LR    R14,R5
         SH    R14,JFOUR+2
         EX    R14,JSHIFT
         LA    R15,0(R5,R6)
         BCTR  R15,0
         MVI   0(R15),C' '
         CLI   1(R6),C'D'          a display: its answer as on z/OS
         BE    JARM
         B     JEXIT
JSHIFT   MVC   2(0,R6),3(R6)
JNOJ     CLC   0(2,R6),JD
         BNE   JEXIT
         LA    R8,2(,R6)
         CLI   0(R8),C' '
         BNE   *+8
         LA    R8,1(,R8)
         LA    R7,0(R5,R6)         the end of the command
         CLI   2(R6),C' '          $D A and $D I, written as on z/OS
         BNE   JLOOK0
         LA    R14,1(,R8)
         CR    R14,R7              one letter and no more, or a comma
         BE    *+12
         CLI   0(R14),C','
         BNE   JLOOK0
         CLI   0(R8),C'A'
         BE    JARM
         CLI   0(R8),C'I'
         BE    JARM
JLOOK0   LA    R9,JTAB
JLOOK    CLI   0(R9),X'FF'
         BE    JEXIT
         SR    R1,R1
         IC    R1,0(,R9)
         LA    R14,1(R1,R8)        what stands behind the word
         CR    R14,R7
         BH    JNEXT
         EX    R1,JCLC
         BNE   JNEXT
         CR    R14,R7
         BE    JMINE
         CLI   0(R14),C' '
         BE    JMINE
         CLI   0(R14),C'('
         BE    JMINE
         CLI   0(R14),C','
         BE    JMINE
JNEXT    LA    R9,25(,R9)
         B     JLOOK
JMINE    MVI   0(R6),C' '          the command is written again
         SH    R5,JTWO
         BM    JMINE1
         EX    R5,JBLANK
JMINE1   MVC   0(16,R6),9(R9)
         CLC   9(3,R9),JDQ         the answers of $DQ and $DN are put
         BE    JARM                into the form of z/OS by AOSZ
         CLC   9(3,R9),JDN
         BNE   JEXIT
         MVI   CAPFLAG,2           2: the jobs that wait, and no more
         B     JARM1
JARM     MVI   CAPFLAG,1           from now the third routine catches
JARM1    XC    CAPN,CAPN           the answers of JES2; AOSZ is told
         GETMAIN R,LV=160
         LR    R9,R1
         MVC   0(15,R9),JFCMD
         L     R0,8(,R3)           the console that asked
         LR    R1,R9
         SVC   34
         FREEMAIN R,LV=160,A=(R9)
JEXIT    LM    R14,R12,12(R13)
         SR    R15,R15
         BR    R14
JCLC     CLC   0(0,R8),1(R9)
JBLANK   MVC   1(0,R6),0(R6)
JTEN     DC    H'10'
JFOUR    DC    H'4'
JTWO     DC    H'2'
J100     DC    H'126'
JD       DC    C'$D'
JJQ      DC    C'J'''
JFIVE    DC    H'5'
JDQ      DC    C'$DQ'
JDN      DC    C'$DN'
JFCMD    DC    H'15',H'0',C'F AOSZ,D JQ'
JTAB     DC    AL1(7),CL8'SPOOLDEF',CL16'D JES2,SPOOLDEF'
         DC    AL1(4),CL8'SPOOL',CL16'$DQ'
         DC    AL1(2),CL8'SPL',CL16'$DQ'
         DC    AL1(5),CL8'MASDEF',CL16'D JES2,MASDEF'
         DC    AL1(5),CL8'MEMBER',CL16'D JES2,MEMBER'
         DC    AL1(3),CL8'JOBQ',CL16'$DN'
         DC    AL1(7),CL8'JOBCLASS',CL16'$DI'
         DC    X'FF'
         DROP  R10
*  the third routine sees every message before it is shown. While
*  AOSZ waits for answers of JES2 (CAPFLAG), a line $HASP000 is kept
*  for AOSZ and is not shown: AOSZ shows it in the form of z/OS.
*  It does nothing but compare and copy: it runs for every message
*  of the system.
         DS    0D
HOOKW    STM   R14,R12,12(R13)
         LR    R10,R15
         USING HOOKW,R10
         LR    R2,R1
         CLC   6(2,R2),WNINE
         BNE   WEXIT
         CLI   CAPFLAG,0
         BE    WEXIT
         L     R3,16(,R2)
         LTR   R3,R3
         BZ    WEXIT
         L     R4,4(,R3)           the message
         LTR   R4,R4
         BZ    WEXIT
         LA    R5,31(,R4)          the text, or one further behind
         CLC   0(9,R5),WHASP       the sign that MVS puts in front
         BE    WMINE
         LA    R5,1(,R5)
         CLC   0(9,R5),WHASP
         BNE   WEXIT
WMINE    DS    0H
         L     R6,CAPN
         CH    R6,W40
         BL    WROOM
         MVI   CAPFLAG,0           no room (AOSZ is not taking them):
         B     WEXIT               from now all is shown as it is
WROOM    DS    0H
         LR    R7,R6
         MH    R7,W124
         A     R7,CAPA
         L     R0,4(,R4)           the length of the text, less the
         LA    R1,31(,R4)          sign in front
         SR    R1,R5
         AR    R0,R1
         ST    R0,0(,R7)
         MVC   4(8,R7),22(R4)      the job
         MVC   12(112,R7),0(R5)    and the text
         LA    R6,1(,R6)
         ST    R6,CAPN
         MVC   12(4,R2),WFOUR      MVS: do not show this one
WEXIT    LM    R14,R12,12(R13)
         SR    R15,R15
         BR    R14
WFOUR    DC    F'4'
CAPFLAG  DC    F'0'
CAPN     DC    F'0'
CAPA     DC    A(0)
IPLT     DC    2F'0'               when this IPL began
WNINE    DC    H'9'
W40      DC    H'40'
W124     DC    H'124'
WHASP    DC    C'$HASP000 '
HOOKLEN  EQU   *-HOOKR
CAPROOM  EQU   40*124
         DROP  R10
         USING AOSZ,R12,R11
         DS    0F                  the table has address constants
*  what is typed (length less one, the word), and who answers
ATAB     DC    AL1(6),AL3(0),CL8'IPLINFO',A(IPLINFO)
         DC    AL1(6),AL3(0),CL8'SYMBOLS',A(SYMBOLS)
         DC    AL1(6),AL3(0),CL8'PARMLIB',A(PARMLIB)
         DC    AL1(3),AL3(0),CL8'PROG',A(PROG)
         DC    AL1(2),AL3(0),CL8'SMF',A(SMF)
         DC    AL1(2),AL3(0),CL8'XCF',A(XCF)
         DC    AL1(2),AL3(0),CL8'GRS',A(GRS)
         DC    AL1(2),AL3(0),CL8'SMS',A(NOSMS)
         DC    AL1(2),AL3(0),CL8'WLM',A(NOWLM)
         DC    AL1(3),AL3(0),CL8'OMVS',A(NOOMVS)
         DC    AL1(4),AL3(0),CL8'TCPIP',A(NOTCPIP)
         DC    AL1(2),AL3(0),CL8'IOS',A(NOIOS)
         DC    AL1(5),AL3(0),CL8'LOGGER',A(NOLOGGER)
         DC    AL1(2),AL3(0),CL8'ASM',A(ASM)
         DC    AL1(1),AL3(0),CL8'JQ',A(JQ)
         DC    AL1(1),AL3(0),CL8'J,',A(DJOB)
         DC    AL1(3),AL3(0),CL8'JES2',A(JES)
         DC    X'FF'
MDAYS    DC    AL1(31,28,31,30,31,30,31,31,30,31,30,31)
H200     DC    CL8'IEE200I',CL24'DISPLAY ASM'
H115     DC    CL8'IEE115I',CL24'ACTIVITY'
DJN      DC    CL8' '
DJFOUND  DC    X'00'
DJKIND   DC    C' '
H254     DC    CL8'IEE254I',CL24'IPLINFO DISPLAY'
H251     DC    CL8'IEE251I',CL24'PARMLIB DISPLAY'
H450     DC    CL8'CSV450I',CL24'PROG,APF DISPLAY'
H470     DC    CL8'CSV470I',CL24'LNKLST DISPLAY'
L1       DC    C'LNKLST SET LNKLST00  LNKAUTH=LNKLST'
L2       DC    C' ENTRY  APF VOLUME DSNAME'
LNKNAME  DC    CL8'LNKLST00'
H974     DC    CL8'IEE974I',CL24'SMF DATA SETS'
H334     DC    CL8'IXC334I',CL24'DISPLAY XCF'
H343     DC    CL8'ISG343I',CL24'GRS STATUS'
I1       DC    C' SYSTEM IPLED AT hh.mm.ss ON mm/dd/yyyy'
I2       DC    C' RELEASE MVS 03.8J    LICENSE = PUBLIC DOMAIN'
I3       DC    C' ARCHLVL = S/370, ADDRESSES OF 24 BITS'
I4       DC    C' IPL DEVICE: ORIGINAL(0...) CURRENT(0...) '
         DC    C'VOLUME(......)'
I4L      EQU   *-I4
S0       DC    C'IEA007I STATIC SYSTEM SYMBOL VALUES'
S1       DC    C'        &&SYSCLONE.         = "'
S2       DC    C'        &&SYSNAME.          = "'
S3       DC    C'        &&SYSPLEX.          = "'
S4       DC    C'        &&SYSR1.            = "'
P1       DC    C' PARMLIB DATA SETS SPECIFIED'
P2       DC    C' AT IPL'
P3       DC    C' ENTRY  FLAGS  VOLUME  DATA SET'
P4       DC    C'   1      S    ......  SYS1.PARMLIB'
A1       DC    C'FORMAT=STATIC'
A2       DC    C' ENTRY VOLUME DSNAME'
F1       DC    C' NAME             VOLSER  STATUS'
F2       DC    C' P-SYS1.MAN.      ......  ACTIVE'
F3       DC    C' S-SYS1.MAN.      ......  ALTERNATE'
X1       DC    C' SYSPLEX'
G1       DC    C' ....      NONE: THE LOCKS OF THIS SYSTEM ARE ITS OWN'
N1       DC    C'AOSZ010I THIS SYSTEM HAS NO SMS: UNIT AND '
         DC    C'VOLUME CHOOSE THE DISK'
N1L      EQU   *-N1
N2       DC    C'AOSZ010I THIS SYSTEM HAS NO WLM: THE SRM '
         DC    C'WORKS BY IEAIPS00, SEE D DMN'
N2L      EQU   *-N2
N3       DC    C'AOSZ010I THIS SYSTEM HAS NO UNIX SERVICES (OMVS)'
N4       DC    C'AOSZ010I TCP/IP IS DONE BY THE IBM 3172 OF '
         DC    C'THIS MACHINE, NOT BY MVS'
N4L      EQU   *-N4
N5       DC    C'AOSZ010I THIS SYSTEM HAS NO DYNAMIC I/O: D '
         DC    C'U SHOWS THE DEVICES'
N5L      EQU   *-N5
N6       DC    C'AOSZ010I THIS SYSTEM HAS NO SYSTEM LOGGER'
PG1      DC    C' TYPE     FULL STAT   DEV  DATASET NAME'
PG2      DC    C' PAGEDEL COMMAND IS NOT ACTIVE'
N8       DC    C'AOSZ010I THIS SYSPLEX HAS NO COUPLE DATA SETS: '
         DC    C'THE COUPLING FACILITY KEEPS ITS MEMBERS'
N8L      EQU   *-N8
J673     DC    C'$HASP673 MEMBER(....)  STATUS=ACTIVE'
N9       DC    C'AOSZ010I $D          IS NOT IN THIS JES2 OF 1977: '
         DC    C'IT HAS $DQ $DN $DA $DJ $DU $DI $DF'
N9L      EQU   *-N9
M011     DC    C'AOSZ011I NOT ANSWERED HERE: D '
M012     DC    C'AOSZ012I THE LINK LIST IS IN '
         DC    C'SYS1.PARMLIB(LNKLST00), WHICH AOSZ CAN NOT READ'
M012L    EQU   *-M012
BLANKS   DC    CL100' '
QNAME    DC    CL8'AOSZ'
RNAME    DC    CL4'AOSZ'
CMD      DS    CL100
LBUF     DC    CL100' '
WPL      DS    F,CL104
SAVE     DS    18F
COMMAD   DS    F
SSCTAD   DS    F
SSCTAD2  DS    F
FIRSTS   DS    F
BLOCKAD  DS    F
BACK     DS    F
JQLEN    DS    F
JQR8     DS    F
JQLEFT   DS    F
WP       DS    XL64
JQSEC    DC    F'100'
JQKIND   DS    CL3
JQWHAT   DS    X
JQSKIP   DS    X
JQSHOWN  DS    X
JQN1     DC    C'$HASP003 RC=(52),D  - NO SELECTABLE ENTRIES FOUND MATCX
               HING SPECIFICATION'
CIBAD    DS    F
WHOR14   DS    F
FW       DS    F
KEY      DS    F
MASK     DS    F
DW       DS    D
Z5       DS    CL5
CONID    DC    X'00'
ENDED    DC    X'00'
VOL6     DS    CL6
PBUF     DS    F
PBUFL    DS    F
SYSN     DS    CL4
         DC    CL4' '
PLEXN    DS    CL8
         DC    C' '
BLOCK    DS    0D,XL48
DATA     DS    XL16
PDCB     DCB   DDNAME=PARMLIB,DSORG=PO,MACRF=R,EODAD=PEOD
CAMLOC   CAMLST NAME,CAMDSN,,CAMAREA
CAMDSN   DS    CL44
CAMAREA  DS    0D,CL265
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
*  D JQ: the answers of JES2 to $D A, $D I, $D SPL and $D JOBQ, in
*  the form of z/OS. The command routine has told the message
*  routine to catch the lines $HASP000; here they are taken over, a
*  second and two seconds later, and shown again: a job as $HASP890,
*  an initiator as $HASP892, the spool as $HASP893 and $HASP646,
*  nothing as $HASP003. A line that is not known is shown as it was.
JQ       ST    R10,BACK
         MVI   JQWHAT,0
         MVI   JQSHOWN,0
         ST    R8,JQR8
         LR    R8,R15              this part lies behind the rest
         USING JQ,R8
         L     R2,=A(JQLOCAL)
         SR    R3,R3               lines so far
         LA    R7,2
JQ1      STIMER WAIT,BINTVL=JQSEC
         L     R6,BLOCKAD
         A     R6,=A(296+CAPFLAG-HOOKR)
         CLI   0(R6),0
         BE    *+10
         MVC   JQWHAT,0(R6)        what was asked: 2 is $D JOBQ
         L     R5,4(,R6)           caught since the last look
         L     R4,8(,R6)
         XC    4(4,R6),4(R6)
         LTR   R5,R5
         BNP   JQ3
JQ2      CH    R3,=H'40'
         BNL   JQ3
         LR    R1,R3
         MH    R1,=H'124'
         AR    R1,R2
         MVC   0(124,R1),0(R4)
         LA    R3,1(,R3)
         LA    R4,124(,R4)
         BCT   R5,JQ2
JQ3      CH    R7,=H'1'            the last look: no more is caught
         BNE   *+10
         XC    0(8,R6),0(R6)
         BCT   R7,JQ1
         LTR   R3,R3
         BZ    JQ9
         LR    R4,R2
JQ4      ST    R3,JQLEFT
         MVI   JQSKIP,0
         BAL   R9,JQLINE
         CLI   JQSKIP,0
         BNE   JQ5
         BAL   R10,OUT
         MVI   JQSHOWN,1
JQ5      L     R3,JQLEFT
         LA    R4,124(,R4)
         BCT   R3,JQ4
JQ9      CLI   JQWHAT,2            no job waits: z/OS says so
         BNE   JQ10
         CLI   JQSHOWN,0
         BNE   JQ10
         MVC   LBUF(L'JQN1),JQN1
         BAL   R10,OUT
JQ10     L     R8,JQR8
         L     R10,BACK
         BR    R10
*  one line that was caught (R4: its length, the job, the text)
JQLINE   L     R1,0(,R4)           the length of the text
         CH    R1,=H'112'
         BNH   *+8
         LA    R1,112
         ST    R1,JQLEN
         SH    R1,=H'9'            behind $HASP000 and a blank
         BNP   JQRAW
         LA    R5,21(,R4)          the words
         LA    R6,0(R1,R5)
         XC    WP,WP
         SR    R7,R7
JQW1     CR    R5,R6
         BNL   JQW9
         CLI   0(R5),C' '
         BH    JQW2
         LA    R5,1(,R5)
         B     JQW1
JQW2     CH    R7,=H'8'
         BNL   JQW9
         LR    R14,R7
         SLL   R14,3
         LA    R14,WP(R14)
         ST    R5,0(,R14)
         LR    R15,R5
JQW3     LA    R5,1(,R5)
         CR    R5,R6
         BNL   JQW4
         CLI   0(R5),C' '
         BH    JQW3
JQW4     LR    R0,R5
         SR    R0,R15
         ST    R0,4(,R14)
         LA    R7,1(,R7)
         B     JQW1
JQW9     LA    R5,LBUF
         CH    R7,=H'1'
         BL    JQRAW
         L     R14,WP
         CLC   0(3,R14),=C'NO '
         BE    JQNONE
         CH    R7,=H'3'
         BL    JQRAW
         L     R15,WP+8
         CLC   0(7,R15),=C'PERCENT'
         BE    JQSPL
         CLC   0(8,R15),=C'JOB NOT '   name JOB NOT FOUND
         BE    JQNONE
         CH    R7,=H'6'
         BL    JQW10
         CLC   0(8,R15),=C'AWAITING'
         BE    JQWAIT
         CLC   0(9,R15),=C'EXECUTING'
         BE    JQEXEC
         CH    R7,=H'7'
         BL    JQW10
         CLC   0(4,R15),=C'PRT '
         BE    JQOUTP
JQW10    CLC   0(5,R14),=C'INIT '
         BE    JQINIT
JQRAW    L     R1,JQLEN            not known: as it was
         LTR   R1,R1
         BNP   JQRAW1
         BCTR  R1,0
         EX    R1,JQRAWM
JQRAW1   BR    R9
JQRAWM   MVC   LBUF(0),12(R4)
JQNONE   MVC   LBUF(L'JQN1),JQN1
         BR    R9
JQINIT   LA    R1,=C'$HASP892 INIT('
         LA    R0,14
         BAL   R14,PUTS
         LA    R15,8
         BAL   R14,PUTW
         LA    R1,=C')  STATUS='
         LA    R0,10
         BAL   R14,PUTS
         LA    R15,16
         BAL   R14,PUTW
         LA    R3,32               where C=classes stands: the fifth
         L     R14,WP+16           word, or the sixth when a job runs
         CLC   0(6,R14),=C'ACTIVE' (INIT n ACTIVE JOB nn C=..)
         BNE   *+8
         LA    R3,40
         L     R1,WP(R3)
         L     R0,WP+4(R3)
         SH    R0,=H'2'
         BNP   JQINIT2
         LA    R6,2(,R1)
         LR    R2,R0
         LA    R1,=C',CLASS='
         LA    R0,7
         BAL   R14,PUTS
         LR    R1,R6
         LR    R0,R2
         BAL   R14,PUTS
JQINIT2  LA    R1,=C',NAME='
         LA    R0,6
         BAL   R14,PUTS
         LA    R15,8
         BAL   R14,PUTW
         CH    R3,=H'40'           the job that runs in it
         BNE   JQINIT9
         LA    R1,=C',JOBID='
         LA    R0,7
         BAL   R14,PUTS
         LA    R15,24
         BAL   R14,PUTW
         LA    R0,5                its number, with zeros in front
         S     R0,WP+36
         BNP   JQINIT4
         LR    R2,R0
JQINIT3  MVI   0(R5),C'0'
         LA    R5,1(,R5)
         BCT   R2,JQINIT3
JQINIT4  LA    R15,32
         BAL   R14,PUTW
JQINIT9  L     R3,JQLEFT
JQDONE   L     R2,=A(JQLOCAL)
         BR    R9
*  the spool: each volume that JES2 takes (SPOOLn), then the line
JQSPL    CLI   JQWHAT,2            not asked for with the jobs
         BNE   JQSPL0
         MVI   JQSKIP,1
         BR    R9
JQSPL0   L     R6,16
         L     R6,X'28'(,R6)       the devices
JQSPL1   SR    R2,R2
         ICM   R2,3,0(R6)
         LA    R6,2(,R6)
         BZ    JQSPL1
         CL    R2,=F'65535'
         BE    JQSPL3
         CLI   18(R2),X'20'        a disk
         BNE   JQSPL1
         CLC   28(5,R2),=C'SPOOL'
         BNE   JQSPL1
         LA    R5,LBUF
         LA    R1,=C'$HASP893 VOLUME('
         LA    R0,16
         BAL   R14,PUTS
         LA    R1,28(,R2)
         LA    R0,6
         BAL   R14,PUTS
         LA    R1,=C')  STATUS=ACTIVE,PERCENT='
         LA    R0,25
         BAL   R14,PUTS
         SR    R15,R15
         BAL   R14,PUTW
         BAL   R10,OUT
         B     JQSPL1
JQSPL3   LA    R5,LBUF
         LA    R1,=C'$HASP646 '
         LA    R0,9
         BAL   R14,PUTS
         SR    R15,R15
         BAL   R14,PUTW
         LA    R1,=C' PERCENT SPOOL UTILIZATION'
         LA    R0,26
         BAL   R14,PUTS
         B     JQDONE
JQWAIT   BAL   R6,JQJOB
         LA    R1,=C')  STATUS=(AWAITING EXECUTION),CLASS='
         LA    R0,37
         BAL   R14,PUTS
         LA    R15,24
         BAL   R14,PUTW
         LA    R1,=C',PRIORITY='
         LA    R0,10
         BAL   R14,PUTS
         LA    R15,40
         BAL   R14,PUTW
         LA    R1,=C',HOLD=(NONE)'
         CH    R7,=H'7'
         BL    JQWAIT2
         L     R14,WP+48
         CLC   0(4,R14),=C'HOLD'
         BNE   JQWAIT2
         LA    R1,=C',HOLD=(JOB) '
JQWAIT2  LA    R0,12
         BAL   R14,PUTS
         B     JQDONE
JQEXEC   BAL   R6,JQJOB
         LA    R1,=C')  STATUS=(EXECUTING/'
         LA    R0,21
         BAL   R14,PUTS
         LA    R15,40
         BAL   R14,PUTW
         LA    R1,=C'),CLASS='
         LA    R0,8
         BAL   R14,PUTS
         LA    R15,16
         BAL   R14,PUTW
         LA    R1,=C',PRIORITY='
         LA    R0,10
         BAL   R14,PUTS
         LA    R15,32
         BAL   R14,PUTW
         LA    R1,=C',HOLD=(NONE)'
         LA    R0,12
         BAL   R14,PUTS
         B     JQDONE
JQOUTP   BAL   R6,JQJOB            its output waits
         LA    R1,=C')  STATUS=(AWAITING OUTPUT),PRIORITY='
         LA    R0,37
         BAL   R14,PUTS
         LA    R15,48
         BAL   R14,PUTW
         B     JQDONE
*  the number of the job, then $HASP890 JOB(name
JQJOB    MVC   JQKIND,=C'JOB'
         CLI   4(R4),C' '
         BNH   JQJOB3
         MVC   JQKIND,4(R4)        JOB, STC or TSU
         MVC   LBUF(8),4(R4)
         LA    R1,LBUF+3
         LA    R0,5
JQJOB1   CLI   0(R1),C' '
         BNE   *+8
         MVI   0(R1),C'0'
         LA    R1,1(,R1)
         BCT   R0,JQJOB1
         LA    R5,LBUF+10
JQJOB3   LA    R1,=C'$HASP890 '
         LA    R0,9
         BAL   R14,PUTS
         LA    R1,JQKIND
         LA    R0,3
         BAL   R14,PUTS
         LA    R1,=C'('
         LA    R0,1
         BAL   R14,PUTS
         SR    R15,R15
         BAL   R14,PUTW
         BR    R6
*  a piece (R1, its length R0) or a word (R15: 0, 8, 16 ..) to R5
PUTW     L     R1,WP(R15)
         L     R0,WP+4(R15)
         LTR   R0,R0
         BCR   13,R14
PUTS     LR    R15,R0
         BCTR  R15,0
         EX    R15,PUTMVC
         AR    R5,R0
         BR    R14
PUTMVC   MVC   0(0,R5),0(R1)
         LTORG
         DROP  R8
JQLOCAL  DS    40XL124
CIB      DSECT
         IEZCIB
         CVT   DSECT=YES
         IEESMCA
         IHASDWA
         END
