//EDGE1    JOB
/*ROUTE PRINT RMT1
//*MAIN CLASS=A
//         EXEC PGM=IEFBR14      run it now (lower case in a comment)
//DD1      DD DSN=A.B,DISP=(MOD,DELETE),SPACE=(TRK,0)
//S2       EXEC PROC=STDPROC,PARM.S1='X,Y',COND.S2=(0,NE),ENV=TEST
//S1.SYSIN DD *,DLM=$$
//NOT JCL
$$
//S3       EXEC PGM=*.S2.LKED.SYSLMOD,COND=((0,NE),(4,LT,S2),EVEN)
//DD9      DD DUMMY
//A        DD DSN=NULLFILE,DCB=*.DD9
//B        DD DCB=(SYS1.MODEL,LRECL=80),UNIT=(TAPE,,DEFER),LABEL=(,NL),
//            DSN=X.Y(-1),DISP=(,KEEP)
//C        DD DSN=X.Z,DISP=(NEW,CATLG),    a comment (with parens)
//            SPACE=(80,(100,10),RLSE,,ROUND),AVGREC=K,
//*           a comment card inside a continued statement
//            VOL=(PRIVATE,SER=ABC123)
//D        DD DSN='SYS1.PARMLIB(IEASYS00)',DISP=SHR
//E        DD SYSOUT=(*,INTRDR),DCB=BLKSIZE=80
//F        DD DSN=X.V,AMP=('BUFND=10','BUFNI=5'),DISP=SHR
//G        DD DDNAME=SYSIN
//H        DD DSN=&SYSUID..JCL(MEM),DISP=SHR,VOL=REF=*.A
//I        DD DSN=X.NEW,DISP=(NEW,CATLG),SPACE=(CYL,(1,,5)),DSORG=PO,
//            RECFM=U,BLKSIZE=32760
//J        DD *
data to end of file
