     FCUSTINQD  CF   E             WORKSTN
     FCUSTOMER  IF   E           K DISK
     C                   DOU       *IN03
     C                   EXFMT     INQ
     C                   IF        *IN03
     C                   LEAVE
     C                   ENDIF
     C                   EVAL      MSG = ' '
     C                   EVAL      DNAME = ' '
     C                   EVAL      DBAL = 0
     C                   EVAL      DCRED = 0
     C     NUMB          CHAIN     CUSTOMER                           91
     C                   IF        *IN91
     C                   EVAL      MSG = 'Customer not found'
     C                   ELSE
     C                   EVAL      DNAME = NAME
     C                   EVAL      DBAL = BALANCE
     C                   EVAL      DCRED = LIMIT - BALANCE
     C                   ENDIF
     C                   ENDDO
     C                   EVAL      *INLR = *ON
