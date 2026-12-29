numeric digits 20
parse arg from what; if from="" then from="grs"
p=.PlexTest~new("/home/claude/plex/l4",from); bad=0; vol="UNIT=SYSDA,VOL=SER=TSO002"
if what\="noreserve" then do
say "== 1 one record, two systems, 60 updates each"
d=p~card("MKCTR",1); do l over .array~of("//S1 EXEC PGM=IEBGENER","//SYSPRINT DD DUMMY","//SYSIN DD DUMMY","//SYSUT2 DD DSN=PLEX.COUNTER,DISP=(NEW,KEEP),"vol",","//  SPACE=(TRK,1),DCB=(RECFM=F,LRECL=80,BLKSIZE=80)","//SYSUT1 DD *","00000000","/*","//"); d~append(l); end; p~job(1,d); do 30 until count("HASP250 MKCTR")=1; p~go(1); end
do mode over .array~of("LOCAL","GLOBAL")
  if mode="GLOBAL" then do; p~command(1,"F AOSXCF,GLOBAL",3); p~command(2,"F AOSXCF,GLOBAL",3); end
  was=counter(); parse value p~marks with a b; d=adder("ADD1",1); d~appendAll(adder("ADD2",2)); p~job(1,d); t=p~clock; do 200 until count("HASP250 ADD",a,b)=2; p~go(1); end; p~both("ABEND|JCL ERROR",a,b)
  n=counter()-was; say "    " mode":" n "of 120 have arrived," p~clock-t "seconds"; if mode="LOCAL" then call check n>=60 & n<120,"without locks across systems some get lost"; else call check n=120,"with them none"
