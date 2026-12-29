      * SDWRKCU.rpgle - Work with customers: a list in pages, with SDWRKS.dspf.
      *   2 changes a customer (his balance goes to zero here), 4 takes him off, Page Down at the end loads five more.
      * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
     FSDWRKS    CF   E             WORKSTN SFILE(CUSTL:RRN)
     D RRN             S              4  0
     D LAST            S              4  0
     D UPTO            S              4  0
     D GONE            S              3  0
     C                   EVAL      *IN50 = *OFF
     C                   WRITE     CUSTC
     C                   EVAL      UPTO = 7
     C                   EXSR      LOAD
     C                   EVAL      TOPREC = 1
     C                   DOU       *IN03
     C                   EVAL      *IN50 = *ON
     C                   EVAL      *IN51 = *ON
     C                   EXFMT     CUSTC
     C                   SELECT
     C                   WHEN      *IN03
     C                   LEAVE
     C                   WHEN      *IN25
     C                   EVAL      UPTO = LAST + 5
     C                   EVAL      TOPREC = LAST + 1
     C                   EXSR      LOAD
     C                   OTHER
     C                   READC     CUSTL
     C                   DOW       NOT %EOF
     C                   IF        OPT = '4'
     C                   EVAL      GONE = GONE + 1
     C                   EVAL      CNAME = '(deleted)'
     C                   ENDIF
     C                   EVAL      BAL = 0
     C                   EVAL      OPT = ' '
     C                   EVAL      *IN41 = *OFF
     C                   UPDATE    CUSTL
     C                   EVAL      TOPREC = RRN
     C                   READC     CUSTL
     C                   ENDDO
     C                   ENDSL
     C                   ENDDO
     C     GONE          DSPLY
     C                   SETON                                        LR
     C     LOAD          BEGSR
     C                   DOW       LAST < UPTO
     C                   EVAL      LAST = LAST + 1
     C                   EVAL      RRN = LAST
     C                   EVAL      CUSTNO = 1000 + LAST
     C                   EVAL      CNAME = 'Customer ' + %CHAR(LAST)
     C                   EVAL      BAL = 100.25 * LAST - 300
     C                   EVAL      *IN41 = BAL < 0
     C                   EVAL      OPT = ' '
     C                   WRITE     CUSTL
     C                   ENDDO
     C                   ENDSR
