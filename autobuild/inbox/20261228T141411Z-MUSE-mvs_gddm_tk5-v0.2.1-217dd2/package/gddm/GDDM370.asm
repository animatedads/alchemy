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
GDDM370  CSECT
         ENTRY FSINIT
         ENTRY FSTERM
         ENTRY GSCLR
         ENTRY GSMOVE
         ENTRY GSLINE
         ENTRY GSCOL
         ENTRY GSCHAR
         ENTRY GSWAIT
         ENTRY GSSEG
         ENTRY GSSEND
         ENTRY GDDM
         ENTRY GSMARK
         ENTRY GSARC
         ENTRY GSFILL
FSINIT   STM   R14,R12,12(R13)
         LA    R9,0
         BALR  R12,0
         L     R12,10(R12)
         B     PROLOG-GDDM370(R12)
         DS    0F
         DC    A(GDDM370)
FSTERM   STM   R14,R12,12(R13)
         LA    R9,1
         BALR  R12,0
         L     R12,10(R12)
         B     PROLOG-GDDM370(R12)
         DS    0F
         DC    A(GDDM370)
GSCLR    STM   R14,R12,12(R13)
         LA    R9,2
         BALR  R12,0
         L     R12,10(R12)
         B     PROLOG-GDDM370(R12)
         DS    0F
         DC    A(GDDM370)
GSMOVE   STM   R14,R12,12(R13)
         LA    R9,3
         BALR  R12,0
         L     R12,10(R12)
         B     PROLOG-GDDM370(R12)
         DS    0F
         DC    A(GDDM370)
GSLINE   STM   R14,R12,12(R13)
         LA    R9,4
         BALR  R12,0
         L     R12,10(R12)
         B     PROLOG-GDDM370(R12)
         DS    0F
         DC    A(GDDM370)
GSCOL    STM   R14,R12,12(R13)
         LA    R9,5
         BALR  R12,0
         L     R12,10(R12)
         B     PROLOG-GDDM370(R12)
         DS    0F
         DC    A(GDDM370)
GSCHAR   STM   R14,R12,12(R13)
         LA    R9,6
         BALR  R12,0
         L     R12,10(R12)
         B     PROLOG-GDDM370(R12)
         DS    0F
         DC    A(GDDM370)
GSWAIT   STM   R14,R12,12(R13)
         LA    R9,7
         BALR  R12,0
         L     R12,10(R12)
         B     PROLOG-GDDM370(R12)
         DS    0F
         DC    A(GDDM370)
GSSEG    STM   R14,R12,12(R13)
         LA    R9,8
         BALR  R12,0
         L     R12,10(R12)
         B     PROLOG-GDDM370(R12)
         DS    0F
         DC    A(GDDM370)
GSSEND   STM   R14,R12,12(R13)
         LA    R9,9
         BALR  R12,0
         L     R12,10(R12)
         B     PROLOG-GDDM370(R12)
         DS    0F
         DC    A(GDDM370)
GDDM     STM   R14,R12,12(R13)
         LA    R9,10
         BALR  R12,0
         L     R12,10(R12)
         B     PROLOG-GDDM370(R12)
         DS    0F
         DC    A(GDDM370)
GSMARK   STM   R14,R12,12(R13)
         LA    R9,11
         BALR  R12,0
         L     R12,10(R12)
         B     PROLOG-GDDM370(R12)
         DS    0F
         DC    A(GDDM370)
GSARC    STM   R14,R12,12(R13)
         LA    R9,12
         BALR  R12,0
         L     R12,10(R12)
         B     PROLOG-GDDM370(R12)
         DS    0F
         DC    A(GDDM370)
GSFILL   STM   R14,R12,12(R13)
         LA    R9,13
         BALR  R12,0
         L     R12,10(R12)
         B     PROLOG-GDDM370(R12)
         DS    0F
         DC    A(GDDM370)
PROLOG   DS    0H
         USING GDDM370,R12
         USING GDDM370+4096,R11
         LA    R11,GSAVE
         ST    R11,8(R13)
         ST    R13,4(R11)
         LR    R13,R11
         LA    R11,2048(R12)
         LA    R11,2048(R11)
         LA    R15,BRTAB
         SLA   R9,2
         L     R15,0(R9,R15)
         BR    R15
