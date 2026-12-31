/* BREXX/370 3.1.0 is in TK5 Update 6 (Peter Jacob, Mike Grossmann; BREXX: Vasilis Vlachoudis; GPL 2). This overlay adds our own exec AOS and proves REXX:
   in batch, under TSO, EXECIO, LISTDSI, ADDRESS TSO.   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
::class Overlay public subclass AosOverlay
::method title; return "REXX: BREXX/370 proved, exec AOS in SYS2.EXEC"
::method run
  o=.array~of("//PUT      EXEC PGM=IEBGENER","//SYSPRINT DD  SYSOUT=*","//SYSIN    DD  DUMMY","//SYSUT2   DD  DSN=SYS2.EXEC(AOS),DISP=SHR","//SYSUT1   DD  DATA,DLM='@@'"); o~appendAll(self~lines("aos.rexx")); o~append("@@"); o~append("//RUN      EXEC RXTSO,EXEC=AOS,SLIB='SYS2.EXEC',COND=(4,LT)"); t=self~build~submit("AOSREXX",o)
  if \self~in(t,"ALCHEMYOS3XX - MVS 3.8J") then self~build~wrong("the exec AOS did not run"); if \self~proof then self~build~wrong("REXX does not work as it should")
::method check; return self~proof
::method proof private
  o=.array~of("//MAKE     EXEC PGM=IEBUPDTE,PARM=NEW","//SYSPRINT DD  SYSOUT=*","//SYSUT2   DD  DSN=&&EX,DISP=(NEW,PASS),UNIT=SYSDA,","//             SPACE=(TRK,(5,5,5)),DCB=(RECFM=FB,LRECL=80,BLKSIZE=3120)","//SYSIN    DD  DATA,DLM='@@'","./ ADD NAME=PROBE1"); o~appendAll(self~lines("probe1.rexx")); o~append("./ ADD NAME=PROBE2"); o~appendAll(self~lines("probe2.rexx"))
  o~appendAll(.array~of("./ ENDUP","@@","//BATCH    EXEC RXBATCH,EXEC=PROBE1,SLIB='&&EX'","//INDD     DD  *","FIRST LINE","SECOND LINE","/*","//OUTDD    DD  SYSOUT=*,DCB=(RECFM=FB,LRECL=80,BLKSIZE=80)","//TSO      EXEC RXTSO,EXEC=PROBE2,SLIB='&&EX'"))
  t=self~build~submit("AOSPROBE",o); ok=.true; do w over .array~of("VERSION BREXX/370 V3R1M0","THE 3 AND 2 CAT 1","EXECIO READ RC 0 LINES 2","EXECIO WRITE RC 0","LISTDSI RC 0","10! = 3628800","TSO LISTDS RC 0"); ok=ok & self~in(t,w); end; return ok
::requires "AosBuild.cls"
