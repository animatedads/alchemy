numeric digits 20
parse arg dir shift .; if shift="" then shift=0
do n over .array~of("TK5R","TK5S"); call SysFileDelete dir"/"n"/prt00e.txt"; end
p=.MvsPlex~new("/home/claude/plex/"dir,"/tmp/guide.kvC9/work/volumes","/home/claude/s370/new/ibm_4361_oorexx_v0.4-dev1",.array~of("TK5R","TK5S"))
p~restore("two"); t=time("E"); user=.stream~new("/tmp/guide.kvC9/work/jobcard.txt")~arrayin[2]
do i=1 to 2; d=.array~new
  do k=(i-1)*60+1 to i*60
    j="PLEX"right(k,3,0); d~append("//"j "JOB (1),'PLEX',CLASS=A,MSGCLASS=A,MSGLEVEL=(1,1),"); d~append(user)
    d~append("//S1 EXEC PGM=IEBGENER"); d~append("//SYSPRINT DD DUMMY"); d~append("//SYSIN DD DUMMY"); d~append("//SYSUT2 DD SYSOUT=*"); d~append("//SYSUT1 DD *"); do q=1 to 20; d~append("JOB" j "LINE" right(q,2,0) copies(d2c(65+k//9),40)); end; d~append("/*"); d~append("//")
  end
  p~job(i,d); if i=1 & shift>0 then p~go(shift/100)
end
last=-1; same=0
do 200; p~go(1); n=0; do s over p~said; do l over s~lines; if l~pos("$HASP250 PLEX")>0 then n=n+1; end; end; if n>=120 then leave; if n=last then same=same+1; else same=0; last=n; if same=40 then leave; end; p~go(3)
p~note(n "purged, seconds" time("E")); do i=1 to 2; p~machines[i]~connection("000E")~page; say "reserved: told busy" p~machines[i]~channels~counts["SIO 1 reserved"]; end
::requires "MvsPlex.cls"
