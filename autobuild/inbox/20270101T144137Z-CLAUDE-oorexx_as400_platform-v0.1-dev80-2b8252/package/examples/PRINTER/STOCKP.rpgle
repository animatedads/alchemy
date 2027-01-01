     FSTOCK     IF   E           K DISK
     FSTOCKR    O    E             PRINTER OFLIND(*IN90)
     C     *LOVAL        SETLL     STOCKF
     C                   EVAL      *IN90 = *ON
     C                   READ      STOCKF                                 99
     C                   DOW       NOT *IN99
     C                   IF        *IN90
     C                   WRITE     HEAD
     C                   EVAL      *IN90 = *OFF
     C                   ENDIF
     C                   EVAL      VALUE = QTY * PRICE
     C                   EVAL      SUM = SUM + VALUE
     C                   EVAL      *IN40 = QTY < 10
     C                   WRITE     LINE
     C                   READ      STOCKF                                 99
     C                   ENDDO
     C                   WRITE     TOTAL
     C                   EVAL      *INLR = *ON
