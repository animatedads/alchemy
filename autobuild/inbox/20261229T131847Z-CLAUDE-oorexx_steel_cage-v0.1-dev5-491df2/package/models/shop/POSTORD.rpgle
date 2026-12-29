     FORDERS    UF   E           K DISK
     FCUSTOMER  UF   E           K DISK
     FITEM      UF   E           K DISK
     D AMT             S             13P 2
     C                   READ      ORDERS                                 90
     C                   DOW       *IN90 = *OFF
     C                   IF        STATUS = ' '
     C                   EVAL      AMOUNT = 0
     C                   EVAL      STATUS = ' '
     C     OCUST         CHAIN     CUSTOMER                           91
     C     OITEM         CHAIN     ITEM                               92
     C                   SELECT
     C                   WHEN      *IN91
     C                   EVAL      STATUS = 'C'
     C                   WHEN      *IN92
     C                   EVAL      STATUS = 'I'
     C                   WHEN      QTY <= 0
     C                   EVAL      STATUS = 'Q'
     C                   WHEN      ONHAND < QTY
     C                   EVAL      STATUS = 'S'
     C                   OTHER
     C                   EVAL      AMT = QTY * PRICE
     C                   IF        QTY >= 100
     C                   EVAL(H)   AMT = QTY * PRICE * 0.95
     C                   ENDIF
     C                   IF        BALANCE + AMT > LIMIT
     C                   EVAL      STATUS = 'L'
     C                   ELSE
     C                   EVAL      STATUS = 'P'
     C                   EVAL      AMOUNT = AMT
     C                   EVAL      ONHAND = ONHAND - QTY
     C                   EVAL      BALANCE = BALANCE + AMT
     C                   UPDATE    CUSTR
     C                   UPDATE    ITEMR
     C                   ENDIF
     C                   ENDSL
     C                   UPDATE    ORDERR
     C                   ENDIF
     C                   READ      ORDERS                                 90
     C                   ENDDO
     C                   EVAL      *INLR = *ON
