/* What someone who learned on z/OS types, on MVS 3.8j. The same when it can be true, a plain statement when it can not.
   ALLOCATE of TSO with LRECL RECFM BLKSIZE DSORG, LIKE, DSNTYPE and the classes of SMS: allocate.asm, in front of the command of MVS, which stays as
   SYS2.CMDLIB(AOSALLO).   Architecture: Tom Dyer. Code: Claude (Fable 5.2). */
::class Overlay public subclass AosOverlay
::method title; return "z/OS: ALLOCATE of TSO, the operator's displays, and a plain answer for what MVS 3.8j has not"
::method run
  o=.array~of("//COPY     EXEC PGM=IEBCOPY","//SYSPRINT DD  SYSOUT=*","//I        DD  DISP=SHR,DSN=SYS1.CMDLIB","//O        DD  DISP=SHR,DSN=SYS2.CMDLIB","//SYSUT3   DD  UNIT=SYSDA,SPACE=(CYL,1)","//SYSUT4   DD  UNIT=SYSDA,SPACE=(CYL,1)","//SYSIN    DD  *"," COPY INDD=I,OUTDD=O"," SELECT MEMBER=((ALLOCATE,AOSALLO,R))","/*")
  o~appendAll(.array~of("//S1       EXEC ASMFCL,PARM.ASM='OBJECT,NODECK',PARM.LKED='LIST',","//             COND=(0,NE)","//ASM.SYSLIB DD","//           DD DSN=SYS1.AMODGEN,DISP=SHR","//ASM.SYSIN DD *")); o~appendAll(self~lines("allocate.asm"))
  o~appendAll(.array~of("/*","//LKED.SYSLMOD DD DSN=SYS1.LINKLIB,DISP=SHR","//LKED.SYSIN DD *"," ALIAS ALLOC"," NAME ALLOCATE(R)","/*")); o~appendAll(.array~of("//PROC     EXEC PGM=IEBUPDTE,PARM=NEW","//SYSPRINT DD  SYSOUT=*","//SYSUT2   DD  DISP=SHR,DSN=SYS2.PROCLIB","//SYSIN    DD  DATA,DLM='@@'","./ ADD NAME=AOSZ","//AOSZ    PROC","//AOSZ    EXEC PGM=AOSZ,TIME=1440","//PARMLIB  DD  DSN=SYS1.PARMLIB,DISP=SHR","@@", -
    "//S2       EXEC ASMFCL,PARM.ASM='OBJECT,NODECK',","//             PARM.LKED='LIST,AC=1'","//ASM.SYSLIB DD","//           DD DSN=SYS1.AMODGEN,DISP=SHR","//ASM.SYSIN DD *")); o~appendAll(self~lines("aosz.asm")); o~appendAll(.array~of("/*","//LKED.SYSLMOD DD DSN=SYS1.LINKLIB(AOSZ),DISP=SHR"))
  o~appendAll(.array~of("//S3       EXEC ASMFCL,PARM.ASM='OBJECT,NODECK,NOLIST',PARM.LKED='LIST'","//ASM.SYSIN DD *")); o~appendAll(self~lines("aossays.asm"))
  o~appendAll(.array~of("/*","//LKED.SYSLMOD DD DSN=SYS2.CMDLIB,DISP=SHR","//LKED.SYSIN DD *"," ALIAS ALTLIB,TSOLIB,PRINTDS,ISRDDN,NETSTAT,PING,OMVS"," ALIAS LISTDSD,SEARCH,RLIST,LISTGRP,SETROPTS"," NAME AOSSAYS(R)","/*"))
  o~appendAll(.array~of("//S4       EXEC ASMFCL,PARM.ASM='OBJECT,NODECK,NOLIST',PARM.LKED='LIST'","//ASM.SYSIN DD *")); o~appendAll(self~lines("aosirx.asm")); o~appendAll(.array~of("/*","//LKED.SYSLMOD DD DSN=SYS2.LINKLIB(IRXJCL),DISP=SHR"))
  /* VSAM space on the TSO volumes: DEFINE CLUSTER .. VOLUMES(TSO001) works as it is, as somebody from z/OS expects. MVS 3.8j gives a cluster room only from such a space */
  v=self~build~submit("AOSVSAM",.array~of("//S1       EXEC PGM=IDCAMS","//SYSPRINT DD  SYSOUT=*","//SYSIN    DD  *"," DEFINE SPACE(VOLUMES(TSO001) CYLINDERS(10)) CATALOG(SYS1.UCAT.TSO)"," DEFINE SPACE(VOLUMES(TSO002) CYLINDERS(10)) CATALOG(SYS1.UCAT.TSO)"," DEFINE SPACE(VOLUMES(TSO003) CYLINDERS(10)) CATALOG(SYS1.UCAT.TSO)","/*"))
  if \self~in(v,"VOLUME TSO003 IS 0") then self~build~wrong("no VSAM space on the TSO volumes")
  self~build~submit("AOSZOS",o); if \self~proof then self~build~wrong("ALLOCATE does not do what it should")
