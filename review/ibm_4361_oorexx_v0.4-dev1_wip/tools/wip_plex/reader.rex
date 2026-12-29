numeric digits 20
parse arg mode; if mode="" then mode="GLOBAL"; p=.PlexTest~new("/home/claude/plex/v2","cat"); bad=0; parse value p~marks with a b; times=200
p~command(1,"F AOSXCF,"mode,3); p~command(2,"F AOSXCF,"mode,3); if mode~pos("LOCAL")>0 then do; p~command(1,"F AOSXCF,LOCAL,FORCE",3); p~command(2,"F AOSXCF,LOCAL,FORCE",3); end; parse value p~marks with a b
d=p~card("LD",1); do l over .array~of("//S1 EXEC PGM=IDCAMS","//SYSPRINT DD SYSOUT=*","//IN DD *"); d~append(l); end; do n=1 to 60; d~append(right(n,4,0)"00000000 RECORD OF THE EXPERIMENT"); end; do l over .array~of("/*","//SYSIN DD *"," REPRO INFILE(IN) OUTDATASET(PLEX.THREE)","/*","//"); d~append(l); end; p~job(1,d); call until "HASP250 LD",1
log=.io~new; p~machines[2]~channels~log=log; d=prog("READER",2,"N",60,25); d~appendAll(prog("WRITER",1,"U",6,300)); p~job(1,d); call until "HASP250 READER",1
seen=.array~new; wrote=.array~new; do i=1 to 2; do l over p~said[i]~lines; p1=l~pos("+R "); if p1>0 then seen~append(l~substr(p1+3,8)); p1=l~pos("+W "); if p1>0 then wrote~append(l~substr(p1+3,8)); end; end
t=""; was=""; n=0; do x over seen; if x\==was then do; if was\=="" then t=t was~strip("L","0")"x"n; n=0; was=x; end; n=n+1; end; t=t was"x"n
say mode": the writer wrote" wrote~items "times, the reader on the other system read" seen~items "times and saw:" t; say "    disk operations of the reader's system on TSO002 meanwhile:" log~n
exit
until: use arg what,n; do 200 until count(what,a,b)>=n; p~go(1); end; p~both("ABEND|JCL ERROR|IDC|IOS|VSAM ERR|HASP396",a,b); parse value p~marks with a b; return
count: procedure expose p; use arg t,a=1,b=1; n=0; f=.array~of(a,b); do i=1 to 2; do l over p~said[i]~lines~section(f[i]); if l~pos(t)>0 then n=n+1; end; end; return n
prog: procedure expose p; use arg job,sys,kind,n,pause; d=p~card(job,sys); d~append("//S1 EXEC ASMFCLG,PARM.ASM='LOAD,NODECK'"); d~append("//ASM.SYSIN DD *"); u=(kind="U")
  do l over .array~of("P        CSECT","         STM   14,12,12(13)","         BALR  12,0","         USING *,12","         ST    13,SAVE+4","         LA    13,SAVE","         OPEN  (V)","         LA    10,"n,"LOOP     GET   RPL=R","#A","#B","#C","#D","#E","         MVC   M+"word("6 6",1+u)"(8),REC+4","         WTO   MF=(E,M)","         STIMER WAIT,BINTVL==F'"pause"'","         BCT   10,LOOP","         CLOSE (V)","         L     13,SAVE+4","         LM    14,12,12(13)","         SR    15,15","         BR    14", -
    "M        WTO   '"word("R W",1+u)" ........ ',MF=L","D        DS    D","KEY      DC    CL4'0001'","REC      DS    CL80","SAVE     DC    18F'0'","V        ACB   AM=VSAM,DDNAME=V,MACRF=(KEY,DIR,"word("IN OUT",1+u)")","R        RPL   ACB=V,AREA=REC,AREALEN=80,RECLEN=80,ARG=KEY,"~left(71)"X","               OPTCD=(KEY,DIR,SYN,"word("NUP UPD",1+u)",MVE,FKS,KEQ)","         END")
    if l~left(1)=="#" then do; if \u then iterate; l=word("PACK@D,REC+4(8) AP@D,=P'1' UNPK@REC+4(8),D OI@REC+11,X'F0' PUT@RPL=R",l~subchar(2)~c2d-64); parse var l o "@" q; l="         "o~left(5) q; end; d~append(l); end
  d~append("/*"); d~append("//GO.V DD DSN=PLEX.THREE,DISP=SHR"); d~append("//"); return d
::options digits 20
::class io
::attribute n
::method init; self~n=0
::method io; use arg n; if n="0191" then self~n=self~n+1
::method ended
::requires "PlexTest.cls"
