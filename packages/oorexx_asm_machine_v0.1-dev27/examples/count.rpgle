      * count.rpgle - RPG IV in fixed form: integers, FOR, ELSEIF, += and %CHAR
     H DFTACTGRP(*NO)
     D I               S             10I 0
     D SMALL           S              5I 0 INZ(-7)
     D TOTAL           S             10I 0
     D PRICE           S              7P 2 INZ(-1250.5)
     D NOTHING         S              5P 2 INZ(*ZEROS)
     D BLANK           S              4A   INZ(*BLANKS)
     D LINE            S             40A
     C                   FOR       I = 1 TO 5
     C                   IF        I = 2
     C                   EVAL      TOTAL += 100
     C                   ELSEIF    I = 4
     C                   EVAL      TOTAL -= 1
     C                   ELSE
     C                   EVAL      TOTAL += I
     C                   ENDIF
     C                   ENDFOR
     C                   EVAL      LINE = 'TOTAL ' + %CHAR(TOTAL)
     C     LINE          DSPLY
     C                   FOR       I = 10 DOWNTO 4 BY 3
     C                   EVAL      LINE = %CHAR(I) + ' ' + %CHAR(SMALL * I)
     C     LINE          DSPLY
     C                   ENDFOR
     C                   EVAL      LINE = %CHAR(PRICE) + '[' + BLANK + ']'
     C                                  + %CHAR(NOTHING) + '|' + %CHAR(I)
     C     LINE          DSPLY
     C                   SETON                                        LR
