/* AlchemyOS3xx from the official TK5.    rexx aos.rex COMMAND VOLUMES WORK [OVERLAY ...]          (aos.sh sets the paths)
     check  VOLUMES WORK              are these the volumes of TK5 Update 6 as published?
     list   VOLUMES WORK              the overlays, and which are applied
     build  VOLUMES WORK [OVERLAY..]  load MVS and apply the overlays that are missing, or those named; needs WORK/jobcard.txt
     start  VOLUMES WORK              load from the start with the layers, check every overlay, keep WORK/aos.state
     verify VOLUMES WORK [OVERLAY..]  the same checks again, from WORK/aos.state
     serve  VOLUMES WORK              terminals at 127.0.0.1:3270, by the clock on the wall
     plex   VOLUMES WORK              two systems as a sysplex, with every overlay that is applied; needs 10-logon and 50-sysplex
     desk   VOLUMES WORK              after plex: both systems by the clock on the wall, terminals at 127.0.0.1:3270 and :3271, consoles in this window, pull and load
     zos    VOLUMES WORK [AREA..]     how near to z/OS at a 3270: zos/probe.txt is typed, the answers go to WORK/zos.report.txt
     hercules VOLUMES WORK OUT        the built system as volumes and a configuration for Hercules, in OUT
     witness  VOLUMES WORK OUT [AREA..] zos, typed at that Hercules: the report is OUT/zos.report.txt
     run    VOLUMES WORK OUT DECK..   card decks, any JCL: the printout and the codes of each job come into OUT
     pl1    VOLUMES WORK OUT FILE..   each PL/I source through the PL/I (F) compiler of MVS: OUT/name.out, .msg and .prt
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 December 2026. */
numeric digits 20
parse arg command volumes work names; if work="" then do; do i=1 to 16; say sourceline(i); end; exit 2; end
root=.context~package~name; root=root~left(root~lastPos("/")-1); emulator=value("AOS_EMULATOR",,"ENVIRONMENT"); build=.AosBuild~new(root,absolute(volumes),absolute(work),emulator); p=.ToolProgress~new("aos",build,"RUN"); build~log=p~logger; signal on syntax
select case command~lower
  when "check" then exit build~checkVolumes>0
  when "list" then do; done=build~applied; do o over build~overlays; say word("- applied",1+done~hasItem(o~id))~left(8) o~id~left(14) o~title; end; end
  when "build" then do
    build~useCard(build~path("jobcard.txt")); if build~checkVolumes>0 then build~log~log(.Log~WARN,"going on with volumes that are not as published"); build~unpack; todo=.array~new
    if names="" then do; do o over build~overlays; if \build~applied~hasItem(o~id) then todo~append(o); end; end; else do n over names~makearray(" "); todo~append(build~overlay(n)); end
    if todo~items=0 then do; say "nothing to do"; exit 0; end; start="0390"; if .stream~new(build~path("build.state"))~query("exists")\=="" then start=build~path("build.state"); build~load(start); if start="0390" then build~save("build.state"); do o over todo; build~apply(o); end; build~machine~close
  end
  when "start","verify" then do
    build~useCard(build~path("jobcard.txt")); build~unpack; if command~lower="start" then do; build~load("0390"); build~save("aos.state"); end; else build~load(build~path("aos.state")); bad=0; do o over build~overlays; if \build~applied~hasItem(o~id) then iterate; if names\="" then if wordpos(o~id,names)=0 then iterate; if o~check then build~log~log(.Log~INFO,o~id "works"); else do; bad=bad+1; build~log~log(.Log~ERROR,o~id "DOES NOT WORK"); end; end; build~machine~close
