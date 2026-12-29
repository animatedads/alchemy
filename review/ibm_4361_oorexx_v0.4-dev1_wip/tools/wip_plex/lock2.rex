numeric digits 20
parse arg from; if from="" then from="grs"
p=.PlexTest~new("/home/claude/plex/l2",from); d=.array~new; bad=0
do i=1 to 2; do n over .array~of("SHARED","A","B"); d~appendAll(p~make("MK"i||n~left(5)~strip,i,"PLEX."n)); end; end; p~job(1,d); do 40 until count("HASP250 MK")=6; p~go(1); end
p~command(1,"F AOSXCF,GLOBAL",3); p~command(2,"F AOSXCF,GLOBAL",3)

say "== 1 every form of ENQ, scope SYSTEMS"; parse value p~marks with a b
one=.array~of("ENQ   (Q,R,E,4,SYSTEMS)","TELL  'Q1 HAS IT'","STIMER WAIT,BINTVL==F'800'","TELL  'Q1 GOES WITHOUT DEQ'","ABEND 123")
two=.array~of("ENQ   (Q,R,E,4,SYSTEMS),RET=TEST","CODE  TEST","ENQ   (Q,R,E,4,SYSTEMS),RET=USE","CODE  USE","ENQ   (Q,R,E,4,SYSTEMS)","TELL  'Q2 HAS IT'","ENQ   (Q,R,E,4,SYSTEMS),RET=HAVE","CODE  HAVE","DEQ   (Q,R,4,SYSTEMS)", -
  "ENQ   (Q,R,S,4,SYSTEMS),RET=USE","CODE  SHARE","ENQ   (Q,R,E,4,SYSTEMS),RET=CHNG","CODE  CHNG","DEQ   (Q,R,4,SYSTEMS)","ENQ   (Q,R,E,4,SYSTEMS),RET=TEST","CODE  FREE")
p~job(1,program("ENQ1",1,one)); do 30 until p~said[1]~has("+Q1 HAS IT",a); p~go(1); end; p~job(1,program("ENQ2",2,two)); do 60 until p~said[2]~has("$HASP250 ENQ2",b); p~go(1); end
p~both("+Q|IS WAITING|SYSTEM COMPLETION|IEF450",a,b); text=""; do l over p~said[2]~lines~section(b); if l~pos("+Q2 ")>0 & l~pos("CODE")>0 then text=text l~substr(l~pos("+Q2 ")+4)~changestr("CODE","")~space(0); end
call check text=" TEST4 USE4 HAVE8 SHARE0 CHNG0 FREE0","the codes are those of MVS:" text

say "== 2 the data sets of two jobs crosswise, eight times"; parse value p~marks with a b; d=.array~new
do k=1 to 4; d~appendAll(two("X1"k,1,"PLEX.A","PLEX.B")); d~appendAll(two("X2"k,2,"PLEX.B","PLEX.A")); end; p~job(1,d); t=p~clock; do 150 until count("HASP250 X",a,b)=8; p~go(1); end
call check count("HASP250 X",a,b)=8,"all 8 ended, after" p~clock-t "seconds; told to wait" count("AOSX020I",a,b) "times"; call overlap "X"

say "== 3 shared data sets are shared"; parse value p~marks with a b; d=p~hold("SHR1",1,"PLEX.SHARED","SHR",500); d~appendAll(p~hold("SHR2",2,"PLEX.SHARED","SHR",500)); p~job(1,d); do 40 until count("HASP250 SHR",a,b)=2; p~go(1); end
call check count("AOSX020I",a,b)=0,"nobody waited"

say "== 4 the switch"; parse value p~marks with a b; call show p~command(1,"F AOSXCF,LOCAL",3); call check p~said[1]~has("AOSX022E",a),"not while others are there"; call show p~command(1,"F AOSXCF,LOCAL,FORCE",3); call check p~said[1]~has("AOSX024I",a),"but when forced"
p~job(1,p~hold("OLD1",1,"PLEX.SHARED","OLD",1500)); d=p~hold("OLD2",2,"PLEX.SHARED","OLD",1500); do 20 until p~said[1]~has("+OLD1     HAS IT",a); p~go(1); end; p~job(1,d); do 20 until p~said[2]~has("+OLD2     HAS IT",b); p~go(1); end
parse value p~marks with a2 b2; call show p~command(1,"F AOSXCF,GLOBAL",3); call check p~said[1]~has("AOSX023E PLEX.SHARED",a2) & p~said[1]~has("AOSX024I",a2),"both have it: it refuses, and says which one"
do 40 until count("HASP250 OLD",a,b)=2; p~go(1); end; parse value p~marks with a2 b2; p~command(1,"F AOSXCF,GLOBAL",3); call check p~said[1]~has("AOSX021I",a2),"afterwards it may"

