numeric digits 20
p=.PlexTest~new("/home/claude/plex/aos","","/tmp/plexaos/layers")
p~load(1); if p~await(1,"$HASP436",60) then p~command(1,"R 0,Y"); say p~await(1,"system initialization complete",300)
p~load(2); do 300 until ok; ok=p~await(2,"system initialization complete",2); if p~said[2]~lines~items>0 then do; l=p~said[2]~lines~lastItem; if l~pos("IEA120A")>0 then p~command(2,"R 0,CONT",1); if l~pos("$HASP436")>0 then p~command(2,"R 0,Y",1); end; end
p~go(20); p~save("plain"); call show "no AOSXCF"
do i=1 to 2; p~command(i,"S AOSXCF",5); end; call show "in the sysplex, locks local"
do i=1 to 2; p~command(i,"F AOSXCF,GLOBAL",5); end; p~both("AOSX0"); call show "GLOBAL",1; p~save("plexish")
p~command(1,"F AOSXCF,LOCAL,FORCE",3); call show "LOCAL again"
exit
show: use arg t,keep=0; do i=1 to 2; d=p~screen(i); a=d~rows; say "=====" t "| system" i; do n=11 to 15; say "|"a[n]; end
 if keep then do; f=.stream~new("/home/claude/plex/screen"i".txt"); f~open("write replace"); f~arrayout(a); f~close; end; end; return
::requires "PlexTest.cls"
