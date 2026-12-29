numeric digits 20
p=.MvsPlex~new("/home/claude/plex/run","/tmp/guide.kvC9/work/volumes","/home/claude/s370/new/ibm_4361_oorexx_v0.4-dev1",.array~of("TK5R","TK5S"))
t=time("E"); p~load(1); if p~await(1,"$HASP436",60) then p~command(1,"R 0,Y"); ok=p~await(1,"system initialization complete",200); p~note("TK5R complete" ok time("E")); p~go(20); p~save("one")
p~load(2); do 300 until ok; ok=p~await(2,"system initialization complete",2); if p~said[2]~lines~items>0 then do; l=p~said[2]~lines~lastItem; if l~pos("IEA120A")>0 then p~command(2,"R 0,CONT",1); if l~pos("$HASP436")>0 then p~command(2,"R 0,Y",1); end; end
p~note("TK5S complete" ok time("E")); p~go(20); p~save("two")
::requires "MvsPlex.cls"
