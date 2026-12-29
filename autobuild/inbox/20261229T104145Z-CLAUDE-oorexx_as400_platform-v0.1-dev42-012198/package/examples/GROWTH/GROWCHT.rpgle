      * growcht.rpgle - RPG IV draws its own machine, with GDDM on a 5292:
      * bars: lines of ooRexx; line: checks that pass; from the file GROWTH.
      * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
      * How GDDM is called: examples/CHART (lane screen-designer).
     FGROWTH    IF   E           K DISK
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
     D TXT             S             40
     D VER             S              4    DIM(12)
     D LIN             S              6  0 DIM(12)
     D CHK             S              5  0 DIM(12)
     D NEW             S             12    DIM(12)
     D I               S              3  0
     D N               S              3  0
     D BIG             S              9  2
     D TOP             S              9  2
     D STEP            S              7  2
     C                   READ      GROWTH                                 90
     C                   DOW       *IN90 = *OFF AND N < 12
     C                   EVAL      N = N + 1
     C                   EVAL      VER(N) = VERSION
     C                   EVAL      LIN(N) = LINES
     C                   EVAL      CHK(N) = CHECKS
     C                   EVAL      NEW(N) = NEWS
     C                   IF        LINES > BIG
     C                   EVAL      BIG = LINES
     C                   ENDIF
     C                   IF        CHECKS > TOP
     C                   EVAL      TOP = CHECKS
     C                   ENDIF
     C                   READ      GROWTH                                 90
     C                   ENDDO
     C                   EVAL      STEP = 88 / N
     C                   EVAL      NAME = 'FSINIT'
     C                   EXSR      CALL0
     C                   EVAL      SET = 'ADMUWCSP'
     C                   EVAL      N2 = 65
     C                   EXSR      LOADST
     C                   EVAL      SET = 'ADMUWSRP'
     C                   EVAL      N2 = 66
     C                   EXSR      LOADST
     C                   EVAL      X = 0
     C                   EVAL      X2 = 100
     C                   EVAL      Y = 0
     C                   EVAL      Y2 = 53
     C                   EVAL      NAME = 'GSWIN'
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
     C                   EVAL      X = 4.0
     C                   EVAL      Y = 6.0
     C                   EXSR      CALL2
     C                   EVAL      X = 14
     C                   EVAL      Y = 46.5
     C                   EVAL      TXT = 'The growth of AlchemyOS4'
     C                   EXSR      DRAWTX
     C                   EVAL      NAME = 'GSCS'
     C                   EVAL      N1 = 66
     C                   EXSR      CALL1
     C                   EVAL      NAME = 'GSCB'
     C                   EVAL      X = 1.9
     C                   EVAL      Y = 2.7
     C                   EXSR      CALL2
     C                   EVAL      X = 14
     C                   EVAL      Y = 42.3
     C                   EVAL      W = 3
     C                   EVAL      H = 1.8
     C                   EVAL      N1 = 4
     C                   EVAL      N2 = 0
     C                   EXSR      BAR
     C                   EVAL      NAME = 'GSCOL'
     C                   EVAL      N1 = 7
     C                   EXSR      CALL1
     C                   EVAL      X = 18.5
     C                   EVAL      Y = 42.2
     C                   EVAL      TXT = 'lines of ooRexx'
     C                   EXSR      DRAWTX
     C                   EVAL      NAME = 'GSCOL'
     C                   EVAL      N1 = 6
     C                   EXSR      CALL1
     C                   EVAL      NAME = 'GSLW'
     C                   EVAL      N1 = 2
     C                   EXSR      CALL1
     C                   EVAL      NAME = 'GSMOVE'
     C                   EVAL      X = 55
     C                   EVAL      Y = 43.2
     C                   EXSR      CALL2
     C                   EVAL      NAME = 'GSLINE'
     C                   EVAL      X = 59
     C                   EVAL      Y = 43.2
     C                   EXSR      CALL2
     C                   EVAL      NAME = 'GSMS'
     C                   EVAL      N1 = 7
     C                   EXSR      CALL1
     C                   EVAL      NAME = 'GSMARK'
     C                   EVAL      X = 57
     C                   EVAL      Y = 43.2
     C                   EXSR      CALL2
     C                   EVAL      NAME = 'GSCOL'
     C                   EVAL      N1 = 7
     C                   EXSR      CALL1
     C                   EVAL      X = 61
     C                   EVAL      Y = 42.2
     C                   EVAL      TXT = 'checks that pass'
     C                   EXSR      DRAWTX
     C                   DO        N             I
     C                   EVAL      H = LIN(I) / BIG * 29
     C                   EVAL      X = 7 + (I - 1) * STEP
     C                   EVAL      Y = 7
     C                   EVAL      W = STEP * 0.72
     C                   EVAL      N1 = 4
     C                   EVAL      N2 = 0
     C                   IF        I = N
     C                   EVAL      N1 = 2
     C                   EVAL      N2 = 0
     C                   ENDIF
     C                   EXSR      BAR
     C                   EVAL      NAME = 'GSCOL'
     C                   EVAL      N1 = 7
     C                   EXSR      CALL1
     C                   EVAL      X = 7 + (I - 1) * STEP
     C                   EVAL      Y = 4.2
     C                   EVAL      TXT = VER(I)
     C                   EXSR      DRAWTX
     C                   EVAL      X = 7 + (I - 1) * STEP
     C                   EVAL      Y = H + 7.7
     C                   EVAL      TXT = %TRIM(%EDITC(LIN(I):'1'))
     C                   EXSR      DRAWTX
     C                   EVAL      NAME = 'GSCB'
     C                   EVAL      X = 1.35
     C                   EVAL      Y = 2.3
     C                   EXSR      CALL2
     C                   EVAL      X = 7 + (I - 1) * STEP
     C                   EVAL      Y = 1.7
     C                   EVAL      TXT = NEW(I)
     C                   EXSR      DRAWTX
     C                   EVAL      NAME = 'GSCB'
     C                   EVAL      X = 1.9
     C                   EVAL      Y = 2.7
     C                   EXSR      CALL2
     C                   ENDDO
     C                   EVAL      NAME = 'GSCOL'
     C                   EVAL      N1 = 6
     C                   EXSR      CALL1
     C                   EVAL      NAME = 'GSLW'
     C                   EVAL      N1 = 2
     C                   EXSR      CALL1
     C                   DO        N             I
     C                   EVAL      X = 7 + (I - 1) * STEP + STEP * 0.36
     C                   EVAL      Y = 7 + CHK(I) / TOP * 25
     C                   IF        I = 1
     C                   EVAL      NAME = 'GSMOVE'
     C                   ELSE
     C                   EVAL      NAME = 'GSLINE'
     C                   ENDIF
     C                   EXSR      CALL2
     C                   ENDDO
     C                   EVAL      NAME = 'GSMS'
     C                   EVAL      N1 = 7
     C                   EXSR      CALL1
     C                   DO        N             I
     C                   EVAL      X = 7 + (I - 1) * STEP + STEP * 0.36
     C                   EVAL      Y = 7 + CHK(I) / TOP * 25
     C                   EVAL      NAME = 'GSMARK'
     C                   EXSR      CALL2
     C                   EVAL      NAME = 'GSCOL'
     C                   EVAL      N1 = 1
     C                   IF        I = N
     C                   EVAL      N1 = 7
     C                   ENDIF
     C                   EXSR      CALL1
     C                   EVAL      X = 7 + (I - 1) * STEP + STEP * 0.36
     C                   EVAL      Y = 4.2 + CHK(I) / TOP * 25
     C                   EVAL      TXT = %TRIM(%EDITC(CHK(I):'1'))
     C                   EXSR      DRAWTX
     C                   EVAL      NAME = 'GSCOL'
     C                   EVAL      N1 = 6
     C                   EXSR      CALL1
     C                   ENDDO
     C                   EVAL      NAME = 'GSLW'
     C                   EVAL      N1 = 1
     C                   EXSR      CALL1
     C                   EVAL      NAME = 'GSCOL'
     C                   EVAL      N1 = 7
     C                   EXSR      CALL1
     C                   EVAL      NAME = 'GSMOVE'
     C                   EVAL      X = 5
     C                   EVAL      Y = 7
     C                   EXSR      CALL2
     C                   EVAL      NAME = 'GSLINE'
     C                   EVAL      X = 97
     C                   EVAL      Y = 7
     C                   EXSR      CALL2
     C                   EVAL      NAME = 'GSCM'
     C                   EVAL      N1 = 0
     C                   EXSR      CALL1
     C                   EVAL      X = 86
     C                   EVAL      Y = 50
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
     C                   EVAL      N1 = 2
     C                   EVAL      NAME = 'GSLSS'
     C                   CALL      'GDDM'
     C                   PARM                    NAME
     C                   PARM                    N1
     C                   PARM                    SET
     C                   PARM                    N2
     C                   ENDSR
     C     DRAWTX        BEGSR
     C                   EVAL      N1 = %LEN(%TRIMR(TXT))
     C                   EVAL      NAME = 'GSCHAR'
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
