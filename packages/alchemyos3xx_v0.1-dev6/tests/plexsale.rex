/* plexsale.rex - tickets are sold on both systems of a sysplex from one VSAM file, and one of them loses its power.   Started by plexsale.sh, after aos.sh plex
     sell MODE NAME             900 seats, six sellers that begin together; a state NAME when 300 are sold; then to the end without an accident. MODE GLOBAL or LOCAL (no locks: the control)
     pull NAME SYSTEM PAUSE     goes on from that state, lets PAUSE tenths of a millisecond go by, cuts the power of SYSTEM (1 or 2), waits for the end, counts
                                PAUSE-hold: waits until SYSTEM has a seat in its hands.  PAUSE-after: until it has written the seat and has not printed the ticket
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 December 2026 */
numeric digits 20
parse arg . volumes room what rest; base=room"/plex"; names=.array~of("TK5R","TK5S"); seats=900; cards=.stream~new(room"/jobcard.txt")~arrayin
if what="sell" then do; parse var rest mode work; work=room"/"work; call SysMkDir work; address command "cp" base"/aos.plex*" work"/"; end
else do; parse var rest from which pause; from=room"/"from; work=from"_"which"_"pause; call SysMkDir work; address command "cp" from"/sold300* " work"/"; end
do n over names; call SysMkDir work"/"n; call SysFileDelete work"/"n"/prt00e.txt"; end
p=.AosPlex~new(work,room"/volumes",value("AOS_EMULATOR",,"ENVIRONMENT"),names,room"/layers",,.stream~new(room"/layers/applied.txt")~arrayin~makestring("L"," ")~pos("20-services")>0); old=.array~new
if what="sell" then do
  p~restore("aos.plex");
  call ams 1,"CAT1"," DEFINE ALIAS(NAME(PLEX) RELATE(SYS1.UCAT.TSO)) CATALOG(SYS1.MCAT.TK5)"
  call ams 2,"CAT2"," DEFINE ALIAS(NAME(PLEX) RELATE(SYS1.UCAT.TSO)) CATALOG(SYS1.MCAT.TK5)"
  d=card("FILE","/*JOBPARM SYSAFF=TK5R"); do l over .array~of("//S1 EXEC PGM=IDCAMS","//SYSPRINT DD SYSOUT=*","//PLEXV DD UNIT=SYSDA,VOL=SER=TSO002,DISP=SHR","//IN DD *"); d~append(l); end; do n=1 to seats; d~append(right(n,4,0)"FREE"); end
  do l over .array~of("//SYSIN DD *"," DEFINE CLUSTER(NAME(PLEX.SEATS) INDEXED KEYS(4 0) -","   RECORDSIZE(80 80) FILE(PLEXV) VOL(TSO002) CYL(1 1) UNIQUE -","   SHAREOPTIONS(4 4)) CATALOG(SYS1.UCAT.TSO)"," REPRO INFILE(IN) OUTDATASET(PLEX.SEATS)","//"); d~append(l); end
  p~job(1,d); call until "$HASP250 FILE",1; call show "ABEND|JCL ERR|HASP396"; do i=1 to 2; p~machines[i]~connection("000E")~page; do l over .stream~new(work"/"names[i]"/prt00e.txt")~arrayin; if l~pos("IDC3")>0 then say "   " names[i] l~strip; end; end
  if mode="LOCAL" then do i=1 to 2; p~command(i,"F AOSXCF,LOCAL,FORCE",4); end
  d1=.array~new; d2=.array~new; do n=1 to 6; if n//2 then d1~appendAll(seller("SELL"n)); else d2~appendAll(seller("SELL"n)); end; p~job(1,d1); p~job(2,d2)
  call until "+SEAT",1; do 2000 until tickets()~items>=300; p~go(0.05); end; p~note(tickets()~items "seats are sold"); p~save("sold300"); f=.stream~new(work"/sold300.said"); f~open("write replace"); do t over tickets(); f~lineout(t); end; f~close
  call until "$HASP250 SELL",6; call count
