numeric digits 20
do n over .array~of("TK5R","TK5S"); call SysFileDelete "run/"n"/prt00e.txt"; end
p=.MvsPlex~new("/home/claude/plex/run","/tmp/guide.kvC9/work/volumes","/home/claude/s370/new/ibm_4361_oorexx_v0.4-dev1",.array~of("TK5R","TK5S"))
p~restore("two"); t=time("E")
do i=1 to 2; do c over .array~of("$DA","$DQ","$DU,PRTS","$DI"); say "--" c; call show p~command(i,c,2); end; end
card=.stream~new("/tmp/guide.kvC9/work/jobcard.txt")~arrayin; user=card[2]
d=.array~new
do k=1 to 40
  j="PLEX"right(k,3,0); d~append("//"j "JOB (1),'PLEX',CLASS=A,MSGCLASS=A,MSGLEVEL=(1,1),"); d~append(user)
  if k>30 then d~append("/*JOBPARM SYSAFF="word("TK5R TK5S",1+k//2))
  d~append("//S1 EXEC PGM=IEBGENER"); d~append("//SYSPRINT DD DUMMY"); d~append("//SYSIN DD DUMMY"); d~append("//SYSUT2 DD SYSOUT=*"); d~append("//SYSUT1 DD *"); do q=1 to 60; d~append("JOB" j "LINE" right(q,2,0) copies(d2c(65+k//9),40)); end; d~append("/*"); d~append("//")
end
do l over d; if l~length>80 then say "LONG" l; end
do i=1 to d~items; d[i]=d[i]; end
p~job(1,d); do 60; p~go(2); n=0; do s over p~said; do l over s~lines; if l~pos("$HASP250 PLEX")>0 then n=n+1; end; end; if n>=40 then leave; end; p~go(3); p~note(n "purged, seconds" time("E"))
p~machines[1]~connection("000E")~page; p~machines[2]~connection("000E")~page; p~save("three")
exit
show: do l over arg(1); say "   " l; end; return
::requires "MvsPlex.cls"
