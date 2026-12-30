/* What someone who learned on z/OS types, on MVS 3.8j. The same when it can be true, a plain statement when it can not.
   ALLOCATE of TSO with LRECL RECFM BLKSIZE DSORG, LIKE, DSNTYPE and the classes of SMS: allocate.asm, in front of the command of MVS, which stays as
   SYS2.CMDLIB(AOSALLO).   Architecture: Tom Dyer. Code: Claude (Fable 5.2). */
::class Overlay public subclass AosOverlay
::method title; return "z/OS: ALLOCATE of TSO with the operands of today"
::method run
  o=.array~of("//COPY     EXEC PGM=IEBCOPY","//SYSPRINT DD  SYSOUT=*","//I        DD  DISP=SHR,DSN=SYS1.CMDLIB","//O        DD  DISP=SHR,DSN=SYS2.CMDLIB","//SYSUT3   DD  UNIT=SYSDA,SPACE=(CYL,1)","//SYSUT4   DD  UNIT=SYSDA,SPACE=(CYL,1)","//SYSIN    DD  *"," COPY INDD=I,OUTDD=O"," SELECT MEMBER=((ALLOCATE,AOSALLO,R))","/*")
  o~appendAll(.array~of("//S1       EXEC ASMFCL,PARM.ASM='OBJECT,NODECK',PARM.LKED='LIST',","//             COND=(0,NE)","//ASM.SYSLIB DD","//           DD DSN=SYS1.AMODGEN,DISP=SHR","//ASM.SYSIN DD *")); o~appendAll(self~lines("allocate.asm"))
  o~appendAll(.array~of("/*","//LKED.SYSLMOD DD DSN=SYS1.LINKLIB,DISP=SHR","//LKED.SYSIN DD *"," ALIAS ALLOC"," NAME ALLOCATE(R)","/*")); self~build~submit("AOSZOS",o); if \self~proof then self~build~wrong("ALLOCATE does not do what it should")
::method check; return self~proof
::method proof private
  o=.array~of("//TSO      EXEC PGM=IKJEFT01,DYNAMNBR=30","//SYSTSPRT DD  SYSOUT=*","//SYSTSIN  DD  *"," ALLOC DA(ZOS.P1) NEW CATALOG SPACE(1,1) TRACKS LRECL(80) -","   RECFM(F,B) BLKSIZE(800) DSORG(PS)"," LISTDS ZOS.P1"," ALLOC DA(ZOS.P2) NEW CATALOG LIKE(ZOS.P1) BLKSIZE(0)"," LISTDS ZOS.P2", -
    " ALLOC DA(ZOS.P3) NEW CATALOG LIKE('SYS1.PROCLIB') STORCLAS(FAST)"," LISTDS ZOS.P3"," ALLOC DA(ZOS.P4) NEW CATALOG DSNTYPE(LIBRARY) SPACE(1,1) TRACKS -","   LRECL(80) RECFM(F,B) DSORG(PO)"," LISTDS ZOS.P4 MEMBERS"," ALLOC F(ZOSDD) DA('SYS1.PROCLIB') SHR REUSE"," FREE F(ZOSDD)", -
    " DELETE ZOS.P1"," DELETE ZOS.P2"," DELETE ZOS.P3"," DELETE ZOS.P4","/*")
  t=self~build~submit("AOSZOSP",o,,"ANY"); ok=.true; do w over .array~of("FB 80 800 PS","LEFT OUT, THIS SYSTEM HAS NO SMS","A PDS IS MADE IN ITS PLACE","ZOS.P4 DELETED"); ok=ok & self~in(t~space,w); end
  parse var t "LISTDS ZOS.P2" two "ALLOC DA(ZOS.P3)" three "ALLOC DA(ZOS.P4)" four "ALLOC F(ZOSDD)"; ok=ok & two~pos("PS")>0 & two~pos(" 800 ")=0 & three~pos("PO")>0 & four~pos("PO")>0; if \ok then self~build~note(t~substr(t~pos("ALLOC DA(ZOS.P1)")-1)~left(3000)); return ok
::requires "AosBuild.cls"
