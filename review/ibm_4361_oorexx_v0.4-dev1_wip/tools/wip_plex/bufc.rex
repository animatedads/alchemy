numeric digits 20
p=.PlexTest~new("/home/claude/plex/v1","cat"); parse value p~marks with a b
d=p~card("LOOK",1); do l over .array~of("//S1 EXEC PGM=IDCAMS","//SYSPRINT DD SYSOUT=*","//IN DD *"); d~append(l); end; do k=1 to 200; d~append(right(k,4,0)"00000000 RECORD"); end
do l over .array~of("/*","//SYSIN DD *"," REPRO INFILE(IN) OUTDATASET(PLEX.THREE)","/*","//S2 EXEC ASMFCLG,PARM.ASM='LOAD,NODECK'","//ASM.SYSIN DD *","L        CSECT","         STM   14,12,12(13)","         BALR  12,0","         USING *,12","         ST    13,SAVE+4","         LA    13,SAVE","         OPEN  (V)","         LA    6,30","LOOP     LA    1,R","         GET   RPL=(1)","         MVC   M+9(12),REC","         WTO   MF=(E,M)","         LA    2,V","         LA    3,1911","         L     4,=F'2000000'","         BCT   4,*","         BCT   6,LOOP", -
 "         ABEND 1","M        WTO   'GOT ............',MF=L","SAVE     DC    18F'0'","V        ACB   AM=VSAM,DDNAME=V,MACRF=(KEY,DIR,OUT)","REC      DS    CL80","KEY      DC    CL4'0001'","R        RPL   ACB=V,AREA=REC,AREALEN=80,RECLEN=80,ARG=KEY,"~left(71)"X","               OPTCD=(KEY,DIR,SYN,NUP,MVE,FKS,KEQ)","         END","/*","//GO.V DD DSN=PLEX.THREE,DISP=SHR","//"); d~append(l); end
log=.io~new; p~machines[1]~channels~log=log; p~job(1,d); do 60 until count()=2; p~go(0.2); end
c=p~machines[1]~cpu; x="E3E2D6F0"x
/* find our address space: run until the ACB of the program is there */
do 20000 until found(); p~machines[1]~run(97); end; say "ACB" d2x(acb) "AMBL" d2x(ambl) "AMB" d2x(amb) "index AMB" d2x(ix) "data BUFC" d2x(db) "index BUFC" d2x(ib) "keys" d2x(c~storageKey(c~real(db))) d2x(c~storageKey(c~real(acb)))
do try over .array~of("nothing","nothing","data 01 off","nothing","data 04 off","nothing","data 05 off","nothing","index 01 off","index 04 off","both 05 off","nothing")
  do 20000 until here(); p~machines[1]~run(97); end
  before=show(); if try\="nothing" then do; parse var try which bits .; if which="data" | which="both" then call flip db,bits; if which="index" | which="both" then call flip ib,bits; end
  io0=log~n; m0=count(); do until count()>m0; p~go(0.05); end; say try~left(14) "-> disk operations" (log~n-io0) "  flags before" before
end
exit
flip: procedure expose c; use arg h,bits; n=c~f(h+1,1)~c2d; if n=1 then n=1; do i=0 to n-1; q=h+24+64*i; if c~f(q+20,4)=="00000000"x then iterate; v=c~f(q+1,1); if \c~s(q+1,bitand(v,bitxor(x2c(bits),"FF"x))) then say "not stored"; end; return
show: s=""; do h over .array~of(db,ib); do i=0 to c~f(h+1,1)~c2d-1; q=h+24+64*i; s=s c~f(q,2)~c2x; end; s=s "|"; end; return s
count: n=0; do l over p~said[1]~lines~section(a); if l~pos("+GOT")>0 then n=n+1; end; return n
found: r=c~gpr(3); if r\=1911 then return .false; acb=c~gpr(2)//16777216; return inside()
inside: ambl=w(acb+4); if ambl<4096 then return .false; if w(ambl+8)\=acb then return .false; amb=w(ambl+x2d("34")); ix=w(ambl+x2d("38")); db=w(amb+8); ib=w(ix+8); return db>4096
here: if c~gpr(3)\=1911 | c~gpr(2)//16777216\=acb then return .false; if c~pswString~subchar(2)~c2d//2=0 then return .false; return inside()
w: x=c~f(arg(1),4); if x==.nil then return 0; return x~c2d//16777216
::options digits 20
::class io
::attribute n
::method init; self~n=0
::method io; use arg n; if n="0191" then self~n=self~n+1
::method ended
::requires "PlexTest.cls"
