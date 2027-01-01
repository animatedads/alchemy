/* AosPlex.cls - a sysplex of two AlchemyOS3xx systems: one JES2 spool, TSO001 to TSO003 as common disks, one clock, a coupling facility. The hardware is S370Sysplex.cls
   of the emulator. TK5 stays as it is: every system has its own copy of the volumes in the machine, and a few cards are exchanged there.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 December 2026. */
::options digits 20
::class AosPlex public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-29"
::attribute log
::attribute plex get
::attribute machines get
::attribute said get
::constant SHARED "0249 0190 0191 0192"                    /* the spool, and TSO001 to TSO003: SYS1.UCAT.TSO is on the first and owns all three. A catalog and its volumes are shared together or not at all */
::method init
  expose plex machines names said work volumes emulator layers ports services
  self~log=.nil; use arg work,volumes,emulator,names,layers="",ports=.nil,services=.false        /* PORTS: one for the 3270 terminals of each system; SERVICES: HTTPD and FTPD */            /* NAMES: the SMF identifications, four characters each; LAYERS: a folder of AlchemyOS3xx, laid over the volumes of every system */
  plex=.S370Sysplex~new; plex~quantum=10000; machines=.array~new; said=.array~new; call SysMkDir work
  do i=1 to names~items; self~define(i); end
/* both systems from the start: the first one makes the common spool new, the second joins it. Answers the questions that MVS and JES2 ask */
::method start
  expose machines names said
  do i=1 to machines~items; self~load(i); up=.false
    do 400 until up; up=self~await(i,"system initialization complete",2); if said[i]~lines~items=0 then iterate; l=said[i]~lines~lastItem
      if l~pos("IEA120A")>0 then self~command(i,"R 0,CONT",1); if l~pos("$HASP436")>0 then self~command(i,"R 0,Y",1); end
    if \up then raise syntax 40.900 array(names[i] "does not come up, see said.log"); self~go(20); self~note(names[i] "is complete"); end
::method define private
  expose plex machines names said work volumes emulator layers ports services
  use arg i
  w=work"/"names[i]; call SysMkDir w; o=.array~new
  do l over .stream~new(emulator"/tools/tk5.conf")~arrayin
    k=l~word(1); if k="folder" then l="folder dasd="volumes "operator="w "spool="w "cards="w"/cards tapes="w"/tapes"; if k="reader" then l="reader" l~word(2)
    if k="console" then l="console 0009 connect=operator:console.log replies="w"/replies.txt"; if k="processor" then l=l~changestr("000611","00061"i); if k="display" then if ports==.nil then l=l~changestr("tn3270:3270","panel:"); else l=l~changestr("tn3270:3270","tn3270:"ports[i]); if k="lan" then iterate
    if k="disk" & layers\=="" then if .stream~new(layers"/"l~word(2))~query("exists")\=="" then l=l "changes="layers"/"l~word(2)
    o~append(l)
  end
  /* TCP: one door for both, 8080 and 2121, and ports of its own for each: 8081 and 2122 lead to the first system, 8082 and 2123 to the second. The ports for
     the data of FTP are the same numbers in both; whoever has one keeps the other from it */
  a=.stream~new(emulator"/tools/tk5.conf.replies")~arrayin; if services then do; o~append("offload 07C0 type=3172-3 connect=services: share=8080,2121 serve=8080:"8080+i",2121:"2121+i",22000-22200"); a=.array~of("IEA101A R 00,CMD=(00,75)"); end
  if layers\==.nil then do; g=.stream~new(layers"/applied.txt"); if g~query("exists")\=="" then do; do x over g~arrayin; if x~word(1)=="60-zos" then a~append("$HASP493 S AOSZ"); end; g~close; end; end   /* the displays of z/OS, on every system */
  f=.stream~new(w"/replies.txt"); f~open("write replace"); f~arrayout(a); f~close
  p=w"/machine.conf"; f=.stream~new(p); f~open("write replace"); f~arrayout(o); f~close
  m=.S370Configuration~read(p)~build; machines~append(m); said~append(.PlexConsole~new(self,i,w"/said.log")); m~connection("0009")~listener=said[i]
  if i>1 then do u over self~SHARED~makearray(" "); m~attach(u,.S370Disk~new(machines[1]~channels~device(u)~volume)); end
  plex~join(m); plex~member(i)~stopped="not loaded"
  r=m~channels~device("0390")~volume
  self~exchange(r,758,"    SID=TK5R,","    SID="names[i]",")
  self~exchange(r,756,"PARM='WARM,NOREQ'",word("PARM='COLD,NOREQ' PARM='WARM,NOREQ'",1+(i>1)))
  self~exchange(r,1950,"********       *&SPOOL    &BUFSIZE  &MAXJOBS  &NUMJOES","&SYNCTOL=15                        SECONDS UNTIL A SYSTEM IS SILENT")
  self~exchange(r,1950,"********       * NOTE: CHANGING ANY OF THE FOLLOWING WILL","S1  SID="names[1]"                     THE SYSTEMS ON THIS SPOOL")
  if names~items>1 then self~exchange(r,1950,"********       * REQUIRE A COLD START OR FORMAT","S2  SID="names[2])
