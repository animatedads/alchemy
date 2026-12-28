/* The curses against MVS itself: PC1 pings the program LANPING in MVS, over the 3172 and three switches.
   rexx cursed_mvs.rex CONF VOLUMES STATE JOB [CURSE ...]
   CONF has  lan 0600-0601 type=3172 mac=02000611BB01 connect=cisco:MVS; JOB is a deck that starts LANPING with PARM='10.43.61.2'.
   Time is that of the machine, so a run gives the same answers every time.   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
parse arg conf volumes state job which; if job="" then do; say "rexx cursed_mvs.rex CONF VOLUMES STATE JOB [CURSE ...]"; exit 2; end
.S370Configuration~scheme("cisco",.CursedConnection); call new
c=.S370Configuration~read(conf)~in(volumes); m=c~offline("tn3270 vnet cards services")~build; .S370State~load(m,state,"changed"); h=.console~new; m~connection("0009")~listener=h; line=lab~stations["MVS"]; station=line~station
x=.array~new; s=.stream~new(job); do l over s~arrayin; x~append(.S370Text~toEbcdic(l)); end; s~close; m~channels~device("000C")~deck(x)
do until h~seen; w=m~run(100000); if m~cpu~ic>h~limit(m) then do; say "LANPING did not come up"; exit 1; end; end
all=.Curse~all; if which\="" then do; all=.array~new; do n over which~makearray(" "); all~append(.Curse~named(n)); end; end
out=.array~new
do k over all
  call new; lab~line("MVS",station); r=.CursedTrial~new(lab,.host~new(m))~run(k,h); o=left(k~id,18); do p over r; o=o left(.CursedTrial~verdict(p),7); end; out~append(o); end
say; say left("",18) left("before",7) left("cursed",7) left("undone",7) "repaired"; do o over out; say o; end; say; say m~cpu~ic "instructions; 3172:" station~state["counts"]["in"] "frames in," station~state["counts"]["out"] "out"; m~close; exit 0
new: lab=.CursedLab~new; lab~place("PC1","SW3",2); lab~place("MVS","SW1",2); lab~station(.CursedPC~new("PC1","020000000001"x,"10.43.61.50")); return
::options digits 20
::class host                                               /* the machine works on until the answer is there, or three of its seconds are over */
::method init; expose m; use arg m
::method wait; expose m; use arg until; end=m~cpu~now+30000000; do while m~cpu~now<end; w=m~run(20000,.found~new(until)); if until~arrived then return; if w\=="LIMIT" & w\=="DONE" & w\=="WAIT" & w\=="IDLE" then do; say w m~cpu~reason; return; end; end
::class found
::method init; expose u; use arg u
::method done; expose u; return u~arrived
::class console
::attribute seen
::method init; expose first t0; t0=time("F"); self~seen=0; first=0
::method limit; expose first; use arg m; if first=0 then first=m~cpu~ic; return first+30000000
::method line; expose t0; use arg s; s=s~strip("T"); say format((time("F")-t0)/1000000,5,1) s; if s~pos("LANPING  IS")>0 then self~seen=1
::requires "S370State.cls"
::requires "CursedTrial.cls"
