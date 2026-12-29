/* KICKS for TSO 1.5.0 by Mike Noel: EXEC CICS under TSO. The package is not here and may not be put here: its licence allows passing it on only complete, and
   never its parts in a public repository. Fetch it yourself (README.md) and read its licence; kicks-tso-v1r5m0.xmi goes into WORK.
   This overlay does what its Installation Guide says for Turnkey MVS, as jobs: receive, receive the 26 libraries, KFIX with the names HERC01.KICKSSYS and HERC01.KICKS, the VSAM files.
   Architecture: Tom Dyer. Code of this file: Claude (Opus 5.6), 28 December 2026. */
::class Overlay public subclass AosOverlay
::constant SUM "5e77e0e5e854b18d9c23c0b4354b20d476fa51995ccf7bb7ba42a8c77709ff96"
::constant HLQ "HERC01"
::constant VOLUME "TSO002"
::constant LEVEL "V1R5M0"
::method title; return "KICKS for TSO 1.5.0 (you fetch it)"
::method units; return .array~of("0390","0391","0190","0191","0192")
::method file; return self~build~path("kicks-tso-v1r5m0.xmi")
::method prepare
  if .stream~new(self~file)~query("exists")=="" then self~build~wrong("KICKS is not there: fetch it, read its licence, and put kicks-tso-v1r5m0.xmi into" self~build~work", see README.md")
  a=.array~new; address system "sha256sum '"self~file"'" with output using (a); if a[1]~word(1)\==self~SUM then self~build~wrong("this is not the kicks-tso-v1r5m0.xmi that is known here")