end
else do
  old=.stream~new(from"/sold300.said")~arrayin; p~restore("sold300"); parse var pause pause "-" aim; p~plex~run(pause*1000)
  if aim\=="" then do until aim="hold" | held>=20; do 100000 while holds(which); p~plex~run(500); end; do 100000 until holds(which); p~plex~run(500); end; held=0
    if aim="after" then do; b=p~clock; p~plex~quantum=50; do 1000000 while holds(which); p~plex~run(50); end; held=(p~clock-b)*1000; end; end      /* a seat that is thought about is a sale; looking at one that is taken is short */
  p~plex~quantum=3000; t=tickets(); n=0; do x over t; if x~word(1)=names[which] then n=n+1; end
  p~note("****" names[which] "loses its power after" t~items "tickets," n "of them its own"); p~plex~member(which)~stopped="not loaded"; pulled=t~items
  do n over p~plex~structures~allIndexes~sort; x=p~plex~structures[n]; if x~kind\=1 then iterate; do o over x~state~allIndexes~sort; o=o~substr(2)~x2c; if o~pos(.S370Text~toEbcdic("AOSVSAM"))=0 then iterate; w=""; do y over x~lock(o)["holders"]; w=w names[y[1]~number]; end; say "    lock" .S370Text~toAscii(o)~translate(" ","00"x)~space "holders:" w; end; end
  call until "HAS SOLD",6-0; p~go(20); call show "ABEND|HASP160|TAKE|AOSX0|$E SYS|VSAM ERR"; call count
end
exit
until: use arg text,n; do 1200 until met>=n; met=0; do i=1 to 2; do l over p~said[i]~lines; if l~pos(text)>0 then met=met+1; end; end; if what="pull" & text="HAS SOLD" then if finished() then leave; p~go(0.5); end; return
holds: do n over p~plex~structures~allIndexes; x=p~plex~structures[n]; if x~kind\=1 then iterate; do o over x~state~allIndexes; o=o~substr(2)~x2c; if o~pos(.S370Text~toEbcdic("AOSVSAM"))=0 then iterate; do y over x~lock(o)["holders"]; if y[1]~number=arg(1) then return .true; end; end; end; return .false
/* nobody works any more: the last ticket is long ago */
finished: k0=tickets()~items; if \var("last") then do; last=k0; since=p~clock; end; if k0\=last then do; last=k0; since=p~clock; end; return p~clock-since>150
show: do i=1 to 2; do l over p~said[i]~lines; do t over arg(1)~makearray("|"); if l~pos(t)>0 then do; say "   " names[i] l~left(100); leave; end; end; end; end; return
/* each ticket: SYSTEM SEAT SELLER */
tickets: a=old~copy; do i=1 to 2; do l over p~said[i]~lines; k=l~pos("+SEAT "); if k>0 then a~append(names[i] l~substr(k+6,4) l~substr(k+19,5)); end; end; return a
count: sys=1; if what="pull" then sys=3-which; p~machines[sys]~connection("000E")~page; call SysFileDelete work"/"names[sys]"/prt00e.txt"
  d=card("SEE","/*JOBPARM SYSAFF="names[sys]); do l over .array~of("//S1 EXEC PGM=IDCAMS","//SYSPRINT DD SYSOUT=*","//SYSIN DD *"," VERIFY DATASET(PLEX.SEATS)"," PRINT INDATASET(PLEX.SEATS) CHARACTER","//"); d~append(l); end; p~job(sys,d); call until "$HASP250 SEE",1; p~go(3); p~machines[sys]~connection("000E")~page
  do l over .stream~new(work"/"names[sys]"/prt00e.txt")~arrayin; if l~pos("IDC3")>0 then say "    SEE:" l~strip; end
  owner=.directory~new; free=0; lines=.stream~new(work"/"names[sys]"/prt00e.txt")~arrayin; do l over lines; l=l~strip; s=l~left(4); if \s~datatype("W") | l~pos("KEY")>0 then iterate; o=l~substr(5)~word(1); if o="FREE" then free=free+1; else if o~left(4)="SELL" then owner[s]=o; end
  sold=.directory~new; twice=0; lost=0; wrong=0; by=.directory~new; do t over tickets(); s=t~word(2); if sold[s]\==.nil then twice=twice+1; sold[s]=t~word(3); k=t~word(1) t~word(3); if by[k]==.nil then by[k]=0; by[k]=by[k]+1; if owner[s]==.nil then lost=lost+1; end
  silent=0; do s over owner~allIndexes~sort; if sold[s]==.nil then do; silent=silent+1; say "    in doubt: seat" s "belongs to" owner[s]", no ticket was printed"; end; else if owner[s]\=sold[s] then wrong=wrong+1; end
  do k over by~allIndexes~sort; say "   " k "sold" by[k]; end
  say "RESULT" arg(1)":" tickets()~items "tickets," owner~items "seats taken," free "free; sold twice" twice", ticket without a seat" lost", another name in the file" wrong", in doubt" silent; return