BRTAB    DC    A(FSINITX),A(FSTERMX),A(GSCLRX),A(GSMOVEX)
         DC    A(GSLINEX),A(GSCOLX),A(GSCHARX),A(GSWAITX)
         DC    A(GSSEGXX),A(GSSENDX),A(GDDMX)
         DC    A(GSMARKX),A(GSARCX),A(GSFILLX)
         LTORG
FSINITX  DS    0H
         MVI   GINIT,X'01'
         XC    GCURX,GCURX
         XC    GCURY,GCURY
         XC    GCOL,GCOL
         XC    GLEN,GLEN
         XC    GTLEN,GTLEN
         MVI   GCLR,X'00'
         XC    GSEGN,GSEGN
         SR    R15,R15
         L     R13,4(R13)
         L     R14,12(R13)
         LM    R0,R12,20(R13)
         BR    R14
FSTERMX  DS    0H
         CLI   GINIT,X'01'
         BNE   NOTINIT
         BAL   R10,FLUSH
         MVI   GINIT,X'00'
         SR    R15,R15
         L     R13,4(R13)
         L     R14,12(R13)
         LM    R0,R12,20(R13)
         BR    R14
GSWAITX  DS    0H
         CLI   GINIT,X'01'
         BNE   NOTINIT
         BAL   R10,FLUSH
         SR    R15,R15
         L     R13,4(R13)
         L     R14,12(R13)
         LM    R0,R12,20(R13)
         BR    R14
GSCLRX   DS    0H
         CLI   GINIT,X'01'
         BNE   NOTINIT
         MVI   GCLR,X'01'
         SR    R15,R15
         L     R13,4(R13)
         L     R14,12(R13)
         LM    R0,R12,20(R13)
         BR    R14
GSCOLX   DS    0H
         CLI   GINIT,X'01'
         BNE   NOTINIT
         L     R2,0(R1)
         L     R2,0(R2)
         C     R2,=F'7'
         BH    BADPARM
         ST    R2,GCOL
         MVI   OPBUF,X'0A'
         STC   R2,OPBUF+1
         LA    R2,OPBUF
         LA    R3,2
         BAL   R10,APPEND
         B     CHKRC
GSMOVEX  DS    0H
         CLI   GINIT,X'01'
         BNE   NOTINIT
         LA    R9,X'21'
         B     XYCOMMON
GSLINEX  DS    0H
         CLI   GINIT,X'01'
         BNE   NOTINIT
         LA    R9,X'81'
         B     XYCOMMON
XYCOMMON DS    0H
         L     R2,0(R1)
         L     R4,0(R2)
         L     R2,4(R1)
         L     R5,0(R2)
         C     R4,=F'999'
         BH    BADPARM
         C     R5,=F'999'
         BH    BADPARM
         ST    R4,GCURX
         ST    R5,GCURY
         BAL   R10,MAPXY
         STC   R9,OPBUF
         MVI   OPBUF+1,X'04'
         STH   R4,OPBUF+2
         STH   R5,OPBUF+4
         LA    R2,OPBUF
         LA    R3,6
         BAL   R10,APPEND
         B     CHKRC
GSCHARX  DS    0H
         CLI   GINIT,X'01'
         BNE   NOTINIT
         L     R2,0(R1)
         L     R4,0(R2)
         L     R2,4(R1)
         L     R5,0(R2)
         L     R2,8(R1)
         L     R6,0(R2)
         L     R7,12(R1)
         C     R4,=F'999'
         BH    BADPARM
         C     R5,=F'999'
         BH    BADPARM
         C     R6,=F'60'
         BH    BADPARM
         ST    R6,GTLEN
         MVI   GTEXT,X'F5'
         MVI   GTEXT+1,X'C3'
         MVI   GTEXT+2,X'11'
         LR    R3,R4
         M     R2,=F'79'
         D     R2,=F'999'
         LR    R4,R3
         ST    R4,OPBUF
         LR    R3,R5
         M     R2,=F'23'
         D     R2,=F'999'
         LR    R5,R3
         LA    R9,23
         SR    R9,R5
         LR    R8,R9
         SLA   R8,6
         SLA   R9,4
         AR    R9,R8
         L     R8,OPBUF
         AR    R9,R8
         LR    R4,R9
         SRL   R4,6
         LA    R2,ADRTAB
         AR    R2,R4
         MVC   GTEXT+3(1),0(R2)
         LR    R4,R9
         N     R4,=F'63'
         LA    R2,ADRTAB
         AR    R2,R4
         MVC   GTEXT+4(1),0(R2)
         BCTR  R6,0
         EX    R6,GTMVC
         SR    R15,R15
         B     CHKRC
