/* The curses against TCP: DBTEST in MVS (Muse) talks to the DB2 gateway (Muse) on this computer, over the 3172, SW1, SW2 and the gateway station.
   rexx cursed_db2.rex CONF VOLUMES STATE JOB SECONDS [CURSE [AFTER]]       AFTER: bring the curse when so many frames have come from MVS, otherwise at once
   CONF has  lan 0600-0601 type=3172 mac=02000611BB01 connect=cisco:MVS gateway=10.43.61.1 serve=37075:127.0.0.1:37075
   Runs by the clock on the wall.   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
parse arg conf volumes state job seconds which after .; if seconds="" then do; say "rexx cursed_db2.rex CONF VOLUMES STATE JOB SECONDS [CURSE [AFTER]]"; exit 2; end; if after="" then after=0
.S370Configuration~scheme("cisco",.CursedConnection); lab=.CursedLab~new; lab~place("PC1","SW3",2); lab~place("MVS","SW1",2); lab~place("GATE","SW2",2); lab~station(.CursedPC~new("PC1","020000000001"x,"10.43.61.50"))
c=.S370Configuration~read(conf)~in(volumes); m=c~offline("tn3270 vnet cards services")~build; .S370State~load(m,state,"changed"); h=.console~new(m); m~connection("0009")~listener=h; station=lab~stations["MVS"]~station; gate=lab~stations["GATE"]~station
x=.array~new; s=.stream~new(job); do l over s~arrayin; x~append(.S370Text~toEbcdic(l)); end; s~close; m~channels~device("000C")~deck(x); lab~pump; lab~clear
curse=.nil; if which\="" then do; k=.Curse~named(which); say "===" k~id "===" k~story; curse=k~new; end; brought=.false; b0=station~state["counts"]["out"]; call time "R"
do until h~ended | time("E")>seconds
  if curse\==.nil then if \brought then if station~state["counts"]["out"]-b0>=after then do; curse~bring(lab); brought=.true; say format(time("E"),5,1) "*** the curse is on, after" station~state["counts"]["out"]-b0 "frames of MVS"; end; if brought then curse~during(lab)
  w=m~run(50000); if w\=="LIMIT" then do; say w m~cpu~reason; leave; end
end
t=time("E"); g=gate~counts; if h~ended then v="job ended"; else v="STILL HANGING after" seconds "seconds, given up"
say; say left(which,16) v "in" t~format(,0) "s;" h~passed "steps passed," h~failed "failed; MVS sent" station~state["counts"]["out"]-b0 "frames; gateway:" g["connections"] "connections," g["again"] "sent again; lost:" lab~reasons; m~close; exit 0
::options digits 20
::class console
::attribute ended
::attribute passed
::attribute failed
::method init; expose m t0; use arg m; t0=time("F"); self~ended=.false; self~passed=0; self~failed=0
::method line; expose m t0; use arg s; s=s~strip("T"); say format((time("F")-t0)/1000000,5,1) s; if s~pos("DBTEST PASS")>0 then self~passed=self~passed+1; if s~pos("DBTEST FAIL")>0 | s~pos("ABEND")>0 then self~failed=self~failed+1; if s~pos("IEF403I")>0 then m~cpu~paced=.true; if s~pos("$HASP395")>0 then self~ended=.true
::requires "S370State.cls"
::requires "Curses.cls"