end
end
else do; p~command(1,"F AOSXCF,GLOBAL",3); p~command(2,"F AOSXCF,GLOBAL",3); end
say "== 2 both make and delete data sets on the disk at the same time"; parse value p~marks with a b
do i=1 to 2; d=.array~new; do k=1 to 10; j="NEW"i||k~right(2,0); d~appendAll(p~card(j,i)); do q=1 to 6; d~append("//S"q "EXEC PGM=IEFBR14"); d~append("//A DD DSN=PLEX."j".N"q",DISP=(NEW,KEEP),"vol","); d~append("//  SPACE=(TRK,(1,1)),DCB=(RECFM=FB,LRECL=80,BLKSIZE=800)"); end; do q=2 to 6 by 2; d~append("//D"q "EXEC PGM=IEFBR14"); d~append("//A DD DSN=PLEX."j".N"q",DISP=(OLD,DELETE),"vol); end; d~append("//"); end; deck.i=d; end
p~job(1,deck.1); p~job(2,deck.2); do 200 until count("HASP250 NEW",a,b)=20; p~go(1); end; p~both("ABEND|JCL ERROR|IEC6",a,b)
call vtoc; say "     told busy by the hardware:" p~machines[1]~channels~counts["SIO 1 reserved"] "and" p~machines[2]~channels~counts["SIO 1 reserved"] "times"
if what\="noreserve" then do
say "== 3 one library, members from both"; parse value p~marks with a b
d=p~card("MKLIB",1); d~append("//S1 EXEC PGM=IEFBR14"); d~append("//A DD DSN=PLEX.LIB,DISP=(NEW,KEEP),"vol","); d~append("//  SPACE=(TRK,(5,1,5)),DCB=(RECFM=FB,LRECL=80,BLKSIZE=800)"); d~append("//"); p~job(1,d); do 30 until count("HASP250 MKLIB")=1; p~go(1); end
do i=1 to 2; d=.array~new; do k=1 to 8; d~appendAll(p~card("MEM"i||k,i)); do l over .array~of("//S1 EXEC PGM=IEBUPDTE,PARM=NEW","//SYSPRINT DD SYSOUT=*","//SYSUT2 DD DSN=PLEX.LIB,DISP=OLD,"vol,"//SYSIN DD *","./ ADD NAME=M"i||k,"THIS IS MEMBER M"i||k,"/*","//"); d~append(l); end; end; deck.i=d; end
p~job(1,deck.1); p~job(2,deck.2); do 200 until count("HASP250 MEM",a,b)=16; p~go(1); end; p~both("ABEND|JCL ERROR",a,b)
x=.array~new; do i=1 to 2; do k=1 to 8; x~append("M"i||k); end; end; call library x
end
p~save("disk"); say word("PASS FAIL",1+(bad>0)) "one disk for two systems"; exit bad>0
check: use arg ok,t; say word("  WRONG   ok",1+ok) t; if \ok then bad=bad+1; return
count: procedure expose p; use arg t,a=1,b=1; n=0; f=.array~of(a,b); do i=1 to 2; do l over p~said[i]~lines~section(f[i]); if l~pos(t)>0 then n=n+1; end; end; return n
/* the labels of the disk, read past MVS: name -> extents as first and last track */
labels: procedure expose p; v=p~machines[1]~channels~device("0191")~volume; h=v~heads; o=.array~new
  do t=0 to 44; do r over v~track(t%h,t//h); if r[2]~length=44 & r[3]~length=96 then if r[3]~subchar(1)=="F1"x then do; e=.array~of(.S370Text~toAscii(r[2])~strip); n=r[3]~subchar(16)~c2d
    do i=0 to min(n,3)-1; y=r[3]~substr(62+10*i,10); if y~subchar(1)\=="00"x then e~append(y~substr(3,2)~c2d*h+y~substr(5,2)~c2d y~substr(7,2)~c2d*h+y~substr(9,2)~c2d); end; o~append(e); end; end; end; return o
vtoc: procedure expose p bad; use=.directory~new; names=.set~new; twice=0; n=0; dup=0
  do e over labels(); if names~hasIndex(e[1]) then dup=dup+1; names~put(e[1]); if e[1]~pos(".N")>0 then n=n+1; do i=2 to e~items; parse value e[i] with f l; do t=f to l; if use[t]\==.nil then do; twice=twice+1; if twice<4 then say "     track" t "belongs to" use[t] "and" e[1]; end; use[t]=e[1]; end; end; end
  call check n=60,n "of 60 data sets are there"; call check dup=0 & twice=0,"no name twice" dup", no track given twice" twice; return
file: procedure expose p; use arg dsn; v=p~machines[1]~channels~device("0191")~volume; h=v~heads; do e over labels(); if e[1]==dsn then do; parse value e[2] with f l; o=.array~new; do t=f to l; do r over v~track(t%h,t//h)~section(2); o~append(r); end; end; return o; end; end; return .array~new
counter: r=file("PLEX.COUNTER"); return .S370Text~toAscii(r[1][3]~left(8))
library: procedure expose p bad; use arg want; dir=""; do r over file("PLEX.LIB"); if r[2]~length=8 & r[3]~length=256 then dir=dir .S370Text~toAscii(r[3]); end; miss=""; do m over want; if dir~pos(m)=0 then miss=miss m; end; call check miss="","all" want~items "members are in the directory" miss; return
adder: procedure expose p vol; use arg job,sys; d=p~card(job,sys); d~append("//S1 EXEC ASMFCLG,PARM.ASM='LOAD,NODECK'"); d~append("//ASM.SYSIN DD *")
  do l over .array~of("ADDER    CSECT","         STM   14,12,12(13)","         BALR  12,0","         USING *,12","         ST    13,SAVE+4","         LA    13,SAVE","         LA    10,60","LOOP     ENQ   (Q,R,E,4,SYSTEMS)","         OPEN  (CTR,(UPDAT))","         GET   CTR","         PACK  D,0(8,1)","         AP    D,=P'1'","         UNPK  0(8,1),D","         OI    7(1),X'F0'","         PUTX  CTR","         CLOSE (CTR)","         DEQ   (Q,R,4,SYSTEMS)","         BCT   10,LOOP", -
   "         L     13,SAVE+4","         LM    14,12,12(13)","         SR    15,15","         BR    14","Q        DC    CL8'PLEXQ'","R        DC    CL4'CTR1'","D        DS    D","SAVE     DC    18F'0'","CTR      DCB   DDNAME=CTR,DSORG=PS,MACRF=(GL,PL),EODAD=0","         END","/*","//GO.CTR DD DSN=PLEX.COUNTER,DISP=SHR,"vol,"//"); d~append(l); end; return d
::options digits 20
::requires "PlexTest.cls"
