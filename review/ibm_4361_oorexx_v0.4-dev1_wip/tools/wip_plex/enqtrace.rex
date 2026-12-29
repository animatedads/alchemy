numeric digits 20
p=.MvsPlex~new("/home/claude/plex/look","/tmp/guide.kvC9/work/volumes","/home/claude/s370/new/ibm_4361_oorexx_v0.4-dev1",.array~of("TK5R","TK5S"))
p~restore("xcf"); user=.stream~new("/tmp/guide.kvC9/work/jobcard.txt")~arrayin[2]
p~plex~member(2)~stopped="not loaded"; p~machines[1]~cpu~trace=.Enq~new(p~machines[1]~cpu)
p~job(1,.array~of("//ENQT1    JOB (1),'PLEX',CLASS=A,MSGCLASS=A,MSGLEVEL=(1,1),",user,"//S1 EXEC PGM=IEFBR14","//A DD DSN=HERC01.PLEX.TEST,DISP=(NEW,CATLG),UNIT=SYSDA,","//  VOL=SER=TSO001,SPACE=(TRK,1)","//S2 EXEC PGM=IEBGENER","//SYSPRINT DD SYSOUT=*","//SYSIN DD DUMMY","//SYSUT2 DD DSN=HERC01.PLEX.TEST,DISP=OLD,","//  DCB=(RECFM=FB,LRECL=80,BLKSIZE=800)","//SYSUT1 DD *","HELLO","/*","//S3 EXEC PGM=IEFBR14","//A DD DSN=HERC01.PLEX.TEST,DISP=(OLD,DELETE)","//"))
do 120 until p~said[1]~has("$HASP250 ENQT1"); p~go(0.5); end; say p~clock
p~machines[1]~cpu~trace~close
::options digits 20
::class Enq
::method init; expose cpu calls n; use arg cpu; calls=.directory~new; n=0
::method interrupt; return
::method note
  expose cpu calls n
  use arg ia,d,r,c
  x=d[11]
  if x~left(1)=="0A"x then do; s=x~subchar(2)~c2d; if s\=56 & s\=48 then return
    asid=self~w(self~w(548)+0); ascb=self~w(548); tcb=self~w(540); a=r[2]//16777216; n=n+1; t="#"n word("DEQ ENQ",1+(s=56)) "ascb" d2x(ascb) "job" self~jobname(ascb) "tcb" d2x(tcb) "from" d2x(ia) "R1" d2x(r[2])
    say t; do i=1 to 40; e=c~f(a,12); if e==.nil then leave; q=c~f(e~substr(5,4)~c2d//16777216,8); rn=e~substr(9,4)~c2d//16777216; l=e~subchar(2)~c2d; off=0; if l=0 then do; l=c~f(rn,1)~c2d; off=1; end
      say "    " e~left(4)~c2x .S370Text~toAscii(q) l .S370Text~toAscii(c~f(rn+off,min(l,60))); if e~subchar(1)~c2d>127 then leave; a=a+12; end
    calls[d2x(tcb)]=n; return; end
  if ia=145176 | ia=144568 then do; w=calls[d2x(self~w(540))]; say "       entry" d2x(ia) "for #"w "R14" d2x(r[15]) "R3-7" d2x(r[4]) d2x(r[5]) d2x(r[6]) d2x(r[7]) d2x(r[8]); calls["X"d2x(self~w(540))]=r[15]//16777216; return; end
  if calls~items=0 then return; k="X"d2x(self~w(540)); if calls[k]\==.nil then if ia=calls[k] then do; say "       #"calls[d2x(self~w(540))] "returns to R14, R15" d2x(r[16]) "R1" d2x(r[2]); calls~remove(k); end
::method w; expose cpu; use arg a; return cpu~peek(a,4)~c2d//16777216
::method jobname; expose cpu; use arg ascb; a=self~w(ascb+172); if a=0 then a=self~w(ascb+176); if a=0 then return "?"; return .S370Text~toAscii(cpu~peek(a,8))~strip
::method close
::requires "MvsPlex.cls"
