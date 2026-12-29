numeric digits 20
p=.PlexTest~new("/home/claude/plex/v2","grs"); bad=0; mcat="SYS1.MCAT.TK5"
p~command(1,"F AOSXCF,GLOBAL",3); p~command(2,"F AOSXCF,GLOBAL",3)
say "== a user catalog on the shared disk"; parse value p~marks with a b
p~job(1,ams("CAT1",1," DEFINE UCAT(NAME(SYS1.UCAT.PLEX) FILE(PLEXV) VOL(TSO002) -","   CYL(10) BUFSP(8192) NRVBL)"," DEFINE ALIAS(NAME(PLEX) RELATE(SYS1.UCAT.PLEX)) CATALOG("mcat")")); call until "HASP250 CAT1",1
p~job(1,ams("CAT2",2," IMPORT CONNECT OBJECTS((SYS1.UCAT.PLEX DEVICETYPE(3390) -","   VOLUMES(TSO002))) CATALOG("mcat")"," DEFINE ALIAS(NAME(PLEX) RELATE(SYS1.UCAT.PLEX)) CATALOG("mcat")")); call until "HASP250 CAT2",1
call out "CAT"
say "== a file defined on one system, seen on the other"
p~job(1,ams("DEF1",1," DEFINE CLUSTER(NAME(PLEX.FOUR) INDEXED KEYS(4 0) -","   RECORDSIZE(80 80) FILE(PLEXV) VOL(TSO002) CYL(1 1) UNIQUE -","   SHAREOPTIONS(4 4)) CATALOG(SYS1.UCAT.PLEX)"," DEFINE CLUSTER(NAME(PLEX.THREE) INDEXED KEYS(4 0) -","   RECORDSIZE(80 80) FILE(PLEXV) VOL(TSO002) CYL(1 1) UNIQUE -","   SHAREOPTIONS(3 3)) CATALOG(SYS1.UCAT.PLEX)")); call until "HASP250 DEF1",1
p~job(1,ams("LIST2",2," LISTCAT ENTRIES(PLEX.FOUR PLEX.THREE) ALL")); call until "HASP250 LIST2",1; call out "DEF|LIST"
p~save("cat"); exit
ams: use arg job,sys; d=p~card(job,sys); do l over .array~of("//S1 EXEC PGM=IDCAMS","//SYSPRINT DD SYSOUT=*","//PLEXV DD UNIT=SYSDA,VOL=SER=TSO002,DISP=SHR","//SYSIN DD *"); d~append(l); end; do i=3 to arg(); d~append(arg(i)); end; d~append("/*"); d~append("//"); return d
until: use arg t,n; do 100 until count(t,a,b)>=n; p~go(1); end; p~both("ABEND|JCL ERROR|IEC|IDC|IOS",a,b); parse value p~marks with a b; return
count: procedure expose p; use arg t,a=1,b=1; n=0; f=.array~of(a,b); do i=1 to 2; do l over p~said[i]~lines~section(f[i]); if l~pos(t)>0 then n=n+1; end; end; return n
out: use arg jobs; do i=1 to 2; p~machines[i]~connection("000E")~page; f=.stream~new("/home/claude/plex/v2/"word("TK5R TK5S",i)"/prt00e.txt"); if f~query("exists")=="" then iterate; do l over f~arrayin; if l~pos("IDC")>0 | (l~pos("CONDITION")>0 & \(l~pos("CODE WAS 0")>0)) | l~pos("SHROPTNS")>0 | l~pos("CLUSTER ----")>0 then say "   " word("TK5R TK5S",i) l~strip~left(110); end; f~close; call SysFileDelete "/home/claude/plex/v2/"word("TK5R TK5S",i)"/prt00e.txt"; end; return
::options digits 20
::requires "PlexTest.cls"
