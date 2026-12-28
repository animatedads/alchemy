      * MAINT - customer maintenance on the screen CUSTMNT: RPG IV
     FCUSTMNT   CF   E             WORKSTN
     C                   EVAL      CUST# = 1042
     C                   EVAL      NAME = 'Smith'
     C                   EVAL      BALANCE = 1250.5
     C                   EVAL      LIMIT = 1000
     C                   DOU       *IN03
     C                   EVAL      *IN40 = (BALANCE > LIMIT)
     C                   EXFMT     CUSTREC
     C                   SELECT
     C                   WHEN      *IN03
     C                   LEAVE
     C                   WHEN      *IN06
     C                   EVAL      CUST# = CUST# + 1
     C                   EVAL      NAME = ' '
     C                   EVAL      BALANCE = 0
     C                   EVAL      MSG = 'New customer'
     C                   OTHER
     C                   EVAL      MSG = 'Kept: ' + NAME
     C                   ENDSL
     C                   ENDDO
     C                   EXFMT     CONFIRM
     C     ANSWER        DSPLY
     C                   SETON                                        LR