::method run
  build=self~build; h=self~HLQ; v=self~LEVEL; vol=self~VOLUME
  /* 1. the package as a tape with IBM standard labels */
  f=.stream~new(self~file); f~open("read binary"); s=f~charin(1,f~chars); f~close; n=(s~length+3199)%3200; one="KICKS.XMI"~left(17)"KICKS1"||"00010001"||"      "||" 26001 000000"; two="F0320000080"||"40"||"AOS     /KICKS     "||"B"
  tape=.array~of(label("VOL1KICKS10"),label("HDR1"one||"000000IBM OS/VS 370"),label("HDR2"two),""); do i=1 to s~length by 3200; tape~append(s~substr(i,min(3200,s~length-i+1))); end
  tape~appendAll(.array~of("",label("EOF1"one||n~right(6,0)||"IBM OS/VS 370"),label("EOF2"two),"","")); o=.stream~new(build~path("tapes/kicks.aws")); o~open("write replace"); last=0
  do x over tape; mark="A000"x; if x=="" then mark="4000"x; o~charout(d2c(x~length,2)~reverse||d2c(last,2)~reverse||mark||x); last=x~length; end; o~close
  build~machine~connection("0480")~mount("kicks.aws")
  build~submit("AOSKIC1",.array~of("//RECV370  EXEC PGM=RECV370,REGION=4096K","//RECVLOG  DD  SYSOUT=*","//SYSPRINT DD  SYSOUT=*","//XMITIN   DD  UNIT=480,VOL=SER=KICKS1,DISP=OLD,LABEL=(1,SL),","//             DSN=KICKS.XMI",-
    "//SYSUT1   DD  UNIT=SYSDA,SPACE=(TRK,(300,60))","//SYSUT2   DD  DSN="h".KICKS."v".BIGPDS,UNIT=3390,VOL=SER="vol",","//             SPACE=(TRK,(300,60,20)),DISP=(NEW,CATLG,DELETE)","//SYSIN    DD  DUMMY"),9000)
  /* 2. the libraries in it: member, second qualifier, name, tracks as in the package's own job V1R5M0 */
  libs=.array~of("HCB2 KICKS CB2 150","HCOB KICKS COB 150","HCOBCOPY KICKS COBCOPY 150","HGCC KICKS GCC 15","HGCCCOPY KICKS GCCCOPY 15","HINSTLIB KICKS INSTLIB 30","HKIKRPL KICKS KIKRPL 150","HMAPSRC KICKS MAPSRC 45","HOPIDS KICKS OPIDS 15","HSPUFI KICKS SPUFI.IN 15",-
    "SCMDPROC KICKSSYS CLIST 15","SCOB KICKSSYS COB 45","SCOBCOPY KICKSSYS COBCOPY 60","SDOC KICKSSYS DOC 15","SGCC KICKSSYS GCC 15","SGCCCOPY KICKSSYS GCCCOPY 60","SINSTLIB KICKSSYS INSTLIB 30","SKIKRPL KICKSSYS KIKRPL 150","SMACLIB KICKSSYS MACLIB 15",-
    "SMAPSRC KICKSSYS MAPSRC 45","SPROCLIB KICKSSYS PROCLIB 30","SPROCLIZ KICKSSYS PROCLIBZ 30","SSKIKLOD KICKSSYS SKIKLOAD 150","STESTCOB KICKSSYS TESTCOB 30","STESTGCC KICKSSYS TESTGCC 30","STESTFIL KICKSSYS TESTFILE 45")
  o=.array~new; do l over libs; parse var l m q n t; o~appendAll(.array~of("//"m~left(8) "EXEC PGM=RECV370,REGION=4096K,COND=(4,LT)","//RECVLOG  DD  SYSOUT=*","//SYSPRINT DD  SYSOUT=*","//XMITIN   DD  DSN="h".KICKS."v".BIGPDS("m"),DISP=SHR","//SYSUT1   DD  UNIT=SYSDA,SPACE=(TRK,(300,60))",-
    "//SYSUT2   DD  DSN="h"."q"."v"."n",","//             UNIT=3390,VOL=SER="vol",DISP=(NEW,CATLG,DELETE),","//             SPACE=(TRK,("t","t",100))","//SYSIN    DD  DUMMY")); end; build~submit("AOSKIC2",o,12000)
  /* 3. what the CLIST KFIX does, with the names above instead of questions, and our volume for PUB002 */
  o=.array~of("//KFIX     EXEC PGM=PDSUPDTE,PARM=UPDATE,REGION=4096K","//STEPLIB  DD  DSN="h".KICKSSYS."v".SKIKLOAD,DISP=SHR","//SYSTERM  DD  SYSOUT=*","//SYSPRINT DD  DUMMY")
  do l over .array~of("UCB2 KICKS CB2","UCOB KICKS COB","UCOBCPY KICKS COBCOPY","UGCC KICKS GCC","UINST KICKS INSTLIB","UMAPS KICKS MAPSRC","UOPIDS KICKS OPIDS","USPUFI KICKS SPUFI.IN","SCMD KICKSSYS CLIST","SCOB KICKSSYS COB","SCOBCPY KICKSSYS COBCOPY",-
    "SDOC KICKSSYS DOC","SGCC KICKSSYS GCC","SINST KICKSSYS INSTLIB","SMACS KICKSSYS MACLIB","SMAPS KICKSSYS MAPSRC","SPROC KICKSSYS PROCLIB","SPROCZ KICKSSYS PROCLIBZ","STESTC KICKSSYS TESTCOB","STESTG KICKSSYS TESTGCC","STESTF KICKSSYS TESTFILE")
    parse var l d q n; o~append(("//@"d)~left(10) "DD  DSN="h"."q"."v"."n",DISP=SHR"); end
  o~appendAll(.array~of("//SYSIN    DD  *","K.S.<"h".S.<","K.U.<"h".U.<","'K.<'"h".<","=K.<="h".<","(K.<("h".<",".S.<.KICKSSYS.<",".U.<.KICKS.<","TCP(1$)<TCP(2$)<","PUB002<"vol"<","/*")); build~submit("AOSKIC3",o,12000,4)        /* 4: a library had nothing to change */
  /* 4. its VSAM files, by its own jobs; only the JOB statement is ours */
  do x over .array~of("KICKS.INSTLIB LOADMUR","KICKS.INSTLIB LOADTAC","KICKS.INSTLIB LOADSDB","KICKSSYS.INSTLIB LODINTRA","KICKSSYS.INSTLIB LODTEMP")
    parse var x q "." n m; t=build~member(h"."q"."v"."n,m); do while t~items>0; l=t[1]; t~delete(1); if l~word(2)="JOB" then leave; end
    e=0; do i=1 to t~items; if t[i]~strip=="//" then do; e=i; leave; end; end; if e>0 then t=t~section(1,e); build~submit("AOS"m~left(5),t,9000,4)
  end
  build~submit("AOSKIC9",.array~of("//DELETE   EXEC PGM=IDCAMS","//SYSPRINT DD  SYSOUT=*","//SYSIN    DD  *","  DELETE "h".KICKS."v".BIGPDS NONVSAM","/*"))
