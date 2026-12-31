      * order.rpgle - RPG IV with a display file: EXFMT, command keys, fields in and out.
      * The screen is not in the program.  Without a workstation each format that is shown is a line of the output,
      * and each answer is a line of the input.
      * Run:  rexx asm.rex run examples/order.rpgle --stdin < examples/order.in
     FCUSTSCR   CF   E             WORKSTN
     D TOTAL           S              9  2
     C                   EVAL      NAME = 'Smith'
     C                   EVAL      QTY = 2
     C                   DOU       *IN03
     C                   EXFMT     ORDER
     C                   IF        NOT *IN03
     C                   EVAL      TOTAL = QTY * PRICE
     C                   EVAL      MSG = 'Total ' + %CHAR(TOTAL)
     C                   EVAL      *IN40 = (QTY > 9)
     C                   ENDIF
     C                   ENDDO
     C                   WRITE     BYE
     C                   SETON                                        LR
/* CRTDSPF: CUSTSCR */
     A                                      DSPSIZ(24 80 *DS3)
     A                                      CA03(03 'Exit')
     A          R ORDER
     A                                      CF05(05 'Refresh')
     A                                  1 30'Order entry'
     A            NAME          10A  B  3 12
     A            QTY            3S 0B  4 12
     A            PRICE          7Y 2I  5 12
     A  40        MSG           30A  O  7  2
     A          R BYE
     A                                 10 10'Goodbye'