GTMVC    MVC   GTEXT+5(0),0(R7)
GSSEGXX  DS    0H
         CLI   GINIT,X'01'
         BNE   NOTINIT
         L     R2,0(R1)
         L     R2,0(R2)
         C     R2,=F'7'
         BH    BADPARM
         L     R3,GSEGN
         C     R3,=F'8'
         BNL   BADPARM
         SLA   R3,2
         LA    R4,GSEGTAB
         AR    R4,R3
         L     R5,GLEN
         ST    R5,0(R4)
         ST    R2,GSEGID
         L     R3,GLEN
         LTR   R3,R3
         BZ    GSSEGNW
         BAL   R10,FLUSH
GSSEGNW  DS    0H
         L     R3,GSEGN
         LA    R3,1(R3)
         ST    R3,GSEGN
         SR    R15,R15
         B     CHKRC
GSSENDX  DS    0H
         CLI   GINIT,X'01'
         BNE   NOTINIT
         BAL   R10,FLUSH
         SR    R15,R15
         B     CHKRC
GDDMX    DS    0H
         L     R2,0(R1)
         L     R9,0(R2)
         LA    R1,4(R1)
         C     R9,=F'13'
         BH    BADPARM
         LTR   R9,R9
         BNP   BADPARM
         BCTR  R9,0
         LA    R15,BRTAB
         SLA   R9,2
         L     R15,0(R9,R15)
         BR    R15

* GSMARK(x,y,type) type 0 cross 1 box 2 diamond 3 plus, size 30 units
GSMARKX  DS    0H
         CLI   GINIT,X'01'
         BNE   NOTINIT
         BAL   R10,GETXY
         L     R2,8(R1)
         L     R6,0(R2)
         C     R6,=F'3'
         BH    BADPARM
         ST    R4,GAX
         ST    R5,GAY
         ST    R6,GATYP
         C     R6,=F'1'
         BE    MARKBOX
         C     R6,=F'2'
         BE    MARKDIA
* cross/plus: two lines through centre (plus shorter arms same here)
         L     R4,GAX
         LA    R4,30(R4)
         L     R5,GAY
         LA    R5,30(R5)
         C     R6,=F'3'
         BNE   MARK1
         L     R5,GAY
MARK1    LA    R9,X'21'
         BAL   R10,EMITXY
         L     R4,GAX
         S     R4,=F'30'
         L     R5,GAY
         S     R5,=F'30'
         L     R6,GATYP
         C     R6,=F'3'
         BNE   MARK2
         L     R5,GAY
MARK2    LA    R9,X'81'
         BAL   R10,EMITXY
         L     R4,GAX
         LA    R4,30(R4)
         L     R5,GAY
         S     R5,=F'30'
         L     R6,GATYP
         C     R6,=F'3'
         BNE   MARK3
         L     R4,GAX
MARK3    LA    R9,X'21'
         BAL   R10,EMITXY
         L     R4,GAX
         S     R4,=F'30'
         L     R5,GAY
         LA    R5,30(R5)
         L     R6,GATYP
         C     R6,=F'3'
         BNE   MARK4
         L     R4,GAX
MARK4    LA    R9,X'81'
         BAL   R10,EMITXY
         B     CHKRC
MARKBOX  DS    0H
         L     R4,GAX
         S     R4,=F'30'
         L     R5,GAY
         S     R5,=F'30'
         LA    R9,X'21'
         BAL   R10,EMITXY
         L     R4,GAX
         LA    R4,30(R4)
         L     R5,GAY
         S     R5,=F'30'
         LA    R9,X'81'
         BAL   R10,EMITXY
         L     R4,GAX
         LA    R4,30(R4)
         L     R5,GAY
         LA    R5,30(R5)
         LA    R9,X'81'
         BAL   R10,EMITXY
         L     R4,GAX
         S     R4,=F'30'
         L     R5,GAY
         LA    R5,30(R5)
         LA    R9,X'81'
         BAL   R10,EMITXY
         L     R4,GAX
         S     R4,=F'30'
         L     R5,GAY
         S     R5,=F'30'
         LA    R9,X'81'
         BAL   R10,EMITXY
         B     CHKRC