say "for terminals at 127.0.0.1:3270:  sh aos.sh serve" volumes work; exit bad>0
  end
  when "serve" then do; x=build~configure("tn3270:3270"); s=build~path("aos.state"); if .stream~new(s)~query("exists")=="" then build~wrong("no aos.state, say start first");
    say "terminals at 127.0.0.1:3270, press CLEAR first; create" s".stop to end"; q="27"~x2c; address system "rexx" q||emulator"/tools/live.rex"q q||x||q q||build~path("volumes")q q||s||q q||s||q; end
  when "plex" then do; do n over .array~of("10-logon","50-sysplex"); if \build~applied~hasItem(n) then build~wrong("a sysplex needs the overlay" n": sh aos.sh build VOLUMES WORK" n); end
    build~unpack; names=.array~of("TK5R","TK5S"); x=.AosPlex~new(build~path("plex"),build~path("volumes"),emulator,names,build~path("layers"),,build~applied~hasItem("20-services")); x~log=build~log; x~start; bad=0
    do i=1 to 2; x~command(i,"S AOSXCF,LOCKS=GLOBAL",8); end; do i=1 to 2; ok=x~said[i]~has("AOSX021I"); d=x~screen(i); ok=ok & d~has("P L E X I S H") & d~has("this is" names[i]); say word("FAILED works",1+ok)~left(8) names[i]": in the sysplex, locks for all systems, PLEXISH on its logon screen"; if \ok then bad=bad+1; end
    x~save("aos.plex"); say "kept in" build~path("plex")"/aos.plex"; exit bad>0
  end
  when "desk" then do; w=build~path("plex"); from="desk.plex"; if .stream~new(w"/"from)~query("exists")=="" then from="aos.plex"; if .stream~new(w"/"from)~query("exists")=="" then build~wrong("no two systems yet, say plex first")
    names=.array~of("TK5R","TK5S"); ports=.array~of(3270,3271); x=.AosPlex~new(w,build~path("volumes"),emulator,names,build~path("layers"),ports,build~applied~hasItem("20-services")); x~log=build~log; x~restore(from)
    d=.AosDesk~new(x,names,w,ports); d~log=build~log; do i=1 to 2; say names[i]": terminals at 127.0.0.1:"ports[i]", press CLEAR first"; end; say "here: R or S and a command for the console, pull S, load S, quiet, loud, end"; d~listen(.stdin); d~leave(d~run)
  end
  when "zos" then do; s=build~path("aos.state"); if .stream~new(s)~query("exists")=="" then build~wrong("no aos.state, say start first"); build~useCard(build~path("jobcard.txt")); build~unpack; build~port=3279; build~load(s)
    table=build~root"/zos/probe.txt"; if names~word(1)~left(1)=="@" then do; table=here(names~word(1)~substr(2)); names=names~subword(2); end      /* zos @table: another table, zos/tasks.txt for one */
    n=.AosZos~new(build)~run(table,names); build~machine~close; exit n>0
  end
  when "fingerprint" then do                                 /* for a patch (AosPatch.cls): fingerprint VOL WORK library member label */
    parse var names library member label .; if label="" then build~wrong("say the library, the member and the label"); s=build~path("aos.state"); if .stream~new(s)~query("exists")=="" then build~wrong("no aos.state, say start first")
    build~useCard(build~path("jobcard.txt")); build~unpack; build~load(s); exit .AosPatch~show(build,library~upper,member~upper,label)=0
  end
  when "try" then do                                         /* a deck, then commands at the console: try VOL WORK OUT deck.jcl "cmd;cmd" . What the console said then is OUT/try.console.txt. Nothing is kept on disk */
    parse var names out deck typed; if deck="" then build~wrong("say where to, which deck, and the commands"); s=build~path("aos.state"); if .stream~new(s)~query("exists")=="" then build~wrong("no aos.state, say start first")
    build~useCard(build~path("jobcard.txt")); build~unpack; build~load(s); rc=.AosDeck~new(build)~run(here(out),.array~of(deck)); before=build~heard~items
    got=.array~new; do c over typed~makearray(";"); c=c~strip; if c=="" then iterate; if c~left(1)=="@" then do; do i=before+1 to build~heard~items; got~append(build~heard[i]); end; rc=.AosDeck~new(build)~run(here(out),.array~of(c~substr(2))); before=0; iterate; end; build~note("console:" c); build~say(c); build~go(60); end   /* @deck.jcl: one more deck at this place */
    do i=before+1 to build~heard~items; got~append(build~heard[i]); end; do l over got; say l; end; f=.stream~new(here(out)"/try.console.txt"); f~open("write replace"); f~arrayout(got); f~close; exit rc
  end
  when "pl1","run" then do; parse var names out files; if files="" then build~wrong("say where to, and which files"); s=build~path("aos.state"); if .stream~new(s)~query("exists")=="" then build~wrong("no aos.state, say start first")
    build~useCard(build~path("jobcard.txt")); build~unpack; build~load(s); if command~lower=="run" then exit .AosDeck~new(build)~run(here(out),files~makearray(" ")); exit .AosPl1~new(build)~run(here(out),files~makearray(" "))
  end
  when "hercules","witness" then do                         /* hercules VOL WORK OUT: the built system as volumes and a configuration for Hercules.   witness VOL WORK OUT [@table] [AREA..]: zos on that Hercules */
    parse var names out names; if out="" then build~wrong("say where to"); build~unpack; x=.AosHercules~new(root,absolute(volumes),absolute(work),emulator); x~log=build~log; x~place(here(out)); call SysMkDir here(out); x~export(absolute(volumes))
    if command~lower=="hercules" then do; say "in" here(out)":   hercules -f alchemyos3xx.cnf      then:   ipl 390      terminals at 127.0.0.1:" || x~port; exit 0; end
    x~useCard(build~path("jobcard.txt")); hercules=x; x~load; table=build~root"/zos/probe.txt"; if names~word(1)~left(1)=="@" then do; table=here(names~word(1)~substr(2)); names=names~subword(2); end
    n=.AosZos~new(x)~run(table,names); x~close; exit n>0
  end
  otherwise say "no such command:" command; exit 2
end
exit 0
syntax: c=condition("o"); if symbol("HERCULES")=="VAR" then hercules~close
say "STOPPED:" c~message; if c~code\=40.900 then do l over c~traceback; say l; end; exit 1
absolute: return qualify(arg(1))
here: h=value("AOS_HERE",,"ENVIRONMENT"); if arg(1)~left(1)=="/" | h=="" then return arg(1); return h"/"arg(1)
::options digits 20
::requires "AosBuild.cls"
::requires "AosPatch.cls"
::requires "AosPl1.cls"
::requires "AosDeck.cls"
::requires "AosZos.cls"
::requires "AosHercules.cls"
::requires "AosPlex.cls"
::requires "AosDesk.cls"
::requires "LogStreamTarget.cls"
