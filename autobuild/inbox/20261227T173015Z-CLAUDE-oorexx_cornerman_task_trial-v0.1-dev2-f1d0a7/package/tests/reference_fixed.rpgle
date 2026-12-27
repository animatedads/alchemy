/* CRTBNDRPG: ORDERPRC */
     D Qty             S              5P 0
     D Price           S              7P 2
     D Class           S              1A
     D Total           S             11P 2
     D Status          S              1A
     D Gross           S             15P 2
     D Net             S             15P 2
     C     *ENTRY        PLIST
     C                   PARM                    Qty
     C                   PARM                    Price
     C                   PARM                    Class
     C                   PARM                    Total
     C                   PARM                    Status
     C                   EVAL      Total = 0
     C                   EVAL      Status = 'E'
     C                   IF        Qty > 0 AND Price >= 0
     C                   EVAL      Gross = Qty * Price
     C                   EVAL      Net = Gross
     C                   IF        Class = 'A' AND Gross >= 1000
     C                   EVAL(H)   Net = Gross * 0.9
     C                   ELSE
     C                   IF        Class = 'A' OR (Class = 'B' AND
     C                             Gross >= 1000)
     C                   EVAL(H)   Net = Gross * 0.95
     C                   ENDIF
     C                   ENDIF
     C                   IF        Net > 999999999.99
     C                   EVAL      Status = 'O'
     C                   ELSE
     C                   EVAL      Total = Net
     C                   EVAL      Status = ' '
     C                   ENDIF
     C                   ENDIF
     C                   EVAL      *INLR = *ON