MARKDIA  DS    0H
         L     R4,GAX
         L     R5,GAY
         LA    R5,40(R5)
         LA    R9,X'21'
         BAL   R10,EMITXY
         L     R4,GAX
         LA    R4,40(R4)
         L     R5,GAY
         LA    R9,X'81'
         BAL   R10,EMITXY
         L     R4,GAX
         L     R5,GAY
         S     R5,=F'40'
         LA    R9,X'81'
         BAL   R10,EMITXY
         L     R4,GAX
         S     R4,=F'40'
         L     R5,GAY
         LA    R9,X'81'
         BAL   R10,EMITXY
         L     R4,GAX
         L     R5,GAY
         LA    R5,40(R5)
         LA    R9,X'81'
         BAL   R10,EMITXY
         B     CHKRC
* GSARC(cx,cy,r) full circle, 36 segments, trig table x1000
* Aspect correction (v0.2.1, Claude ellipse report): MAPXY scales
* page x by 0.70 and page y by 0.38 device pels per page unit, so
* an uncorrected circle came out 35:19 wide:tall. The x offset is
* pre-scaled by 38/70 = 19/35 in the decomposition below, making
* both device radii 0.38*r pels: a circle on the 720x384 picture.
* r is therefore measured in y page units; the arc reaches
* cx +/- 19/35*r in page x and cy +/- r in page y.
GSARCX   DS    0H
         CLI   GINIT,X'01'
         BNE   NOTINIT
         BAL   R10,GETXY
         ST    R4,GAX
         ST    R5,GAY
         L     R2,8(R1)
         L     R6,0(R2)
         C     R6,=F'499'
         BH    BADPARM
         LTR   R6,R6
         BNP   BADPARM
         ST    R6,GARAD
         XC    GAIDX,GAIDX
ARCLOOP  DS    0H
ARCCALC  DS    0H
         L     R7,GAIDX
         SLA   R7,2
         LA    R8,TRIGTAB
         AR    R8,R7
         LH    R6,0(R8)
         LR    R7,R6
         M     R6,GARAD
         D     R6,=F'1000'
         M     R6,=F'19'
         D     R6,=F'35'
         LR    R4,R7
         A     R4,GAX
         LH    R6,2(R8)
         LR    R7,R6
         M     R6,GARAD
         D     R6,=F'1000'
         LR    R5,R7
         A     R5,GAY
         L     R7,GAIDX
         LTR   R7,R7
         BNZ   ARCLINE
         LA    R9,X'21'
         B     ARCEMIT
ARCLINE  LA    R9,X'81'
ARCEMIT  BAL   R10,EMITXY
         L     R7,GAIDX
         LA    R7,1(R7)
         ST    R7,GAIDX
         C     R7,=F'37'
         BL    ARCLOOP
         B     CHKRC
* GSFILL(x1,y1,x2,y2) rectangle fill, horizontal lines every 8 units
GSFILLX  DS    0H
         CLI   GINIT,X'01'
         BNE   NOTINIT
         BAL   R10,GETXY
         ST    R4,GAX
         ST    R5,GAY
         L     R2,8(R1)
         L     R4,0(R2)
         L     R2,12(R1)
         L     R5,0(R2)
         C     R4,=F'999'
         BH    BADPARM
         C     R5,=F'999'
         BH    BADPARM
         ST    R4,GBX
         ST    R5,GBY
         L     R6,GAY
         ST    R6,GACY
FILLLOOP DS    0H
         L     R4,GAX
         L     R5,GACY
         LA    R9,X'21'
         BAL   R10,EMITXY
         L     R4,GBX
         L     R5,GACY
         LA    R9,X'81'
         BAL   R10,EMITXY
         L     R6,GACY
         LA    R6,8(R6)
         ST    R6,GACY
         C     R6,GBY
         BNH   FILLLOOP
         B     CHKRC
