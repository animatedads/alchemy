/* payroll.clp - Control Language calls RPG III, for three employees; RPG looks up the tax rate in an array behind its source.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
PGM
DCL &HOURS *DEC (5 2)
DCL &RATE *DEC (5 2) VALUE(12.50)
DCL &NET *DEC (7 2)
DCL &I *INT
DOFOR &I 1 3
  CHGVAR &HOURS (&I * 20.5)
  CALL PAY (&HOURS &RATE &NET)
  SNDPGMMSG MSG('Net pay for' *BCAT %CHAR(&HOURS) *BCAT 'hours:' *BCAT %CHAR(&NET))
ENDDO
ENDPGM
/* CRTRPGPGM: PAY */
     E                    LIMIT   3   3  5 0ARATES   3 3
     C           *ENTRY    PLIST
     C                     PARM           HOURS   52
     C                     PARM           RATE    52
     C                     PARM           NET     72
      * more than 40 hours are paid one and a half times
     C           HOURS     MULT RATE      GROSS   72H
     C           HOURS     IFGT 40
     C           HOURS     SUB  40        EXTRA   52
     C           EXTRA     MULT RATE      BONUS   72
     C           BONUS     DIV  2         BONUS     H
     C                     ADD  BONUS     GROSS
     C                     ENDIF
      * the first limit that is not below the gross pay has the rate
     C                     Z-ADDGROSS     KEY     50
     C                     Z-ADD1         X       30
     C           KEY       LOKUPLIMIT,X              21  21
     C   21      GROSS     MULT RATES,X   TAX     72H
     C  N21                Z-ADD0         TAX
     C           GROSS     SUB  TAX       NET
     C                     ADD  1         COUNT   30
     C           COUNT     COMP 3                        22
     C   22      'THIRD'   DSPLY
     C                     RETRN
**
003001000060020099999300
