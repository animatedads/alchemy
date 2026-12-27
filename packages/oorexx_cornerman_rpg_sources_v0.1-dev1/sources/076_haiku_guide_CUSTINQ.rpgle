     FCUSTOMER  IF   E           K DISK
     FCUSTINQD  CF   E             WORKSTN
     C     *IN03         DOWEQ     '0'
     C                   WRITE     CUSTR1
     C                   READ      CUSTR1
     C     *IN03         IFEQ      '0'
     C     CUSNO         CHAIN     CUSTOMER                           40
     C     *IN40         IFEQ      '1'
     C                   MOVE      *BLANKS       CNAME
     C                   Z-ADD     0             CBAL
     C                   Z-ADD     0             CCRED
     C                   ELSE
     C                   MOVE      NAME          CNAME
     C                   Z-ADD     BALANCE       CBAL
     C                   Z-ADD     LIMIT         CCRED
     C                   SUB       BALANCE       CCRED
     C                   END
     C                   END
     C                   ENDDO
     C                   SETON                                        LR
