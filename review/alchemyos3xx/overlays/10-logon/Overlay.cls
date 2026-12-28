/* The logon screen of AlchemyOS3xx, from screen.map.   Architecture: Tom Dyer. Code: Claude (Opus 5.6).
   The way in is that of Rob Prins: the copy member TK5MLOG, NETSOL assembled with it (TK5.CNTL(TK5$LOGO)). TK5 Update 6 has the changed NETSOL already. */
::class Overlay public subclass AosOverlay
::method title; return "logon screen AlchemyOS3xx"
::method run
  o=.array~of("//UPDATE   EXEC PGM=IEBUPDTE","//SYSPRINT DD  SYSOUT=*","//SYSUT1   DD  DISP=SHR,DSN=SYS2.MACLIB","//SYSUT2   DD  DISP=SHR,DSN=SYS2.MACLIB","//SYSIN    DD  *","./ REPL NAME=TK5MLOG")
  o~appendAll(.LogonScreen~new(self~folder"/screen.map")~member)
  o~appendAll(.array~of("./ ENDUP","/*","//ASM      EXEC PGM=IFOX00,REGION=1024K,COND=(4,LT)","//SYSLIB   DD  DISP=SHR,DSN=SYS2.MACLIB,DCB=LRECL=32720","//         DD  DISP=SHR,DSN=SYS1.MACLIB","//         DD  DISP=SHR,DSN=SYS1.AMODGEN",-
    "//SYSUT1   DD  UNIT=VIO,SPACE=(1700,(600,100))","//SYSUT2   DD  UNIT=VIO,SPACE=(1700,(300,50))","//SYSUT3   DD  UNIT=VIO,SPACE=(1700,(300,50))","//SYSPRINT DD  SYSOUT=*,DCB=BLKSIZE=1089","//SYSPUNCH DD  DISP=(NEW,PASS,DELETE),",-
    "//             UNIT=VIO,SPACE=(TRK,(2,2)),","//             DCB=(BLKSIZE=80,LRECL=80,RECFM=F)","//SYSIN    DD  *","ISTNSC00 CSECT ,","         NETSOL SYSTEM=VS2","         END   ,","/*",-
    "//LKED     EXEC PGM=IEWL,PARM='XREF,LIST,LET,NCAL',REGION=1024K,","//             COND=(4,LT)","//SYSPRINT DD  SYSOUT=*","//SYSLIN   DD  DISP=(OLD,DELETE,DELETE),DSN=*.ASM.SYSPUNCH",-
    "//SYSLMOD  DD  DISP=SHR,DSN=SYS1.VTAMLIB(ISTNSC00)","//SYSUT1   DD  UNIT=VIO,SPACE=(1024,(200,20))"))
  self~build~submit("AOSLOGO",o)
::method check                                             /* a new terminal shows nothing until its first key; CLEAR brings the screen */
  m=self~build~machine; m~connection("00C1")~switchOn; d=m~channels~device("00C1"); self~build~go(5); d~press("CLEAR"); do 100 until d~panel~has("Logon ===>"); self~build~go(1); end
  self~build~write("screen.txt",d~panel~rows); return d~panel~has("AOS3xx") & d~panel~has("CUU0C1")
::requires "AosBuild.cls"
::requires "LogonScreen.cls"
