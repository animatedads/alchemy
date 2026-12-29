/* AlchemyOS3xx from the official TK5.    rexx aos.rex COMMAND VOLUMES WORK [OVERLAY ...]          (aos.sh sets the paths)
     check  VOLUMES WORK              are these the volumes of TK5 Update 6 as published?
     list   VOLUMES WORK              the overlays, and which are applied
     build  VOLUMES WORK [OVERLAY..]  load MVS and apply the overlays that are missing, or those named; needs WORK/jobcard.txt
     start  VOLUMES WORK              load from the start with the layers, check every overlay, keep WORK/aos.state
     verify VOLUMES WORK [OVERLAY..]  the same checks again, from WORK/aos.state
     serve  VOLUMES WORK              terminals at 127.0.0.1:3270, by the clock on the wall
     pl1    VOLUMES WORK OUT FILE..   each PL/I source through the PL/I (F) compiler of MVS: OUT/name.out, .msg and .prt
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 December 2026. */
numeric digits 20
parse arg command volumes work names; if work="" then do; do i=1 to 10; say sourceline(i); end; exit 2; end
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
  when "pl1" then do; parse var names out files; if files="" then build~wrong("say where to, and which sources"); s=build~path("aos.state"); if .stream~new(s)~query("exists")=="" then build~wrong("no aos.state, say start first")
    build~useCard(build~path("jobcard.txt")); build~unpack; build~load(s); exit .AosPl1~new(build)~run(here(out),files~makearray(" "))
  end
  otherwise say "no such command:" command; exit 2
end
exit 0
syntax: c=condition("o"); say "STOPPED:" c~message; if c~code\=40.900 then do l over c~traceback; say l; end; exit 1
absolute: return qualify(arg(1))
here: h=value("AOS_HERE",,"ENVIRONMENT"); if arg(1)~left(1)=="/" | h=="" then return arg(1); return h"/"arg(1)
::options digits 20
::requires "AosBuild.cls"
::requires "AosPl1.cls"
::requires "LogStreamTarget.cls"
