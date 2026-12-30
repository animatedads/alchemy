/* The JCL of z/OS on MVS 3.8j. A converter (aosjcl.asm) becomes a part of JES2: the routine of the reader that gets each card (RGET in HASPRDR) hands every card of every reader to it.
   The source of JES2 on the system's own disk is not changed: the member is copied with our 27 cards (hasprdr.upd) into a temporary library, assembled, and linked into HASJES20.
   The JES2 as it was stays as SYS1.LINKLIB(HASJESBK).   Architecture: Tom Dyer. Code: Claude (Fable 5.2). */
::class Overlay public subclass AosOverlay
::method title; return "z/OS: its JCL is taken (SET and symbols, IF/THEN/ELSE, DD keywords, program names) by a converter in the reader of JES2"
::method run
  o=.array~of("//KEEP     EXEC PGM=IEWL,PARM='LIST,LET,NCAL',REGION=1024K","//SYSPRINT DD  SYSOUT=*","//SYSUT1   DD  UNIT=SYSDA,SPACE=(CYL,(2,1))","//SYSLMOD  DD  DISP=SHR,DSN=SYS1.LINKLIB","//SYSLIN   DD  *"," INCLUDE SYSLMOD(HASJES20)"," ENTRY HASP"," NAME HASJESBK","/*", -
    "//UPD      EXEC PGM=IEBUPDTE,PARM=MOD","//SYSPRINT DD  DUMMY","//SYSUT1   DD  DISP=SHR,DSN=SYS1.HASPSRC","//SYSUT2   DD  DSN=&&RDR,DISP=(NEW,PASS),UNIT=SYSDA,","//             SPACE=(CYL,(2,1,2)),DCB=(RECFM=FB,LRECL=80,BLKSIZE=3120)","//SYSIN    DD  DATA,DLM='@@'","./ CHANGE NAME=HASPRDR")
  n=3920100; do l over self~lines("hasprdr.upd"); if l~word(1)=="RGETR" then n=3922000; o~append(l~left(72)"R"n); n=n+50; end
  o~appendAll(.array~of("@@","//RDR      EXEC ASMFC,PARM.ASM='OBJECT,NODECK,NOLIST',REGION.ASM=4096K","//ASM.SYSLIB DD DSN=SYS1.HASPSRC,DISP=SHR,DCB=BLKSIZE=27920","//           DD DSN=SYS1.MACLIB,DISP=SHR","//           DD DSN=SYS1.AMODGEN,DISP=SHR", -
    "//ASM.SYSGO DD DSN=&&O1,DISP=(NEW,PASS),UNIT=SYSDA,SPACE=(TRK,(30,9)),","//             DCB=(RECFM=FB,LRECL=80,BLKSIZE=800)","//ASM.SYSIN DD DSN=&&RDR(HASPRDR),DISP=(OLD,DELETE)", -
    "//JCL      EXEC ASMFC,PARM.ASM='OBJECT,NODECK,NOLIST',","//             COND=(0,NE,RDR.ASM)","//ASM.SYSGO DD DSN=&&O2,DISP=(NEW,PASS),UNIT=SYSDA,SPACE=(TRK,(9,9)),","//             DCB=(RECFM=FB,LRECL=80,BLKSIZE=800)","//ASM.SYSIN DD *")); o~appendAll(self~lines("aosjcl.asm"))
  o~appendAll(.array~of("/*","//IF       EXEC ASMFCL,PARM.ASM='OBJECT,NODECK,NOLIST',PARM.LKED='LIST'","//ASM.SYSLIB DD","//           DD DSN=SYS1.AMODGEN,DISP=SHR","//ASM.SYSIN DD *")); o~appendAll(self~lines("aosif.asm")); o~appendAll(.array~of("/*","//LKED.SYSLMOD DD DSN=SYS2.LINKLIB(AOSIF),DISP=SHR"))
  o~appendAll(.array~of("//LKED     EXEC PGM=IEWL,PARM='LIST,LET,NCAL',REGION=1024K,","//             COND=((0,NE,RDR.ASM),(0,NE,JCL.ASM))","//SYSPRINT DD  SYSOUT=*","//SYSUT1   DD  UNIT=SYSDA,SPACE=(CYL,(2,1))","//SYSLMOD  DD  DISP=SHR,DSN=SYS1.LINKLIB","//O1       DD  DSN=&&O1,DISP=(OLD,DELETE)","//O2       DD  DSN=&&O2,DISP=(OLD,DELETE)", -
    "//SYSLIN   DD  *"," INCLUDE O1"," INCLUDE O2"," INCLUDE SYSLMOD(HASJES20)"," ENTRY HASP"," NAME HASJES20(R)","/*"))
  t=self~build~submit("AOSJCL",o,,"ANY"); if \self~in(t~space,"HASJES20 NOW REPLACED") then do; self~build~note(t~right(2500)); self~build~wrong("JES2 was not linked again"); end
::method check                                                /* a job in the JCL of z/OS, read by the JES2 that now runs */
  o=.array~of("//         SET N=80","//G        EXEC PGM=ICEGENER,MEMLIMIT=NOLIMIT","//SYSPRINT DD  SYSOUT=*","//SYSIN    DD  DUMMY","//SYSUT1   DD  *","THE JCL OF Z/OS RAN","/*","//SYSUT2   DD  SYSOUT=*,RECFM=FB,LRECL=&N,DSNTYPE=LIBRARY", -
    "// IF (G.RC = 0 & RC < 4) THEN","//YES      EXEC PGM=IEFBR14","// ELSE","//NO       EXEC PGM=IEFBR14","// ENDIF","//  IF G.RC > 0 | ABEND THEN","//NO2      EXEC PGM=IEFBR14","//  ELSE","//YES2     EXEC PGM=IEFBR14","//  ENDIF")
  t=self~build~submit("AOSJCLP",o,,"ANY"); ok=.true; do w over .array~of("AOSIF010I TRUE: (G.RC = 0 & RC < 4)","YES IEFBR14 RC= 0000","NO IEFBR14 *FLUSH*","AOSIF010I FALSE:G.RC > 0 | ABEND","NO2 IEFBR14 *FLUSH*","YES2 IEFBR14 RC= 0000","THE JCL OF Z/OS RAN","//G EXEC PGM=IEBGENER","DCB=(RECFM=FB,LRECL=80,BLKSIZE=09440)","*** SET N=80"); ok=ok & self~in(t~space,w); end; if \ok then self~build~note(t~left(3000)); return ok
::requires "AosBuild.cls"
