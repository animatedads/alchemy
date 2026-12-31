/* AosDesk.cls - the operator's desk of a sysplex: two systems by the clock on the wall, 3270 terminals from outside for each, both consoles in one window,
   and the switch on the wall. Type there:
     R d a,l        a command or an answer for the console of the first system, S for the second (the last letter of the name)
     pull S         the second system loses its power, now
     pull S checkpoint   the worst moment for JES2: while that system has the spool and its lock
     load S         it is switched on again and loaded; its place in the sysplex is as new
     look           their clock, how far each machine is, and who has reserved a common disk
     quiet, loud    only what you asked and what matters, or every line of both consoles
     end            keep both systems as they are and stop
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 December 2026. */
::options digits 20
::class AosDesk public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-29"
::constant SLICE 200000                                    /* 20 ms of their clock, then a look at the terminals and at the clock on the wall */
::attribute log
::attribute reads unguarded
::method init
  expose pair names orders shown work ports loud phase asked taken
  use arg pair,names,work,ports; self~log=.nil; self~reads=.false; orders=.queue~new; shown=.array~of(0,0); loud=.false; phase=.array~of("",""); asked=.array~of(0,0); taken=.array~of(.true,.true)
  do i=1 to 2; shown[i]=pair~said[i]~lines~items; end
::method order unguarded; expose orders; use arg text; orders~queue(text)
::method listen unguarded                                  /* a thread of its own reads the keyboard; the machines go on meanwhile */
  use arg in; signal on notready; signal on syntax; reply; self~reads=.true; do until s~strip~lower=="end"; s=in~linein; self~order(s); end; self~reads=.false; return
notready: syntax: self~reads=.false; return
/* a thread that waits for the keyboard would keep the program alive for ever, and there is no way to call it back */
::method leave; use arg code; do 20 while self~reads; call SysSleep 0.05; end; if self~reads then address system "kill -9" SysQueryProcess("PID"); exit code
::method letter; expose names; use arg w; do i=1 to names~items; if names[i]~right(1)==w~upper | names[i]==w~upper then return i; end; return 0
::method say; use arg text; if self~log==.nil then say text; else self~log~log(.Log~INFO,text)
::method run                                               /* until END, or until the file WORK/desk.stop is there */
  expose pair orders work
  signal on halt; signal on syntax name broken; plex=pair~plex; wall=time("F")-plex~time%10; call SysFileDelete work"/desk.stop"; look=0
  do forever
    if orders~items>0 then if self~obey(orders~pull)="END" then leave
    look=look+1; if look//50=0 then if SysFileExists(work"/desk.stop") then leave
    why=plex~run(self~SLICE); do i=1 to 2; if plex~member(i)~stopped~pos("HALT condition")>0 then signal halt; end; self~watch; now=time("F")-wall; ahead=plex~time%10-now
    if why="IDLE" then do; wall=time("F")-plex~time%10; ahead=100000; end
    if ahead>1000 then self~rest(min(ahead,250000)/1000000)
  end
  call SysFileDelete work"/desk.stop"; pair~save("desk.plex"); self~say("kept in" work"/desk.plex; the next desk goes on from there. Delete it to begin with aos.plex")
  return 0
broken: if condition("o")~code~left(2)\=="4." then raise propagate      /* in a deeper method Ctrl-C arrives as error 4 */
/* Ctrl-C comes in the middle of an instruction: this state is good for nothing */
halt: self~say("interrupted: nothing is kept, the state of before is as it was. END keeps the systems"); return 1
::method rest private                                      /* until then, or until a terminal sends something */
  expose pair
  use arg seconds
  s=.array~new; do i=1 to 2; if pair~plex~member(i)~stopped=="" then do c over pair~machines[i]~connections; do x over c~sockets; s~append(x); end; end; end
  if s~items=0 then call SysSleep seconds; else s[1]~select(s,.array~new,.array~new,seconds)
