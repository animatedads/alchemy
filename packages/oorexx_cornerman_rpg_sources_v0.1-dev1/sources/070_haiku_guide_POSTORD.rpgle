     FORDERS    UF   E           K DISK
     FCUSTOMER  UF   E           K DISK
     FITEM      UF   E           K DISK
     DTMP              S             13 4 P
     DNEWBAL           S             11 2 P
     DAMT              S              9 2 P
     C                   READ      ORDERS                                 90
     C           *IN90     DOWEQ     '0'
     C           STATUS    IFEQ      *BLANKS
     C                     EXSR      PROC
     C                     END
     C                   READ      ORDERS                                 90
     C                     ENDDO
     C                   SETON                                        LR
     C           PROC      BEGSR
     C           OCUST         CHAIN     CUSTOMER                           40
     C           *IN40     IFEQ      '1'
     C                     MOVEL     'C'           STATUS
     C                     GOTO      DONE
     C                     END
     C           OITEM         CHAIN     ITEM                               41
     C           *IN41     IFEQ      '1'
     C                     MOVEL     'I'           STATUS
     C                     GOTO      DONE
     C                     END
     C           QTY       IFLE      0
     C                     MOVEL     'Q'           STATUS
     C                     GOTO      DONE
     C                     END
     C           ONHAND    IFLT      QTY
     C                     MOVEL     'S'           STATUS
     C                     GOTO      DONE
     C                     END
     C                     MULT      PRICE         TMP
     C           QTY       IFGE      100
     C                     MULT      0.95          TMP
     C                     END
     C                     Z-ADD(H)  TMP           AMT
     C                     Z-ADD     BALANCE       NEWBAL
     C                     ADD       AMT           NEWBAL
     C           NEWBAL    IFGT      LIMIT
     C                     MOVEL     'L'           STATUS
     C                     GOTO      DONE
     C                     END
     C                     MOVEL     'P'           STATUS
     C                     Z-ADD     AMT           AMOUNT
     C                     SUB       QTY           ONHAND
     C                     ADD       AMT           BALANCE
     C                     UPDAT     ITEM
     C                     UPDAT     CUSTOMER
     C           DONE      TAG
     C           STATUS    IFNE      'P'
     C                     Z-ADD     0             AMOUNT
     C                     END
     C                     UPDAT     ORDERS
     C                     ENDSR
