      * PAY - pay for hours at a rate, with time and a half after 40
     D HOURS           S              5P 2 INZ(41)
     D RATE            S              5P 2 INZ(10)
     D GROSS           S              9P 2
     D OVER            S              5P 2
     C                   EVAL      GROSS = HOURS * RATE
     C                   IF        HOURS > 40
     C                   EVAL      OVER = HOURS - 40
     C                   EVAL      GROSS += OVER * RATE / 2
     C                   ENDIF
     C                   CALL      'SHOW'
     C                   PARM                    GROSS
     C                   SETON                                        LR