::method check                                             /* a person at a terminal: logon, KICKS, its first screen, KSSF. User and password are those of your job card */
  build=self~build; c=build~card~toString("L"," "); parse var c "USER=" user "," ; parse var c "PASSWORD=" word .; user=user~word(1); parse var word word ","; if user="" | word="" then return self~in("","USER= and PASSWORD= in jobcard.txt")
  m=build~machine; m~connection("00C2")~switchOn; d=m~channels~device("00C2"); p=d~panel; build~go(5); d~press("CLEAR"); if \build~see(p,"Logon ===>") then return self~lost("the logon screen",p)
  p~typeHere(user); d~press("ENTER"); if \build~see(p,"PASSWORD") then return self~lost("the question for the password",p); p~typeHere(word); d~press("ENTER"); if \self~ready(d) then return self~lost("READY after the logon",p)
  p~typeHere("EXEC '"self~HLQ".KICKSSYS."self~LEVEL".CLIST(KICKS)'"); d~press("ENTER"); do 40 until p~has("Mike Noel"); if \build~see(p,.array~of("***","Mike Noel"),120) then leave; if p~has("***") then do; d~press("ENTER"); build~go(20); end; end
  build~write("kicks.txt",p~rows); if \p~has("Mike Noel") then return self~lost("the first screen of KICKS",p)
  do 9 while p~has("Mike Noel"); build~see(p,"nothing",5); d~press("CLEAR"); build~see(p,"Mike Noel",20); end; p~typeHere("KSSF"); d~press("ENTER"); if \self~ready(d) then return self~lost("READY after KSSF",p); p~typeHere("LOGOFF"); d~press("ENTER"); build~see(p,"nothing",5); return .true
/* ENTER at every *** and PF3 at every full screen, until READY stays. A key goes in once, and then we wait as at a locked keyboard: ISPF takes seconds to
   end, and a PF3 every two seconds keeps it from ending at all. The READY between two steps of the logon procedure does not count */
::method ready
  use arg d; p=d~panel; build=self~build
  do 30
    if \build~see(p,.array~of("READY","***","===>"),90) then return .false
    last=self~last(p)
    select
      when last=="READY" then do; build~see(p,"nothing",8); if self~last(p)=="READY" then return .true; end
      when last=="***" then do; d~press("ENTER"); build~see(p,"nothing",2); end
      when p~has("===>") then do; d~press("PF3"); build~see(p,.array~of("READY","***"),60); end
      otherwise build~see(p,"nothing",2)
    end
  end; return .false
::method last private; use arg p; x=""; do l over p~rows; if l~strip\=="" then x=l~strip; end; return x
::method lost; use arg what,p; self~build~write("lost.txt",p~rows); return self~in("",what", see lost.txt")
::routine label; use arg text; return .S370Text~toEbcdic(text~left(80))
::requires "AosBuild.cls"
