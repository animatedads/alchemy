numeric digits 20
parse arg dir case
do n over .array~of("TK5R","TK5S"); call SysFileDelete dir"/"n"/prt00e.txt"; end
p=.MvsPlex~new("/home/claude/plex/"dir,"/tmp/guide.kvC9/work/volumes","/home/claude/s370/new/ibm_4361_oorexx_v0.4-dev1",.array~of("TK5R","TK5S"))
p~restore("xcf"); user=.stream~new("/tmp/guide.kvC9/work/jobcard.txt")~arrayin[2]
d=.array~of("//LONGONE  JOB (1),'PLEX',CLASS=A,MSGCLASS=A,MSGLEVEL=(1,1),",user,"/*JOBPARM RESTART=Y","//S1 EXEC ASMFCLG,PARM.ASM='LOAD,NODECK'","//ASM.SYSIN DD *","LONG     CSECT","         STM   14,12,12(13)","         BALR  12,0","         USING *,12","         ST    13,SAVE+4","         LA    13,SAVE", -
  "         WTO   'LONGONE BEGINS'","         STIMER WAIT,BINTVL==F'4000'","         WTO   'LONGONE HAS FINISHED'","         L     13,SAVE+4","         LM    14,12,12(13)","         SR    15,15","         BR    14","SAVE     DC    18F'0'","         END","/*","//")
p~job(1,d); do 60; p~go(1); if p~said[1]~has("+LONGONE BEGINS") then w=1; else if p~said[2]~has("+LONGONE BEGINS") then w=2; else iterate; leave; end
if \var("w") then do; say "it did not begin"; call show p~said[1]~lines~section(p~said[1]~lines~items-15); call show p~said[2]~lines; exit 1; end
o=3-w; names=.array~of("TK5R","TK5S"); p~go(5); at1=p~said[1]~lines~items+1; at2=p~said[2]~lines~items+1; v=p~machines[w]~channels
p~note("LONGONE runs on" names[w])
select case case
  when "power" then do; say "****" names[w] "loses its power"; p~plex~member(w)~stopped="not loaded"; end
  when "stuck" then do; say "****" names[w] "stands still for 40 seconds"; p~plex~member(w)~stopped="not loaded"; p~go(40); say format(p~clock,6,1) "****" names[w] "wakes up, as if nothing had happened"; p~plex~member(w)~stopped=""
    sio=v~counts["SIO 0"]; do 100 until p~plex~member(w)~stopped\==""; p~plex~run(1000000); end; p~note(names[w]":" p~plex~member(w)~stopped p~machines[w]~cpu~pswString~c2x "started" v~counts["SIO 0"]-sio "channel programs since, refused" v~counts["SIO 3"]); p~plex~member(w)~stopped="not loaded"; end
  when "goodbye" then p~command(w,"P AOSXCF",12)
end
do 100; p~go(1); if p~said[o]~has("$HASP250 LONGONE") | p~said[w]~has("$HASP250 LONGONE") then leave; end; p~go(5)
at=.array~of(at1,at2); do i=1 to 2; say "----" names[i]; do l over p~said[i]~lines~section(at[i]); if l~pos("INIT")>0 & l~pos("LONGONE")=0 | l~pos("PRINTER1 IN")>0 then iterate; say "   " l; end; end
p~machines[o]~connection("000E")~page
exit
show: do l over arg(1); say "   " l; end; return
::requires "MvsPlex.cls"