::method units; return .array~of("0390","0190","0191","0192")   /* the TSO volumes too: the VSAM space and its catalog */
::method replies; return .array~of("$HASP493 S AOSZ")            /* when JES2 starts */
::method check; build=self~build; build~say("F AOSZ,D SMS"); build~go(20); ok=\build~said("IEE341I AOSZ"); if \ok then build~log~log(.Log~ERROR,"60-zos: AOSZ was not started when JES2 came")
  do c over .array~of("D IPLINFO","D SYMBOLS","D PARMLIB","D PROG,APF","D SMF","D XCF","D GRS","D SMS","D ASM","D OMVS","D PROG,LNKLST","D A,L","$D SPL","$D SPOOLDEF","$D MEMBER","$DJOBQ","$D JOBCLASS(A)","$DA"); build~say(c); build~go(30); end
  said=build~heard~toString("L"," ")~space; do w over .array~of("IEE254I","IEE200I","FULL STAT DEV DATASET NAME","PAGEDEL COMMAND IS NOT ACTIVE","SYSTEM IPLED AT","IPL DEVICE: ORIGINAL(0390)","IEA007I","&SYSNAME.","IEE251I","SYS1.PARMLIB","CSV450I","SYS1.LINKLIB","SYS2.LINKLIB","IEE974I","P-SYS1.MAN","IXC334I","SYSPLEX LOCAL:","ISG343I","HAS NO SMS","HAS NO UNIX","PERCENT SPOOL UTILIZATION","AOSZ010I $D SPOOLDEF IS NOT IN THIS JES2","$HASP673 MEMBER(TK5R) STATUS=ACTIVE","CSV470I","A TK5RES SYS1.CMDLIB","IEE102I")
    if said~pos(w)=0 then do; ok=.false; build~log~log(.Log~ERROR,"60-zos: the console did not say" w); end; end; if \ok then do l over build~heard; build~note(l); end; return ok & self~proof
::method proof private
  o=.array~of("//TSO      EXEC PGM=IKJEFT01,DYNAMNBR=30","//SYSTSPRT DD  SYSOUT=*","//SYSTSIN  DD  *"," ALLOC DA(ZOS.P1) NEW CATALOG SPACE(1,1) TRACKS LRECL(80) -","   RECFM(F,B) BLKSIZE(800) DSORG(PS)"," LISTDS ZOS.P1"," ALLOC DA(ZOS.P2) NEW CATALOG LIKE(ZOS.P1) BLKSIZE(0)"," LISTDS ZOS.P2", -
    " ALLOC DA(ZOS.P3) NEW CATALOG LIKE('SYS1.PROCLIB') STORCLAS(FAST)"," LISTDS ZOS.P3"," ALLOC DA(ZOS.P4) NEW CATALOG DSNTYPE(LIBRARY) SPACE(1,1) TRACKS -","   LRECL(80) RECFM(F,B) DSORG(PO)"," LISTDS ZOS.P4 MEMBERS"," ALLOC F(ZOSDD) DA('SYS1.PROCLIB') SHR REUSE"," FREE F(ZOSDD)"," ALTLIB DISPLAY"," LISTDSD DATASET('SYS1.PROCLIB') ALL"," NETSTAT HOME", -
    " DELETE ZOS.P1"," DELETE ZOS.P2"," DELETE ZOS.P3"," DELETE ZOS.P4","/*")
  t=self~build~submit("AOSZOSP",o,,"ANY"); ok=.true; do w over .array~of("FB 80 800 PS","LEFT OUT, THIS SYSTEM HAS NO SMS","A PDS IS MADE IN ITS PLACE","ZOS.P4 DELETED","AOSA010I ALTLIB IS NOT HERE","AOSA010I LISTDSD IS NOT HERE: THIS SYSTEM HAS RAKF","AOSA010I NETSTAT IS NOT HERE"); ok=ok & self~in(t~space,w); end
  parse var t "LISTDS ZOS.P2" two "ALLOC DA(ZOS.P3)" three "ALLOC DA(ZOS.P4)" four "ALLOC F(ZOSDD)"; ok=ok & two~pos("PS")>0 & two~pos(" 800 ")=0 & three~pos("PO")>0 & four~pos("PO")>0; if \ok then self~build~note(t~substr(t~pos("ALLOC DA(ZOS.P1)")-1)~left(3000)); return ok
::requires "AosBuild.cls"