* GETXY: R1 parm list -> R4=x R5=y validated; return R10
GETXY    DS    0H
         L     R2,0(R1)
         L     R4,0(R2)
         L     R2,4(R1)
         L     R5,0(R2)
         C     R4,=F'999'
         BH    BADPARM
         C     R5,=F'999'
         BH    BADPARM
         BR    R10
* EMITXY: R9=op R4=x R5=y page units; clamps 0..999; return R10
EMITXY   DS    0H
         ST    R10,EMRET
         LTR   R4,R4
         BNL   EMX1
         SR    R4,R4
EMX1     C     R4,=F'999'
         BNH   EMX2
         LA    R4,999
EMX2     LTR   R5,R5
         BNL   EMY1
         SR    R5,R5
EMY1     C     R5,=F'999'
         BNH   EMY2
         LA    R5,999
EMY2     ST    R4,GCURX
         ST    R5,GCURY
         BAL   R10,MAPXY
         STC   R9,OPBUF
         MVI   OPBUF+1,X'04'
         STH   R4,OPBUF+2
         STH   R5,OPBUF+4
         LA    R2,OPBUF
         LA    R3,6
         BAL   R10,APPEND
         L     R10,EMRET
         BR    R10
CHKRC    DS    0H
         L     R13,4(R13)
         L     R14,12(R13)
         LM    R0,R12,20(R13)
         BR    R14
NOTINIT  LA    R15,4
         L     R13,4(R13)
         L     R14,12(R13)
         LM    R0,R12,20(R13)
         BR    R14
BADPARM  LA    R15,8
         L     R13,4(R13)
         L     R14,12(R13)
         LM    R0,R12,20(R13)
         BR    R14
         LTORG
MAPXY    DS    0H
         LR    R3,R4
         M     R2,=F'7'
         D     R2,=F'10'
         LR    R4,R3
         S     R4,=F'350'
         LR    R3,R5
         M     R2,=F'38'
         D     R2,=F'100'
         LR    R5,R3
         S     R5,=F'190'
         BR    R10
         LTORG
APPEND   DS    0H
         L     R8,GLEN
         LR    R15,R8
         AR    R15,R3
         C     R15,=F'4096'
         BH    APPFULL
         LA    R15,GBUF
         AR    R15,R8
         BCTR  R3,0
         EX    R3,APPMVC
         LA    R3,1(R3)
         AR    R8,R3
         ST    R8,GLEN
         SR    R15,R15
         BR    R10
APPMVC   MVC   0(0,R15),0(R2)
APPFULL  LA    R15,12
         BR    R10
         LTORG
FLUSH    DS    0H
         ST    R10,FLRET
         OPEN  (GDCB,OUTPUT)
         CLI   GCLR,X'01'
         BNE   FLNOTCLR
         LA    R2,CLRREC
         LA    R3,2
         BAL   R10,PRHEX
FLNOTCLR DS    0H
         L     R3,GTLEN
         LTR   R3,R3
         BZ    FLNOTXT
         LA    R3,5(R3)
         LA    R2,GTEXT
         BAL   R10,PRHEX
FLNOTXT  DS    0H
         L     R3,GLEN
         LTR   R3,R3
         BZ    FLDONE
         LA    R4,21(R3)
         STCM  R4,3,PHDR+1
         STH   R3,PHDR+16
         MVC   GREC(22),PHDR
         LA    R2,GREC+22
         L     R3,GLEN
         LA    R4,GBUF
         L     R5,GLEN
         MVCL  R2,R4
         L     R3,GLEN
         LA    R3,22(R3)
         LA    R2,GREC
         BAL   R10,PRHEX
         B     FLDONE
FLDONE   DS    0H
         CLOSE (GDCB)
         XC    GLEN,GLEN
         XC    GTLEN,GTLEN
         MVI   GCLR,X'00'
         L     R10,FLRET
         SR    R15,R15
         BR    R10
PRHEX    DS    0H
         ST    R10,PHRET
         ST    R2,PHSRC
         ST    R3,PHLEN
         MVI   GLINE,C' '
         MVC   GLINE+1(132),GLINE
         LA    R7,GLINE+1
