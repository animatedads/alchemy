numeric digits 20
p=.PlexTest~new("/home/claude/plex/l3","grs"); say "== the doors of ENQ and DEQ in the SVC table"
before=doors(); p~command(1,"F AOSXCF,GLOBAL",3); on=doors(); p~command(1,"F AOSXCF,LOCAL,FORCE",3); off=doors(); say "   before" before; say "   global" on; say "   local " off; say "  " word("WRONG ok",1+(before==off & before\==on)) "off is as it was"
p~command(1,"P AOSXCF",5); call show 1; .S370State~save(p~machines[1],"/home/claude/plex/l3/alone")
say "== the same MVS on a machine without a sysplex"
m=.S370Configuration~read("/home/claude/plex/l3/TK5R/machine.conf")~build; .S370State~load(m,"/home/claude/plex/l3/alone","changed"); say "   coupling:" m~cpu~coupling; s=.seen~new; m~connection("0009")~listener=s
m~connection("0009")~say("S AOSXCF,LOCKS=GLOBAL"); do 60; w=m~run(1000000); if s~done then leave; end; call lines
s~all~empty; d=p~hold("ALONE",1,"","OLD",300); c=.array~new; do l over d; c~append(.S370Text~toEbcdic(l~left(80))); end; m~channels~device("000C")~deck(c); do 200; w=m~run(1000000); if s~has("HASP250 ALONE") then leave; end; call lines; say "   machine" w "PSW" m~cpu~pswString~c2x
exit
doors: c=p~machines[1]~cpu; return c~f(x2d("1A710")+56*8,8)~c2x c~f(x2d("1A710")+48*8,8)~c2x
show: use arg i; do l over p~said[i]~lines~section(p~said[i]~lines~items-9); if l~pos("AOSX0")>0 then say "   " l; end; return
lines: do l over s~all; if l~pos("AOSX0")>0 | l~pos("ALONE")>0 | l~pos("ABEND")>0 then say "   " l; end; return
::options digits 20
::class seen
::attribute all get
::method init; expose all; all=.array~new
::method line; expose all; use arg t; all~append(t~strip("T"))
::method has; expose all; use arg t; do l over all; if l~pos(t)>0 then return .true; end; return .false
::method done; return self~has("HASP395 AOSXCF")
::requires "PlexTest.cls"
