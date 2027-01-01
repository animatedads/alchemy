*  AOSJT: tries the JCL converter outside JES2. Cards from SYSUT1
*  go through AOSJCL as the reader of JES2 would do it; what comes
*  out goes to SYSUT2.   Code: Claude (Fable 5.2).
AOSJT    CSECT
         STM   14,12,12(13)
         LR    12,15
         USING AOSJT,12
         ST    13,SAVE+4
         LA    13,SAVE
         OPEN  (IN,INPUT,OUT,OUTPUT)
LOOP     LA    0,1
         LA    1,INBUF
         L     15,=V(AOSJCL)
         BALR  14,15
WHAT     B     *+4(15)
         B     READ
         B     PRINT
         B     DONE
READ     GET   IN,INBUF
         LA    1,INBUF
         LA    0,80
         L     15,=V(AOSJCL)
         BAL   14,4(,15)
         B     WHAT
EOD      L     15,=V(AOSJCL)
         BAL   14,8(,15)
         B     WHAT
PRINT    MVC   OUTBUF,0(1)
         PUT   OUT,OUTBUF
         B     LOOP
DONE     CLOSE (IN,,OUT)
         L     13,SAVE+4
         LM    14,12,12(13)
         SR    15,15
         BR    14
SAVE     DS    18F
INBUF    DS    CL80
OUTBUF   DS    CL80
IN       DCB   DDNAME=SYSUT1,DSORG=PS,MACRF=GM,EODAD=EOD,              X
               RECFM=FB,LRECL=80
OUT      DCB   DDNAME=SYSUT2,DSORG=PS,MACRF=PM,RECFM=FB,LRECL=80,      X
               BLKSIZE=80
         END
