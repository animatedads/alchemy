/* AosBuild.cls - AlchemyOS3xx is made on your computer: the official TK5 is loaded, each overlay runs its jobs in MVS, and the tracks they wrote become a layer.
   Architecture: Tom Dyer (a series of overlays; TK5 stays the one of Rob Prins). Code: Claude (Opus 5.6), 28 December 2026.
   WORK has everything that is made:  layers/VOLUME.UNIT  layers/applied.txt  build.state  aos.conf  aos.state  prt00e.txt  console.log
   Nothing in WORK may be published: layers hold parts of TK5 and of the packages you fetched. */
::options digits 20
::class AosBuild public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-28"
::constant SYSTEMS "0390 0391 0392 0298 0299 0380 0190 0191 0192"        /* volumes that a layer may change; not page, spool and work */
::attribute machine get
::attribute work get
::attribute card get
::attribute emulator get
::attribute root get
::attribute log
::attribute port                                           /* not .nil: the displays are TN3270 at this port and the next ones, else panels inside */
::method init
  expose root volumes work emulator card machine
  use arg root,volumes,work,emulator
  card=.array~new; machine=.nil; self~port=.nil; self~log=.LogNullLogger~instance; call SysMkDir work; do d over .array~of("layers","cards","tapes"); call SysMkDir work"/"d; end
::method path; expose work; use arg name; return work"/"name
::method note; use arg text; self~log~log(.Log~INFO,text)
::method wrong; use arg text; self~log~log(.Log~ERROR,text); raise syntax 40.900 array(text)

/* ---- TK5 ---- */
::method checkVolumes                                      /* the sums of the volumes in TK5 Update 6 as Rob Prins published it on 30 November 2026 */
  expose root volumes
  bad=0; f=.stream~new(root"/tk5-update6.sha256")
  do l over f~arrayin; if l="" | l~left(1)="#" then iterate; parse var l sum name; name=name~strip; p=volumes"/"name; if .stream~new(p)~query("exists")=="" then self~wrong("no" name "in" volumes)
    a=.array~new; address system "sha256sum '"p"'" with output using (a); if a~items=0 then self~wrong("no sha256sum on this computer"); if a[1]~word(1)\==sum then do; bad=bad+1; self~log~log(.Log~WARN,name "is not the volume of TK5 Update 6 as published"); end; else self~note(name "is as published"); end
  return bad
::method unpack                                            /* once: the volumes with plain tracks in WORK/volumes, see tools/unpack.py */
  expose root volumes work
  if .stream~new(work"/volumes/work04.293")~query("exists")=="" then do; self~note("unpacking the volumes, once"); address system "python3 '"root"/tools/unpack.py' '"volumes"' '"work"/volumes' >'"work"/unpack.log'"; if rc\=0 then self~wrong("unpacking failed, see unpack.log"); end; volumes=work"/volumes"
/* ---- overlays ---- */
::method overlays                                          /* the folders in order */
  expose root
  o=.array~new; call SysFileTree root"/overlays/*","d.","DO"; do i=1 to d.0; if .stream~new(d.i"/Overlay.cls")~query("exists")\=="" then o~append(d.i); end; o=o~sort; a=.array~new
  do p over o; c=.package~new(p"/Overlay.cls")~findClass("Overlay"); a~append(c~new(p,self)); end; return a
::method overlay; use arg name; do o over self~overlays; if o~id==name | o~id~substr(o~id~pos("-")+1)==name then return o; end; self~wrong("no such overlay:" name)
::method applied; a=.array~new; f=.stream~new(self~path("layers/applied.txt")); if f~query("exists")=="" then return a; do l over f~arrayin; if l\="" then a~append(l~word(1)); end; f~close; return a
::method layerOf; use arg unit; return self~path("layers/"unit)
/* ---- the machine: tk5.conf of the emulator, our folders, our layers, and what the applied overlays add ---- */
::method configure
  expose volumes work emulator
  use arg terminals="panel:"; if arg(1,"O") then if self~port\==.nil then terminals="tn3270:"self~port
  o=.array~new; o~append("# made by AosBuild.cls from tk5.conf; it is written again each time"); more=.array~new; answers=.array~new; done=self~applied
  do x over self~overlays; if done~hasItem(x~id) then do; more~appendAll(x~configuration); answers~appendAll(x~replies); end; end
  do l over .stream~new(emulator"/tools/tk5.conf")~arrayin
    if l~word(1)="folder" then l="folder dasd="volumes "operator="work "spool="work "cards="work"/cards tapes="work"/tapes"; if l~word(1)="console" then l="console 0009 connect=operator:console.log replies="work"/replies.txt"
    if l~word(1)="disk" then if .stream~new(self~layerOf(l~word(2)))~query("exists")\=="" then l=l "changes="self~layerOf(l~word(2))
    if l~word(1)="reader" then if l~word(2)="000C" then l="reader 000C"; if l~word(1)="display" then l=l~changestr("tn3270:3270",terminals); o~append(l)
  end
  o~appendAll(more); self~write("aos.conf",o); first=.false; do l over answers; if l~word(1)=="IEA101A" then first=.true; end; if \first then answers~appendAll(.stream~new(emulator"/tools/tk5.conf.replies")~arrayin); self~write("replies.txt",answers); return self~path("aos.conf")
