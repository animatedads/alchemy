/* AOSXCF: membership in a sysplex, takeover, and locks of MVS for all systems, to be switched while it runs. The hardware is S370Sysplex.cls of the emulator,
   docs/SYSPLEX.md there. On a machine without a sysplex it says so and ends.   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
::class Overlay public subclass AosOverlay
::method title; return "sysplex: AOSXCF, membership and locks for all systems"
::method run
  f=.stream~new(self~build~emulator"/guest/aosxcf.asm"); if f~query("exists")=="" then self~build~wrong("this emulator has no guest/aosxcf.asm: it knows no sysplex")
  o=.array~of("//PROC     EXEC PGM=IEBUPDTE,PARM=MOD","//SYSPRINT DD  SYSOUT=*","//SYSUT1   DD  DISP=SHR,DSN=SYS2.PROCLIB","//SYSUT2   DD  DISP=SHR,DSN=SYS2.PROCLIB","//SYSIN    DD  DATA,DLM='@@'","./ ADD NAME=AOSXCF","//AOSXCF  PROC LOCKS=LOCAL,RULES=AOSGRS00", -
    "//AOSXCF  EXEC PGM=AOSXCF,DPRTY=(15,15),TIME=1440,PARM='&LOCKS'","//RULES    DD DSN=SYS1.PARMLIB(&RULES),DISP=SHR","@@","//RULES    EXEC PGM=IEBUPDTE,PARM=MOD","//SYSPRINT DD  SYSOUT=*","//SYSUT1   DD  DISP=SHR,DSN=SYS1.PARMLIB","//SYSUT2   DD  DISP=SHR,DSN=SYS1.PARMLIB","//SYSIN    DD  DATA,DLM='@@'","./ ADD NAME=AOSGRS00")
  o~appendAll(self~lines("AOSGRS00")); o~appendAll(.array~of("@@","//S1       EXEC ASMFCL,PARM.ASM='OBJECT,NODECK',PARM.LKED='LIST,AC=1'","//ASM.SYSLIB DD","//           DD DSN=SYS1.AMODGEN,DISP=SHR","//ASM.SYSIN DD *"))
  o~appendAll(f~arrayin); f~close; o~appendAll(.array~of("/*","//LKED.SYSLMOD DD DSN=SYS1.LINKLIB(AOSXCF),DISP=SHR")); self~build~submit("AOSPLEX",o)
::method check; self~build~say("S AOSXCF"); do 200 until self~build~said("AOSX008I") | self~build~said("AOSX001I"); self~build~go(1); end; return self~build~said("AOSX008I") | self~build~said("AOSX001I")
::requires "AosBuild.cls"
