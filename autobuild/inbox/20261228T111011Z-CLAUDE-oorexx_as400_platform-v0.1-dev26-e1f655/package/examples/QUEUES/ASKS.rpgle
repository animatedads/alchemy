     DQ                S             10    INZ('ASK')
     DA                S             10    INZ('ANSWER')
     DLIB              S             10    INZ('*LIBL')
     DLEN              S              5P 0 INZ(5)
     DDATA             S             80    INZ('HELLO')
     DWAIT             S              5P 0 INZ(30)
     C                   CALL      'QSNDDTAQ'
     C                   PARM                    Q
     C                   PARM                    LIB
     C                   PARM                    LEN
     C                   PARM                    DATA
     C                   CLEAR                   DATA
     C                   CALL      'QRCVDTAQ'
     C                   PARM                    A
     C                   PARM                    LIB
     C                   PARM                    LEN
     C                   PARM                    DATA
     C                   PARM                    WAIT
     C     DATA          DSPLY
     C     LEN           DSPLY
     C                   EVAL      *INLR = *ON