::method write; use arg name,lines; f=.stream~new(self~path(name)); f~open("write replace"); f~arrayout(lines); f~close
::method load                                              /* START: a unit for a fresh start, or a state */
  expose machine work ready said
  use arg start="0390"
  c=.S370Configuration~read(self~configure); machine=c~build; ready=.false; said=.array~new; machine~connection("0009")~listener=self
  if start~length>4 then do; .S370State~load(machine,start,"changed"); self~note("went on from" start); return; end
  self~note("loading" start", one or two minutes with the block engine, 10 to 15 without"); machine~load(start); at=0; t=time("F")
  do until ready; self~go(1); if machine~cpu~ic-at>=25000000 then do; at=machine~cpu~ic; self~note(at%1000000 "million instructions,"  (time("F")-t)%1000000 "s"); end; if machine~cpu~ic>900000000 then self~wrong("MVS is not complete after 900 million instructions"); end
  self~go(20); self~note("MVS is complete after" (time("F")-t)%1000000 "s")
::method line; expose ready said; use arg s; said~append(s~strip("T")); if s~pos("system initialization complete")>0 then ready=.true
::method heard; expose said; return said                    /* all that the console said, as it grows */
::method said; expose said; use arg text; do l over said; if l~pos(text)>0 then return .true; end; return .false
::method go; expose machine; use arg n; do n; why=machine~run(100000); machine~poll; if why\=="LIMIT" & why\=="IDLE" then self~wrong("the machine stopped:" why machine~cpu~reason); end
::method save; expose machine; use arg name; .S370State~save(machine,self~path(name)); self~note("state in" name)
::method say; expose machine; use arg command; machine~connection("0009")~say(command); self~go(10)
/* ---- jobs. cards: an array of lines without the JOB statement; answers what the job printed ---- */
::method useCard                                           /* a file with your JOB statement: //NAME JOB ... and its continuation. Passwords stay in it */
  expose card
  use arg path; f=.stream~new(path); if f~query("exists")=="" then self~wrong("no" path": it must have your JOB statement, see README.md"); card=.array~new
  do l over f~arrayin; if l\="" then card~append(l~strip("T")); end; if card~items=0 | card[1]~word(2)\="JOB" then self~wrong(path "does not begin with a JOB statement")
::method submit
  expose card machine said
  use arg name,lines,limit=6000,worst=0
  if card~items=0 then self~wrong("no JOB statement"); p=self~path("prt00e.txt"); f=.stream~new(p); was=0; if f~query("exists")\=="" then was=f~query("size"); x=.array~new; x~append("//"name~left(8) card[1]~subword(2)); do i=2 to card~items; x~append(card[i]); end
  do l over lines; if l~length>80 then self~wrong("longer than a card:" l); x~append(l); end; if lines~lastItem\=="//" then x~append("//")
  d=.array~new; do l over x; d~append(.S370Text~toEbcdic(l~left(80))); end; said~empty; self~note("job" name", " x~items "cards"); machine~channels~device("000C")~deck(d); n=0; t=time("F")
  do forever; self~go(1); n=n+1; if self~said("$HASP395" name~left(8)) | self~said("$HASP395" name" ") then leave; if self~said("IEF452I" name) | self~said("IEFC452I" name) then if worst=="ANY" then leave; else self~wrong("JCL error in job" name", see prt00e.txt"); if n>limit then self~wrong("job" name "does not end"); end
  do 600 until self~said("$HASP250" name); self~go(1); end; self~go(5); machine~connection("000E")~page; f=.stream~new(p); f~open("read binary"); f~seek("="was+1 "read"); out=f~charin(was+1,f~query("size")-was); f~close
  if worst=="ANY" then return out                          /* the caller reads the codes himself */
  bad=.array~new; do l over out~makearray("0a"x); parse var l "IEF142I" job step . "COND CODE" code .; if code\="" then do; self~note(l~substr(l~pos("IEF142I")+8)~space); if code~datatype("W") then if code>worst then bad~append(l~strip); end; if l~pos("IEF450I")>0 | l~pos("IEF272I")>0 then bad~append(l~strip); end
  self~note("job" name "ended after" (time("F")-t)%1000000 "s"); if bad~items>0 then do; do l over bad; self~log~log(.Log~WARN,l); end; self~wrong("job" name "did not go well, see prt00e.txt"); end; return out
