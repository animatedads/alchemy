     FORDERS    UF   E           K DISK
     FCUSTOMER  UF   E           K DISK
     FITEM      UF   E           K DISK
     D GROSS           S             15P 4
     D AMT             S             15P 2
     C                   READ      ORDERS                                 90
     C                   DOW       *IN90 = *OFF
     C                   IF        STATUS = ' '
     C                   EXSR      POST
     C                   ENDIF
     C                   READ      ORDERS                                 90
     C                   ENDDO
     C                   EVAL      *INLR = *ON
     C     POST          BEGSR
     C                   EVAL      AMOUNT = 0
     C     OCUST         CHAIN     CUSTOMER                           91
     C     OITEM         CHAIN     ITEM                               92
     C                   SELECT
     C                   WHEN      *IN91 = *ON
     C                   EVAL      STATUS = 'C'
     C                   WHEN      *IN92 = *ON
     C                   EVAL      STATUS = 'I'
     C                   WHEN      QTY <= 0
     C                   EVAL      STATUS = 'Q'
     C                   WHEN      ONHAND < QTY
     C                   EVAL      STATUS = 'S'
     C                   OTHER
     C                   EVAL      GROSS = QTY * PRICE
     C                   IF        QTY >= 100
     C                   EVAL      GROSS = GROSS * 0.95
     C                   ENDIF
     C                   EVAL(H)   AMT = GROSS
     C                   IF        BALANCE + AMT > LIMIT
     C                               OR AMT > 9999999.99
     C                   EVAL      STATUS = 'L'
     C                   ELSE
     C                   EVAL      STATUS = 'P'
     C                   EVAL      AMOUNT = AMT
     C                   EVAL      ONHAND = ONHAND - QTY
     C                   EVAL      BALANCE = BALANCE + AMT
     C                   UPDATE    ITEMR
     C                   UPDATE    CUSTR
     C                   ENDIF
     C                   ENDSL
     C                   UPDATE    ORDERR
     C                   ENDSR