card: use arg job,more=""; a=.array~of("//"job~left(8) cards[1]~subword(2)); do ci=2 to cards~items; a~append(cards[ci]); end; if more\=="" then a~append(more); return a
ams: a=card(arg(2),"/*JOBPARM SYSAFF="names[arg(1)]); do l over .array~of("//S1 EXEC PGM=IDCAMS","//SYSPRINT DD SYSOUT=*","//PLEXV DD UNIT=SYSDA,VOL=SER=TSO002,DISP=SHR","//SYSIN DD *"); a~append(l); end; do i=3 to arg(); a~append(arg(i)); end; a~append("//"); p~job(arg(1),a); call until "$HASP250" arg(2),1; return
seller: use arg job; a=card(job,"/*JOBPARM RESTART=Y"); a~append("//S1 EXEC ASMFCLG,PARM.ASM='LOAD,NODECK'"); a~append("//ASM.SYSIN DD *")
  do l over .array~of("SELL     CSECT","         STM   14,12,12(13)","         BALR  12,0","         USING *,12","         ST    13,SAVE+4","         LA    13,SAVE","         OPEN  (V)", -
    "         TIME  BIN","         LR    1,0","         SR    0,0","         D     0,=F'2000'","         LA    1,2000","         SR    1,0","         ST    1,D","         STIMER WAIT,BINTVL=D", -
    "         LA    10,"seats,"         LA    11,1","         SR    9,9","LOOP     CVD   11,D","         OI    D+7,15","         UNPK  KEY,D","         GET   RPL=R","         LTR   15,15","         BNZ   ERR", -
    "         CLC   REC+4(4),=C'FREE'","         BNE   TAKEN","         STIMER WAIT,BINTVL=THINK","         MVC   REC+4(8),=CL8'"job"'","         PUT   RPL=R","         LTR   15,15","         BNZ   ERR","         LA    9,1(9)","         MVC   M+9(4),KEY","         WTO   MF=(E,M)","         STIMER WAIT,BINTVL=PAY","         B     NEXT", -
    "TAKEN    ENDREQ RPL=R","NEXT     LA    11,1(11)","         BCT   10,LOOP","         CVD   9,D","         OI    D+7,15","         UNPK  E+19(4),D","         WTO   MF=(E,E)","         B     DONE", -
    "ERR      WTO   'VSAM ERR IN "job"'","DONE     CLOSE (V)","         L     13,SAVE+4","         LM    14,12,12(13)","         SR    15,15","         BR    14", -
    "M        WTO   'SEAT .... SOLD BY "job"',MF=L","E        WTO   '"job" HAS SOLD ....',MF=L","PAY      DC    F'30'","THINK    DC    F'3'","D        DS    D","KEY      DS    CL4","REC      DS    CL80","SAVE     DC    18F'0'", -
    "V        ACB   AM=VSAM,DDNAME=V,MACRF=(KEY,DIR,OUT)","R        RPL   ACB=V,AREA=REC,AREALEN=80,RECLEN=80,ARG=KEY,"~left(71)"X","               OPTCD=(KEY,DIR,SYN,UPD,MVE,FKS,KEQ)","         LTORG","         END"); a~append(l); end
  a~append("/*"); a~append("//GO.V DD DSN=PLEX.SEATS,DISP=SHR"); a~append("//"); return a
::options digits 20
::requires "AosPlex.cls"