::method member                                            /* a member of a card library, as lines */
  use arg library,name
  t=self~submit("AOSMEMB",.array~of("//PRINT    EXEC PGM=IEBGENER","//SYSPRINT DD  DUMMY","//SYSIN    DD  DUMMY","//SYSUT2   DD  SYSOUT=*","//SYSUT1   DD  DSN="library"("name"),DISP=SHR","//         DD  DATA,DLM='@@'","//AOSMEMB-END","@@"))
  o=.array~new; on=.false; do l over t~makearray("0a"x); l=l~changestr("0c"x,"")~changestr("0d"x,""); if l~strip=="//AOSMEMB-END" then return o; if \on then on=l~left(2)=="//" & l~word(2)=="JOB" & l~pos("AOSMEMB")=0; if on then o~append(l~left(80)); end; self~wrong("the member" library"("name") did not come")
::method see                                               /* one of these texts on a panel; waits by the clock of MVS, because an idle machine comes back at once */
  expose machine
  use arg panel,texts,seconds=60; e=machine~cpu~now+seconds*10000000; if texts~isA(.string) then texts=.array~of(texts)
  do 9000; do t over texts; if panel~has(t) then return .true; end; if machine~cpu~now>e then return .false; self~go(1); end; return .false
/* ---- layers ---- */
::method apply
  expose machine
  use arg overlay
  if self~applied~hasItem(overlay~id) then do; self~note(overlay~id "is already there"); return; end
  do n over overlay~needs; if \self~applied~hasItem(n) then self~wrong(overlay~id "needs" n); end; self~note("=====" overlay~id": " overlay~title); overlay~prepare
  do u over self~SYSTEMS~makearray(" "); machine~channels~device(u)~volume~touched~empty; end; overlay~run; self~go(20)
  do u over self~SYSTEMS~makearray(" ")
    v=machine~channels~device(u)~volume; new=v~touched; if new~items=0 then iterate; if \overlay~units~hasItem(u) then do; self~note("not kept:" new~items "tracks of" v~serial); iterate; end
    keep=.directory~new; do t over new~allIndexes; keep[t]=1; end; if .stream~new(self~layerOf(u))~query("exists")\=="" then do; o=.S370Volume~new(v~path); o~lay(self~layerOf(u)); do t over o~changed~allIndexes; keep[t]=1; end; end
    all=v~changed; aside=.directory~new; do t over all~allIndexes; if keep[t]==.nil then aside[t]=all~remove(t); end; n=v~keepTracks(self~layerOf(u)); do t over aside~allIndexes; all[t]=aside[t]; end; self~note(n "tracks of" v~serial "are in the layer")
  end
  f=.stream~new(self~path("layers/applied.txt")); f~open("write append"); f~lineout(overlay~id date("S") overlay~title); f~close; self~save("build.state")
/* what an overlay is: a folder with Overlay.cls, class Overlay subclass AosOverlay */
::class AosOverlay public
::attribute folder get
::attribute build get
::method init; expose folder build; use arg folder,build
::method id; expose folder; return folder~substr(folder~lastPos("/")+1)
::method title; return self~id
::method needs; return .array~new                          /* overlays that must be there */
::method units; return .array~of("0390")                   /* volumes that are kept */
::method configuration; return .array~new                  /* lines for the configuration */
::method replies; return .array~new                        /* lines for the answers at the console */
::method prepare                                           /* before anything: is what must be fetched there? */
::method run; return
::method check; return .true                               /* on the freshly started system: answers whether it works */
::method lines; expose folder; use arg name; f=.stream~new(folder"/"name); if f~query("exists")=="" then self~build~wrong("no" name "in" folder); a=f~arrayin; f~close; return a
::method in; use arg text,what; if text~pos(what)=0 then do; self~build~log~log(.Log~ERROR,self~id": not found:" what); return .false; end; return .true
::requires "S370Configuration.cls"
::requires "S370State.cls"
::requires "S370Dasd.cls"
::requires "LoggingCore.cls"
