     FQINLINE   IF   F   80        DISK    USROPN
     DSEEN             S             20
     DCMD              S            200
     DLEN              S             15P 5
     DLIB              S             10
     IQINLINE   NS  01
     I                                  1    6  FIRST
     C     *ENTRY        PLIST
     C                   PARM                    LIB
     C                   OPEN      QINLINE
     C                   READ      QINLINE                              99
     C                   MOVEL(P)  FIRST         SEEN
     C                   CLOSE     QINLINE
     C                   OPEN      QINLINE
     C                   READ      QINLINE                              99
     C                   EVAL      SEEN = %TRIM(SEEN) + ' ' + FIRST
     C                   CLOSE     QINLINE
     C                   EVAL      CMD = 'CHGDTAARA DTAARA(' + %TRIM(LIB) +
     C                             '/JOUT (1 20)) VALUE(''' + SEEN + ''')'
     C                   EVAL      LEN = 200
     C                   CALL      'QCMDEXC'
     C                   PARM                    CMD
     C                   PARM                    LEN
     C                   EVAL      *INLR = *ON
