numeric digits 20
do n over .array~of("TK5R","TK5S"); call SysFileDelete "plug/"n"/prt00e.txt"; end
p=.MvsPlex~new("/home/claude/plex/plug","/tmp/guide.kvC9/work/volumes","/home/claude/s370/new/ibm_4361_oorexx_v0.4-dev1",.array~of("TK5R","TK5S"))
p~restore("two"); user=.stream~new("/tmp/guide.kvC9/work/jobcard.txt")~arrayin[2]
d=.array~of("//LONGONE  JOB (1),'PLEX',CLASS=A,MSGCLASS=A,MSGLEVEL=(1,1),",user,"/*JOBPARM RESTART=Y","//S1 EXEC ASMFCLG,PARM.ASM='LOAD,NODECK'","//ASM.SYSIN DD *","LONG     CSECT","         STM   14,12,12(13)","         BALR  12,0","         USING *,12","         ST    13,SAVE+4","         LA    13,SAVE", -
  "         WTO   'LONGONE BEGINS'","         STIMER WAIT,BINTVL==F'4000'","         WTO   'LONGONE HAS FINISHED'","         L     13,SAVE+4","         LM    14,12,12(13)","         SR    15,15","         BR    14","SAVE     DC    18F'0'","         END","/*","//")
p~job(1,d); do 60; p~go(1); if p~said[1]~has("+LONGONE BEGINS") then w=1; else if p~said[2]~has("+LONGONE BEGINS") then w=2; else iterate; leave; end
if \var("w") then do; say "it did not begin"; call show p~said[1]~lines~section(p~said[1]~lines~items-15); call show p~said[2]~lines; exit 1; end
o=3-w; names=.array~of("TK5R","TK5S"); p~go(5); p~note("LONGONE runs on" names[w]); call show p~command(o,"$DA"); call show p~command(o,"$DN,XEQ")
say "**** the plug of" names[w] "is pulled"; p~plex~fence(w); p~plex~member(w)~stopped="not loaded"; p~go(10); call show p~command(o,"$DQ",3)
at=p~said[o]~lines~items; since=p~clock; do 20; from=p~said[o]~lines~items+1; p~command(o,"$E SYS,"names[w],5); if \p~said[o]~has("CANNOT BE RE-STARTED",from) then leave; p~go(15); end; p~note("accepted" p~clock-since "seconds after the first try")
do 90; p~go(1); if p~said[o]~has("$HASP250 LONGONE") then leave; end; say "---- all of" names[o] "since"; call show p~said[o]~lines~section(at)
p~machines[o]~connection("000E")~page; p~save("after")
exit
show: do l over arg(1); say "   " l; end; return
::requires "MvsPlex.cls"
