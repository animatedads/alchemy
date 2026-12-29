      * quote.rpgle - RPG IV: definitions, expressions and built-in functions.  Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
     H DEBUG
     D Price           S              7P 2 INZ(19.99)
     D Qty             S              3P 0 INZ(12)
     D Total           S              9P 2
     D Name            S             10A   INZ('widget')
     D Msg             S             30A
     D Limit           C                   CONST(200)
     D Tab             S              3P 0 DIM(4)
     D I               S              3P 0
     D                 DS
     D  Code                   1      6A
     D  Part                   1      2A
     D  Num                           4S 0 INZ(42)
     C                   EVAL      Total = Price * Qty
     C     Total         DSPLY
     C                   IF        Total > Limit AND NOT (Qty = 0)
     C                   EVAL(H)   Total = Total / 7
     C                   ENDIF
     C     Total         DSPLY
     C                   EVAL      Msg = %TRIM(Name) + ': ' +
     C                                   %EDITC(Total:'J') + '!'
     C     Msg           DSPLY
     C                   DOW       I < %ELEM(Tab)
     C                   EVAL      I = I + 1
     C                   EVAL      Tab(I) = I * I
     C                   ENDDO
     C                   EVAL      Code = 'AB' + %SUBST(Name:2:3)
     C     Code          DSPLY
     C     Part          DSPLY
     C                   EVAL      Num = Num + Tab(4) + %LEN(%TRIM(Name))
     C     Num           DSPLY
     C                   SELECT
     C                   WHEN      Num > 100
     C     'big'         DSPLY
     C                   WHEN      Num = 64 OR *IN01
     C     'sixty-four'  DSPLY
     C                   OTHER
     C     'other'       DSPLY
     C                   ENDSL
     C                   EVAL      *INLR = *ON