::method obey private
  expose pair names loud
  use arg text; parse var text word rest; rest=rest~strip; w=word~lower; if w=="" then return ""
  if w=="end" then return "END"
  if w=="look" then do; self~look; return ""; end
  if w=="quiet" | w=="loud" then do; loud=(w=="loud"); return ""; end
  if w=="pull" | w=="load" then do; i=self~letter(rest~word(1)); if i=0 then self~say("which one?" names[1] "or" names[2]); else if w=="pull" then do; if rest~word(2)~lower=="checkpoint" then self~wait4lock(i); self~pull(i); end; else self~load(i); return ""; end
  i=self~letter(word); if i=0 | rest=="" then do; self~say("not understood:" text". R or S and a command, pull, load, quiet, loud, end"); return ""; end
  if pair~plex~member(i)~stopped\=="" then do; self~say(names[i] "has no power"); return ""; end
  self~ask(i,rest); return ""
::method look
  expose pair names
  do i=1 to 2; m=pair~plex~member(i); c=pair~machines[i]~cpu; self~say(names[i] "at" format(c~now/10000000,,3) "after" c~ic "instructions, PSW" c~pswString~c2x m~stopped word("in out",1+m~fenced)); end
  do u over pair~SHARED~makearray(" "); do i=1 to 2; d=pair~machines[i]~channels~device(u); if d~volume~holder==d then self~say("    " names[i] "has reserved" u", in vain came" d~volume~waiting~items); end; end
  do p over .array~of(8080,2121); n=.S370Door~at(p)~counts; if n~items>0 then self~say("     the door" p": connections given to each system" n~makestring("L"," ")); end
::method ask private; expose pair asked names; use arg i,text; asked[i]=pair~clock+5; pair~machines[i]~connection("0009")~say(text)
::method wait4lock private
  expose pair
  use arg i
  d=pair~machines[i]~channels~device("0249"); plex=pair~plex
  do 100000; do 100000 until d~volume~holder==d; plex~run(10000); end; plex~run(300000); if d~volume~holder==d then return; end
::method pull                                              /* the processor stops where it is; whoever sits at its terminals is cut off */
  expose pair names phase taken
  use arg i
  m=pair~plex~member(i); if m~stopped\=="" then do; self~say(names[i] "has no power already"); return; end
  m~stopped="not loaded"; phase[i]="off"; taken[i]=.false; self~say("****" names[i] "HAS LOST ITS POWER ****")
  do c over pair~machines[i]~connections; c~hangUp; end
::method load                                              /* not before the other one has taken over: until then it breaks the locks of the dead one, and must not meet those of a living one */
  expose pair names phase taken
  use arg i
  m=pair~plex~member(i); if m~stopped=="" then do; self~say(names[i] "is running. Say pull first"); return; end
  o=3-i; if pair~plex~member(o)~stopped=="" & \taken[i] then do; self~say(names[i] "cannot come back yet. Wait until" names[o] "says that it TAKES OVER its work"); return; end
  self~say(names[i] "is switched on and loaded, a minute or two"); pair~again(i); phase[i]="loading"
::method watch private                                     /* the consoles, and what a system that comes back is asked */
  expose pair names shown loud phase asked taken
  do i=1 to 2; said=pair~said[i]~lines; do while shown[i]<said~items; shown[i]=shown[i]+1; l=said[shown[i]]
      if l~pos("AOSX011I")>0 & l~pos("OF" names[3-i])>0 then taken[3-i]=.true
      if loud | asked[i]>pair~clock | self~matters(l) then self~say(names[i] l)
      if phase[i]=="loading" then do; if l~pos("IEA120A")>0 then self~ask(i,"R 0,CONT"); if l~pos("$HASP436")>0 then self~ask(i,"R 0,Y")
        if l~pos("system initialization complete")>0 then do; phase[i]=""; self~ask(i,"S AOSXCF,LOCKS=GLOBAL"); end; end
    end
    m=pair~plex~member(i); if m~stopped\=="" & m~stopped\=="not loaded" & phase[i]\=="stopped" then do; phase[i]="stopped"; self~say("****" names[i] "has stopped:" m~stopped); end
  end
::method matters private; use arg l; if l~pos("*")>0 & l~substr(l~pos("*")+1,3)~strip~datatype("W") then return .true          /* a question that waits for an answer */
  do t over .array~of("AOSX0","LOGON","SESS","ABEND","*IE","$HASP493","system initialization"); if l~pos(t)>0 then return .true; end; return .false
::requires "AosPlex.cls"
::requires "socket.cls"
::requires "S370Offload.cls"