say "== 5 the system that has it dies"; parse value p~marks with a b; p~job(1,p~hold("DIE1",1,"PLEX.SHARED","OLD",9000)); do 20 until p~said[1]~has("+DIE1     HAS IT",a); p~go(1); end; p~job(1,p~hold("DIE2",2,"PLEX.SHARED","OLD",300)); do 20 until p~said[2]~has("AOSX020I DIE2",b); p~go(1); end; p~go(2)
p~plex~member(1)~stopped="not loaded"; do 60 until p~said[2]~has("+DIE2     IS DONE",b); p~go(1); end; p~both("AOSX|+DIE|HASP408|HASP373 DIE",a,b); call check p~said[2]~has("+DIE2     IS DONE",b),"the other one goes on"
call show p~command(2,"F AOSXCF,STATUS",3)
say word("PASS FAIL",1+(bad>0)) "locks across two systems"; exit bad>0
check: use arg ok,what; say word("  WRONG   ok",1+ok) what; if \ok then bad=bad+1; return
show: do l over arg(1); if l~pos("AOSX")>0 then say "   " l; end; return
count: procedure expose p; use arg t,a=1,b=1; n=0; f=.array~of(a,b); do i=1 to 2; do l over p~said[i]~lines~section(f[i]); if l~pos(t)>0 then n=n+1; end; end; return n
two: procedure expose p; use arg job,sys,x,y; d=p~hold(job,sys,x,"OLD",100); d~delete(d~items); d~append("//GO.Y DD DSN="y",DISP=OLD"); d~append("//"); return d
overlap: procedure expose p a b bad       /* did two jobs ever have it at once */
  use arg name; s=.array~new; f=.array~of(a,b); do i=1 to 2; do l over p~said[i]~lines~section(f[i]); parse var l time . "+"job what; if job~left(1)==name & (what~strip="HAS IT" | what~strip="IS DONE") then s~append(time word("1 0",1+(what~strip="HAS IT")) job); end; end
  s=s~sort; has=0; wrong=0; do x over s; if x~word(2)=1 then do; has=has+1; if has>1 then wrong=wrong+1; end; else has=has-1; end
  call check s~items=16 & wrong=0,"never two of them at once:" s~items%2 "times had and given back"; return
program: procedure expose p; use arg job,sys,body; n=job~right(1); d=p~card(job,sys); d~append("//S1 EXEC ASMFCLG,PARM.ASM='LOAD,NODECK'"); d~append("//ASM.SYSIN DD *")
  do l over .array~of("PROG     CSECT","         STM   14,12,12(13)","         BALR  12,0","         USING *,12","         ST    13,SAVE+4","         LA    13,SAVE"); d~append(l); end; k=0; lists=.array~new
  do l over body; parse var l op rest; k=k+1
    if op="TELL" then d~append("         WTO  " rest); else if op="CODE" then do; d~append("         BAL   9,CODE"); d~append("         MVC   W"k"+19(1),DIGIT"); d~append("         WTO   MF=(E,W"k")"); lists~append("W"k~left(8) "WTO   'Q"n rest~left(6) "CODE .',MF=L"); end
    else d~append("        " l); end
  do l over .array~of("         L     13,SAVE+4","         LM    14,12,12(13)","         SR    15,15","         BR    14","CODE     MVI   DIGIT,C'0'","         LTR   15,15","         BZR   9","         MVC   DIGIT,3(15)","         OI    DIGIT,C'0'","         BR    9","DIGIT    DS    C","#","Q        DC    CL8'PLEXQ'","R        DC    CL4'RES1'","SAVE     DC    18F'0'","         END","/*","//"); if l=="#" then d~appendAll(lists); else d~append(l); end; return d
::options digits 20
::requires "PlexTest.cls"
