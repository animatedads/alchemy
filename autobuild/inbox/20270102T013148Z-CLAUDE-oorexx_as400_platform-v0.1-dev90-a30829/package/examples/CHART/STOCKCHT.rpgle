      * stockcht.rpgle - RPG IV: the value of each item in STOCK as a chart, with GDDM.
      *   rexx as400.rex FOLDER attach examples/SHOP; ... attach examples/CHART SHOP; run "CALL SHOP/STOCKRUN"
      * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
     FSTOCK     IF   E           K DISK
     D                 DS
     D  N1                     1      4B 0
     D  N2                     5      8B 0
     D  KIND                   9     12B 0
     D  KEY                   13     16B 0
     D  CNT                   17     20B 0
     D NAME            S              8
     D SET             S              8
     D X               S              7  2
     D Y               S              7  2
     D W               S              7  2
     D H               S              7  2
     D X2              S              7  2
     D Y2              S              7  2
     D TXT             S             32
     D VAL             S              9  2 DIM(8)
     D WHO             S              8    DIM(8)
     D WH              S              3    DIM(8)
     D I               S              3  0
     D N               S              3  0
     D TOP             S              9  2
     C                   READ      STOCK                                  90
     C                   DOW       *IN90 = *OFF AND N < 8
     C                   EVAL      N = N + 1
     C                   EVAL      VAL(N) = ONHAND * PRICE
     C                   EVAL      WHO(N) = ITEM
     C                   EVAL      WH(N) = WAREHOUSE
     C                   IF        VAL(N) > TOP
     C                   EVAL      TOP = VAL(N)
     C                   ENDIF
     C                   READ      STOCK                                  90
     C                   ENDDO
     C                   EVAL      NAME = 'FSINIT'
     C                   EXSR      CALL0
     C                   EVAL      SET = 'ADMUWCSP'
     C                   EVAL      N2 = 65
     C                   EXSR      LOADST
     C                   EVAL      SET = 'ADMUWTRP'
     C                   EVAL      N2 = 66
     C                   EXSR      LOADST
     C                   EVAL      NAME = 'GSWIN'
     C                   EVAL      X = 0
     C                   EVAL      X2 = 100
     C                   EVAL      Y = 0
     C                   EVAL      Y2 = 53
     C                   CALL      'GDDM'
     C                   PARM                    NAME
     C                   PARM                    X
     C                   PARM                    X2
     C                   PARM                    Y
     C                   PARM                    Y2
     C                   EVAL      NAME = 'GSCM'
     C                   EVAL      N1 = 3
     C                   EXSR      CALL1
     C                   EVAL      NAME = 'GSCS'
     C                   EVAL      N1 = 65
     C                   EXSR      CALL1
     C                   EVAL      NAME = 'GSCOL'
     C                   EVAL      N1 = 5
     C                   EXSR      CALL1
     C                   EVAL      NAME = 'GSCB'
     C                   EVAL      X = 4.4
     C                   EVAL      Y = 6.6
     C                   EXSR      CALL2
     C                   EVAL      X = 22
     C                   EVAL      Y = 45
     C                   EVAL      TXT = 'Value of the stock'
     C                   EXSR      DRAWTX
     C                   EVAL      NAME = 'GSCS'
     C                   EVAL      N1 = 66
     C                   EXSR      CALL1
     C                   EVAL      NAME = 'GSCB'
     C                   EVAL      X = 2.4
     C                   EVAL      Y = 3.2
     C                   EXSR      CALL2
     C                   DO        N             I
     C                   EVAL      H = VAL(I) / TOP * 30
     C                   EVAL      X = 10 + (I - 1) * 22
     C                   EVAL      Y = 9
     C                   IF        WH(I) = 'GLA'
     C                   EVAL      N1 = 4
     C                   EVAL      N2 = 0
     C                   ELSE
     C                   EVAL      N1 = 6
     C                   EVAL      N2 = 11
     C                   ENDIF
     C                   EVAL      W = 14
     C                   EXSR      BAR
     C                   EVAL      NAME = 'GSCOL'
     C                   EVAL      N1 = 7
     C                   EXSR      CALL1
     C                   EVAL      X = 10 + (I - 1) * 22
     C                   EVAL      Y = 4
     C                   EVAL      TXT = WHO(I)
     C                   EXSR      DRAWTX
     C                   EVAL      X = 10 + (I - 1) * 22
     C                   EVAL      Y = H + 10
     C                   EVAL      TXT = %TRIM(%EDITC(VAL(I):'1'))
     C                   EXSR      DRAWTX
     C                   ENDDO
     C                   EVAL      NAME = 'GSCOL'
     C                   EVAL      N1 = 7
     C                   EXSR      CALL1
     C                   EVAL      NAME = 'GSMOVE'
     C                   EVAL      X = 6
     C                   EVAL      Y = 9
     C                   EXSR      CALL2
     C                   EVAL      NAME = 'GSLINE'
     C                   EVAL      X = 97
     C                   EVAL      Y = 9
     C                   EXSR      CALL2
     C                   EVAL      NAME = 'GSCM'
     C                   EVAL      N1 = 0
     C                   EXSR      CALL1
     C                   EVAL      X = 6
     C                   EVAL      Y = 0.5
     C                   EVAL      TXT = 'F3=Exit'
     C                   EXSR      DRAWTX
     C                   EVAL      NAME = 'ASREAD'
     C                   CALL      'GDDM'
     C                   PARM                    NAME
     C                   PARM                    KIND
     C                   PARM                    KEY
     C                   PARM                    CNT
     C                   EVAL      NAME = 'FSTERM'
     C                   EXSR      CALL0
     C                   EVAL      *INLR = *ON
     C     CALL0         BEGSR
     C                   CALL      'GDDM'
     C                   PARM                    NAME
     C                   ENDSR
     C     CALL1         BEGSR
     C                   CALL      'GDDM'
     C                   PARM                    NAME
     C                   PARM                    N1
     C                   ENDSR
     C     CALL2         BEGSR
     C                   CALL      'GDDM'
     C                   PARM                    NAME
     C                   PARM                    X
     C                   PARM                    Y
     C                   ENDSR
     C     LOADST        BEGSR
     C                   EVAL      NAME = 'GSLSS'
     C                   EVAL      N1 = 2
     C                   CALL      'GDDM'
     C                   PARM                    NAME
     C                   PARM                    N1
     C                   PARM                    SET
     C                   PARM                    N2
     C                   ENDSR
     C     DRAWTX        BEGSR
     C                   EVAL      NAME = 'GSCHAR'
     C                   EVAL      N1 = %LEN(%TRIMR(TXT))
     C                   CALL      'GDDM'
     C                   PARM                    NAME
     C                   PARM                    X
     C                   PARM                    Y
     C                   PARM                    N1
     C                   PARM                    TXT
     C                   ENDSR
     C     BAR           BEGSR
     C                   EVAL      NAME = 'GSCOL'
     C                   EXSR      CALL1
     C                   EVAL      N1 = N2
     C                   EVAL      NAME = 'GSPAT'
     C                   EXSR      CALL1
     C                   EVAL      NAME = 'GSAREA'
     C                   EVAL      N1 = 1
     C                   EXSR      CALL1
     C                   EVAL      X2 = X
     C                   EVAL      Y2 = Y
     C                   EVAL      NAME = 'GSMOVE'
     C                   EXSR      CALL2
     C                   EVAL      NAME = 'GSLINE'
     C                   EVAL      X = X2 + W
     C                   EXSR      CALL2
     C                   EVAL      NAME = 'GSLINE'
     C                   EVAL      Y = Y2 + H
     C                   EXSR      CALL2
     C                   EVAL      NAME = 'GSLINE'
     C                   EVAL      X = X2
     C                   EXSR      CALL2
     C                   EVAL      NAME = 'GSENDA'
     C                   EXSR      CALL0
     C                   ENDSR
