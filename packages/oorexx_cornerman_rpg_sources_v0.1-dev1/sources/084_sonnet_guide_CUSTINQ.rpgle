     FCUSTINQD  CF   E             WORKSTN
     FCUSTOMER  IF   E           K DISK
     C                   EXFMT     INQ
     C                   DOW       *IN03 = *OFF
     C     CUSTIN        CHAIN     CUSTOMER                           91
     C                   EVAL      *IN40 = NOT *IN91
     C                   EVAL      *IN41 = *IN91
     C                   IF        *IN40 = *ON
     C                   EVAL      CREDIT = LIMIT - BALANCE
     C                   ENDIF
     C                   EXFMT     INQ
     C                   ENDDO
     C                   EVAL      *INLR = *ON
