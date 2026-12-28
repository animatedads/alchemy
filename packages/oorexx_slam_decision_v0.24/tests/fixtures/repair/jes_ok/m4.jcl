//EDGEJOB  JOB 1,'A B',CLASS=A,MSGLEVEL=(1,1),COND=((8,LE),(4,EQ))
//         EXEC PGM=IEFBR14      run it now (lower case in a comment)
//DD1      DD DSN=A.B,DISP=(MOD,DELETE),SPACE=(TRK,0),UNIT=SYSDA
//DD9      DD DUMMY,DCB=(LRECL=80,RECFM=F,BLKSIZE=80)
//S3       EXEC PGM=PROGA,TIME=(,30),ADDRSPC=VIRT
//A        DD DSN=NULLFILE,DCB=SYS1.MODEL
//B        DD DCB=(SYS1.MODEL,LRECL=80),UNIT=(TAPE,,DEFER),LABEL=(,NL),
//            DSN=X.Y,DISP=(,KEEP)
//C        DD DSN=X.Z,DISP=(NEW,CATLG),    a comment (with parens)
//            SPACE=(80,(100,10),RLSE,,ROUND),UNIT=SYSDA,
//*           a comment card inside a continued statement
//            VOL=(PRIVATE,SER=ABC123)
//D        DD DSN='SYS1.PARMLIB(IEASYS00)',DISP=SHR
//E        DD SYSOUT=B,DCB=BLKSIZE=80
//F        DD DSN=X.V,AMP=('BUFND=10','BUFNI=5'),DISP=SHR
//G        DD DDNAME=SYSIN
//H        DD DSN=X.JCL(MEM),DISP=SHR,VOL=REF=*.C
//I        DD DSN=X.NEW,DISP=(NEW,CATLG),SPACE=(CYL,(1,,5)),UNIT=SYSDA,
//            DCB=(DSORG=PO,RECFM=U,BLKSIZE=13030)
//SYSIN    DD *
data to end of file
