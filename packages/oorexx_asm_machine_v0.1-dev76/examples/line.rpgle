      * line.rpgle - RPG IV that draws with GDDM: a line across the screen, then it waits for a key.
      * The pictures are not in this package.  The host gives the job its graphics:
      *   machine~environment~graphics = an object with signature(name) and call(name, values)
      * The screen designer has one, Gddm400, on a 5292 of the Terminal Machine: tests/witness/gddm_designer.rex
      * runs this program there.  Without graphics the first CALL is refused by name:
      *   rexx asm.rex run examples/line.rpgle
     D                 DS
     D  COLOR                  1      4B 0
     D  KIND                   5      8B 0
     D  KEY                    9     12B 0
     D  CNT                   13     16B 0
     D NAME            S              8
     D X               S              7  2
     D Y               S              7  2
     C                   EVAL      NAME = 'FSINIT'
     C                   CALL      'GDDM'
     C                   PARM                    NAME
     C                   EVAL      NAME = 'GSCOL'
     C                   EVAL      COLOR = 2
     C                   CALL      'GDDM'
     C                   PARM                    NAME
     C                   PARM                    COLOR
     C                   EVAL      NAME = 'GSMOVE'
     C                   CALL      'GDDM'
     C                   PARM                    NAME
     C                   PARM                    X
     C                   PARM                    Y
     C                   EVAL      NAME = 'GSLINE'
     C                   EVAL      X = 100
     C                   EVAL      Y = 100
     C                   CALL      'GDDM'
     C                   PARM                    NAME
     C                   PARM                    X
     C                   PARM                    Y
     C                   EVAL      NAME = 'ASREAD'
     C                   CALL      'GDDM'
     C                   PARM                    NAME
     C                   PARM                    KIND
     C                   PARM                    KEY
     C                   PARM                    CNT
     C     KEY           DSPLY
     C                   EVAL      NAME = 'FSTERM'
     C                   CALL      'GDDM'
     C                   PARM                    NAME
     C                   SETON                                        LR