PHLOOP   L     R5,PHLEN
         LTR   R5,R5
         BNP   PHDONE
         LA    R6,60
         CR    R5,R6
         BNL   PHFULL
         LR    R6,R5
PHFULL   DS    0H
         L     R4,PHSRC
         LR    R8,R6
PHBYTE   DS    0H
         UNPK  GHEX(3),0(2,R4)
         TR    GHEX(2),HEXTAB-240
         MVC   0(2,R7),GHEX
         LA    R7,2(R7)
         LA    R4,1(R4)
         BCT   R8,PHBYTE
         ST    R4,PHSRC
         L     R5,PHLEN
         SR    R5,R6
         ST    R5,PHLEN
         C     R6,=F'60'
         BL    PHDONE
         PUT   GDCB,GLINE
         MVI   GLINE,C' '
         MVC   GLINE+1(132),GLINE
         LA    R7,GLINE+1
         B     PHLOOP
PHDONE   DS    0H
         PUT   GDCB,GLINE
         L     R10,PHRET
         BR    R10
         LTORG
TRIGTAB  DS    0H
         DC    H'1000',H'0'
         DC    H'985',H'174'
         DC    H'940',H'342'
         DC    H'866',H'500'
         DC    H'766',H'643'
         DC    H'643',H'766'
         DC    H'500',H'866'
         DC    H'342',H'940'
         DC    H'174',H'985'
         DC    H'0',H'1000'
         DC    H'-174',H'985'
         DC    H'-342',H'940'
         DC    H'-500',H'866'
         DC    H'-643',H'766'
         DC    H'-766',H'643'
         DC    H'-866',H'500'
         DC    H'-940',H'342'
         DC    H'-985',H'174'
         DC    H'-1000',H'0'
         DC    H'-985',H'-174'
         DC    H'-940',H'-342'
         DC    H'-866',H'-500'
         DC    H'-766',H'-643'
         DC    H'-643',H'-766'
         DC    H'-500',H'-866'
         DC    H'-342',H'-940'
         DC    H'-174',H'-985'
         DC    H'0',H'-1000'
         DC    H'174',H'-985'
         DC    H'342',H'-940'
         DC    H'500',H'-866'
         DC    H'643',H'-766'
         DC    H'766',H'-643'
         DC    H'866',H'-500'
         DC    H'940',H'-342'
         DC    H'985',H'-174'
         DC    H'1000',H'0'
GSAVE    DS    18F
GINIT    DC    X'00'
         DS    0F
GCURX    DC    F'0'
GCURY    DC    F'0'
GCOL     DC    F'0'
GLEN     DC    F'0'
FLRET    DC    F'0'
PHRET    DC    F'0'
PHSRC    DC    F'0'
PHLEN    DC    F'0'
GTLEN    DC    F'0'
GSEGN    DC    F'0'
GSEGID   DC    F'0'
GAX      DC    F'0'
GAY      DC    F'0'
GBX      DC    F'0'
GBY      DC    F'0'
GACY     DC    F'0'
GARAD    DC    F'0'
GAIDX    DC    F'0'
GATYP    DC    F'0'
EMRET    DC    F'0'
GSEGTAB  DS    8F
GCLR     DC    X'00'
CLRREC   DC    X'F5C3'
         DS    0H
PHDR     DC    X'F300000F1000C000700CC7C4C4D47468000000000000'
GTEXT    DS    CL80
ADRTAB   DC    X'40C1C2C3C4C5C6C7C8C94A4B4C4D4E4F50'
         DC    X'D1D2D3D4D5D6D7D8D95A5B5C5D5E5F6061'
         DC    X'62E2E3E4E5E6E7E8E96A6B6C6D6E6FF0F1'
         DC    X'F2F3F4F5F6F7F8F97A7B7C7D7E7F'
         DS    0F
OPBUF    DS    CL16
GHEX     DS    CL4
GLINE    DS    CL133
HEXTAB   DC    C'0123456789ABCDEF'
         DC    240C' '
GDCB     DCB   DDNAME=SYSPRINT,DSORG=PS,MACRF=PM,RECFM=FBA,            X
               LRECL=133,BLKSIZE=133
GREC     DS    CL4120
GBUF     DS    CL4096
         LTORG
         END
