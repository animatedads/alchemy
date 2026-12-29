      * picks.rpgle - RPG IV with a subfile: a list on the screen, typed into, and read back with READC.
      * The records of the subfile are kept by the job; the pages are the workstation's.
      * Without a workstation the list is lines of the output, and an answer is a line of the input:
      *   ENTER; 2:QTY=5; 4:QTY=1     the quantity of the records 2 and 4 was typed
      * Run:  rexx asm.rex run examples/picks.rpgle --stdin < examples/picks.in
     FPICKSCR   CF   E             WORKSTN SFILE(LINE:RRN)
     D RRN             S              4  0
     D SUM             S              7  0
     D N               S              3  0
     C                   EVAL      *IN50 = *ON
     C                   WRITE     HEAD
     C                   EVAL      *IN50 = *OFF
     C                   FOR       N = 1 TO 5
     C                   EVAL      RRN = N
     C                   EVAL      ITEM = 'Item ' + %CHAR(N)
     C                   EVAL      QTY = 0
     C                   WRITE     LINE
     C                   ENDFOR
     C                   DOU       *IN03
     C                   EVAL      *IN51 = *ON
     C                   EXFMT     HEAD
     C                   IF        NOT *IN03
     C                   READC     LINE
     C                   DOW       NOT %EOF
     C                   EVAL      SUM = SUM + QTY
     C                   EVAL      ITEM = %TRIM(ITEM) + ' *'
     C                   UPDATE    LINE
     C                   READC     LINE
     C                   ENDDO
     C                   EVAL      TOTAL = SUM
     C                   ENDIF
     C                   ENDDO
     C     3             CHAIN     LINE
     C                   IF        %FOUND
     C     ITEM          DSPLY
     C                   ENDIF
     C                   SETON                                        LR
/* CRTDSPF: PICKSCR */
     A                                      DSPSIZ(24 80 *DS3)
     A                                      CA03(03 'Exit')
     A          R LINE                      SFL
     A            ITEM          12A  O  5  4
     A            QTY            3S 0B  5 20
     A          R HEAD                      SFLCTL(LINE)
     A                                      SFLSIZ(0005) SFLPAG(0005)
     A  50                                  SFLCLR
     A  51                                  SFLDSP
     A  51                                  SFLDSPCTL
     A                                      PAGEDOWN(26)
     A                                  1 30'Pick list'
     A            TOTAL          7S 0O  3 20
