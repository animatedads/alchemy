/* The logon screen of AlchemyOS3xx, from screen.map.   Architecture: Tom Dyer. Code: Claude (Opus 5.6).
   The way in is that of Rob Prins: the copy member TK5MLOG, NETSOL assembled with it (TK5.CNTL(TK5$LOGO)). TK5 Update 6 has the changed NETSOL already. */
::class Overlay public subclass AosOverlay
::method title; return "logon screen AlchemyOS3xx"
::method run
  o=.array~of("//UPDATE   EXEC PGM=IEBUPDTE","//SYSPRINT DD  SYSOUT=*","//SYSUT1   DD  DISP=SHR,DSN=SYS2.MACLIB","//SYSUT2   DD  DISP=SHR,DSN=SYS2.MACLIB","//SYSIN    DD  *","./ REPL NAME=TK5MLOG")
  o~appendAll(.LogonScreen~new(self~folder"/screen.map")~member)
  o~append("./ ADD NAME=TK5MPLX"); o~appendAll(self~plexish)
  o~appendAll(.array~of("./ ENDUP","/*","//* NETSOL OF TK5 WITH ONE CARD MORE, IN A LIBRARY THAT GOES WITH THE JOB","//NETSOL   EXEC PGM=IEBUPDTE,COND=(4,LT)","//SYSPRINT DD  SYSOUT=*","//SYSUT1   DD  DISP=SHR,DSN=SYS2.MACLIB","//SYSUT2   DD  DSN=&&MAC,DISP=(NEW,PASS),UNIT=VIO,", -
    "//             SPACE=(TRK,(60,10,2)),DCB=SYS2.MACLIB","//SYSIN    DD  *","./ CHANGE NAME=NETSOL",("         COPY  TK5MPLX                  , PLEXISH OR NOT")~left(72)"23164851","./ ENDUP","/*","//ASM      EXEC PGM=IFOX00,REGION=1024K,COND=(4,LT)","//SYSLIB   DD  DISP=(OLD,DELETE),DSN=&&MAC,DCB=LRECL=32720","//         DD  DISP=SHR,DSN=SYS2.MACLIB","//         DD  DISP=SHR,DSN=SYS1.MACLIB","//         DD  DISP=SHR,DSN=SYS1.AMODGEN",-
    "//SYSUT1   DD  UNIT=VIO,SPACE=(1700,(600,100))","//SYSUT2   DD  UNIT=VIO,SPACE=(1700,(300,50))","//SYSUT3   DD  UNIT=VIO,SPACE=(1700,(300,50))","//SYSPRINT DD  SYSOUT=*,DCB=BLKSIZE=1089","//SYSPUNCH DD  DISP=(NEW,PASS,DELETE),",-
    "//             UNIT=VIO,SPACE=(TRK,(2,2)),","//             DCB=(BLKSIZE=80,LRECL=80,RECFM=F)","//SYSIN    DD  *","ISTNSC00 CSECT ,","         NETSOL SYSTEM=VS2","         END   ,","/*",-
    "//LKED     EXEC PGM=IEWL,PARM='XREF,LIST,LET,NCAL',REGION=1024K,","//             COND=(4,LT)","//SYSPRINT DD  SYSOUT=*","//SYSLIN   DD  DISP=(OLD,DELETE,DELETE),DSN=*.ASM.SYSPUNCH",-
    "//SYSLMOD  DD  DISP=SHR,DSN=SYS1.VTAMLIB(ISTNSC00)","//SYSUT1   DD  UNIT=VIO,SPACE=(1024,(200,20))"))
  self~build~submit("AOSLOGO",o)
/* what NETSOL does before each screen: when SVC 56 leads into AOSXCF, the locks hold for all systems. Registers 3, 4 and 15 are free there */
::method plexish
  return .array~of("* PLEXISH, or not: does ENQ go through AOSXCF?  Tom Dyer's idea","* Code: Claude (Opus 5.6), 29 December 2026","         MVI   TK5MPLEX,C' '","         MVC   TK5MPLEX+1(L'TK5MPLEX-1),TK5MPLEX","         MVI   TK5MSYS,C' '","         MVC   TK5MSYS+1(L'TK5MSYS-1),TK5MSYS", -
    "         L     R3,16                    CVT","         L     R4,200(R3)               SCVT","         L     R4,132(R4)               SVC TABLE","         L     R4,8*56(R4)              WHERE ENQ BEGINS","         LA    R4,0(R4)","         B     TK5MPLX2", -
    "TK5MPLX1 DC    CL8'AOSPLEX'","         DC    CL13'P L E X I S H'","         DC    CL8'this is '","TK5MPLX2 CLC   4(8,R4),TK5MPLX1","         BNE   TK5MPLX3","         MVC   TK5MPLEX(13),TK5MPLX1+8","         MVC   TK5MSYS(8),TK5MPLX1+21","         L     R4,196(R3)               SMCA", -
    "         MVC   TK5MSYS+8(4),16(R4)      THE NAME OF THE SYSTEM","TK5MPLX3 DS    0H")
::method check                                             /* a new terminal shows nothing until its first key; CLEAR brings the screen */
  m=self~build~machine; m~connection("00C1")~switchOn; d=m~channels~device("00C1"); self~build~go(5); d~press("CLEAR"); do 100 until d~panel~has("Logon ===>"); self~build~go(1); end
  self~build~write("screen.txt",d~panel~rows); return d~panel~has("AOS3xx") & d~panel~has("CUU0C1")
::requires "AosBuild.cls"
::requires "LogonScreen.cls"