::method exchange                                          /* a text on a track for another one of the same length */
  use arg volume,track,old,new,maybe=.false
  h=volume~heads; new=new~left(max(old~length,new~length)); old=old~left(new~length); a=.S370Text~toEbcdic(old); b=.S370Text~toEbcdic(new); n=0
  do r over volume~update(track%h,track//h); c=r[3]~countstr(a); if c>0 then do; r[3]=r[3]~changestr(a,b); n=n+c; end; end
  if n=0 & \maybe then raise syntax 40.900 array("not on track" track":" old); return n
::method load; expose machines names; use arg i; machines[i]~load("0390"); self~note(names[i] "is loaded")
/* a system that was cut off is switched on again: loaded from its own disks, as a new member at its old place. The spool belongs to the other one now, so never COLD */
::method again
  expose plex machines names
  use arg i
  n=self~exchange(machines[i]~channels~device("0390")~volume,756,"PARM='COLD,NOREQ'","PARM='WARM,NOREQ'",.true); self~load(i)       /* loading a machine gives it its place in the sysplex anew */
::method note; expose plex; use arg t; t="clock" format(plex~time/10000000,,1)":" t; if self~log==.nil then say t; else self~log~log(.Log~INFO,t)
::method clock; expose plex; return plex~time/10000000
::method go; expose plex; use arg seconds; w=plex~run((seconds*10000000)%1); do m over plex~members; if m~stopped\=="" & m~stopped\=="not loaded" then raise syntax 40.900 array("member" m~number "stopped:" m~stopped m~machine~cpu~pswString~c2x); end; return w
::method await                                             /* until system I says this; .false when it does not within so many seconds of their clock */
  expose said
  use arg i,text,seconds=300,from=1
  e=self~clock+seconds; do while self~clock<e; if said[i]~has(text,from) then return .true; self~go(0.5); end; return said[i]~has(text,from)
::method command; expose machines said names; use arg i,text,seconds=3; at=said[i]~lines~items+1; machines[i]~connection("0009")~say(text); self~note(names[i] "<" text); self~go(seconds); return said[i]~lines~section(at)
::method screen                                            /* what a terminal of system I shows after CLEAR, as rows; 3270 records of it in RECORD */
  expose machines
  use arg i,unit="00C1"
  m=machines[i]; if \m~connection(unit)~present then m~connection(unit)~switchOn; d=m~channels~device(unit); self~go(1); d~press("CLEAR"); do 30 until d~panel~has("Logon ===>"); self~go(0.5); end; self~go(1); return d~panel
::method job                                               /* cards for the reader of system I */
  expose machines
  use arg i,cards
  d=.array~new; do l over cards; d~append(.S370Text~toEbcdic(l~left(80))); end; machines[i]~channels~device("000C")~deck(d)
::method save; expose plex work; use arg name; .S370State~savePlex(plex,work"/"name); self~note("saved as" name)
::method restore; expose plex work; use arg name; .S370State~loadPlex(plex,work"/"name,"changed"); self~note("went on from" name)
::class PlexConsole
::attribute lines get
::method init; expose lines plex i path; use arg plex,i,path; lines=.array~new; call SysFileDelete path
::method line; expose lines plex path; use arg s; s=s~strip("T"); lines~append(s); f=.stream~new(path); f~open("write append"); f~lineout(format(plex~clock,6,2) s); f~close
::method has; expose lines; use arg text,from=1; do j=from to lines~items; if lines[j]~pos(text)>0 then return .true; end; return .false
::requires "S370State.cls"
::requires "S370Configuration.cls"
::requires "S370Sysplex.cls"
::requires "LoggingCore.cls"
