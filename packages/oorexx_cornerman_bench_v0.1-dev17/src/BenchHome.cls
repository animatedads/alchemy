/* BenchHome.cls - builds the one bench of an MI, for the plugin's surface class.
 * Architecture: Tom Dyer (Bench has its own MI; customers' runs go to µMIs outside it).
 * Code: Claude (Opus 5.6), 24 December 2026.
 *
 * The operator's file is the one that Cornerman's host program reads (cornerman_plugin_host.rex --config FILE); the
 * environment variable BENCH_CONFIG names it.  So the zone stands in one place only.  The bench reads
 *   zone=UKEU              the zone of this MI; runs stay in it
 *   logs=FOLDER            bench.log goes there; the host's own lines are in host.log
 *   bench.places=FILE.cls CLASS WORDS     who gives the places: CLASS~places(zone,WORDS) answers an array of BenchPlace
 *   bench.place=name=... zones=... me=... xtp=... mac=auto nic=eth1 key=...   a PLACE line of the starter, also bench.place.2=
 *                          and so on.  With them the file of bench.places is written -, and mac=auto is the management unit's
 *                          end of the service NIC that listen= names (10.209.N.2 -> 02:52:53:01:00:NN)
 *   bench.engines=c objc pl1 asm            what customers get; "asm" is every chip.  Without this line: all but C++
 *   bench.libraries=openssl  what a C or C++ program may call besides its own library.  Without this line: nothing
 *   bench.test=1           only then may a place be in this MI's own process
 * What is wrong in the file goes to the log.  The caller hears that the bench is not available.                      */
::requires "BenchService.cls"
::requires "BenchSource.cls"
::requires "BenchObjc.cls"
::requires "BenchPl1.cls"
::requires "BenchMachine.cls"
::requires "BenchLog.cls"
::requires "BenchLibraries.cls"

::class BenchHome public
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-31"
::constant ENGINES "c objc pl1 asm"
::method service class guarded             /* made at the first call, then the same one */
  expose service
  if \var("SERVICE") then service=.nil
  if service==.nil then service=self~build(self~read(value("BENCH_CONFIG",,"ENVIRONMENT")))
  return service
::method store class                       /* what the surface hands each call's own store to */
  return self~service~store
::method read class
  use strict arg file
  if file=="" then call benchRefuse "PLUGIN_UNAVAILABLE","the bench has no configuration"
  s=.stream~new(file)
  if s~open("read")\=="READY:" then call benchRefuse "PLUGIN_UNAVAILABLE","the bench has no configuration"
  d=.directory~new
  do l over s~arrayIn
    l=l~strip
    if l=="" | l~left(1)=="#" then iterate
    parse var l k "=" v
    d[k~strip~lower]=v~strip
  end
  s~close
  return d
::method build class
  use strict arg c
  log=.nil
  if c["logs"]\==.nil then log=.BenchLog~new(.BenchLogFile~new("bench-file",c["logs"]"/bench.log"))
  signal on syntax name bad
  return self~built(c,.BenchPluginStore~new,log)
  bad:
  x=benchRefusalFrom(condition("O"))
  if log\==.nil then log~note("bench NOT ready:" x~string~translate("  ","0a0d"x) x~where)
  call benchRefuse "PLUGIN_UNAVAILABLE","the bench is not set up"
::method built class                       /* the places, the engines and the service, from the lines of a file */
  use strict arg c,store,log
  if c["zone"]==.nil then call benchRefuse "PLUGIN_UNAVAILABLE","no zone"
  zone=c["zone"]
  if c["bench.places"]==.nil then call benchRefuse "PLUGIN_UNAVAILABLE","no bench.places"
  parse value c["bench.places"] with file name words
  path=SysSearchPath("REXX_PATH",file)
  if path=="" then call benchRefuse "PLUGIN_UNAVAILABLE","bench.places:" file "is not on REXX_PATH"
  giver=.Package~new(path)~findClass(name)
  if giver==.nil then call benchRefuse "PLUGIN_UNAVAILABLE","bench.places: no class" name "in" file
  if words~word(1)=="-" then words=self~placeFile(c) words~subword(2)
  places=giver~places(zone,words~strip)
  file=c["stopfile"]
  if file==.nil then if c["root"]\==.nil then file=c["root"]"/host.stop"
  if file\==.nil & giver~hasMethod("closeAll") then self~start("closeWhen",file,giver)
  do p over places
    if \p~isolated & c["bench.test"]\=="1" then call benchRefuse "PLUGIN_UNAVAILABLE","place" p~name "is in the bench's own process; that is for tests only"
  end
  list=self~engineList(self~orElse(c["bench.engines"]))
  list=self~fitting(list,places,log)
  if c["bench.libraries"]\==.nil then self~allow(list,c["bench.libraries"])
  s=.BenchService~new(list,store,.BenchQueue~new(places,log),zone,log)
  if log\==.nil then log~note("bench ready zone" zone "places" places~items "engines" list~items)
  return s
/* An engine that no place can take would be lost at every run: it is not offered, and the log says why. */
::method fitting class private
  use strict arg list,places,log
  most=0; heap=0
  do p over places
    if p~mostText>0 & (most=0 | p~mostText<most) then most=p~mostText
    if p~heap>0 & (heap=0 | p~heap<heap) then heap=p~heap
  end
  good=.array~new
  do e over list
    why=""
    if heap>0 & e~heap>heap then why="it needs" e~heap "MiB for a run and a place gives" heap
    else if most>0 & e~level=="source" then if e~guestText~length>most then why="its text has" e~guestText~length "bytes and a place takes" most
    if why=="" then good~append(e)
    else if log\==.nil then log~note("engine" e~id "is NOT offered:" why)
  end
  if good~items=0 then call benchRefuse "PLUGIN_UNAVAILABLE","no engine fits the places"
  return good
/* Links to other nodes have threads of their own, and with them the process would not end.  Cornerman's host has no word for a
   plugin when it stops, but the file that stops it stays there until the next start. */
::method closeWhen class unguarded
  use strict arg file,giver
  do until SysFileExists(file); call SysSleep 1; end
  giver~closeAll
::method placeFile class private           /* the PLACE lines of this file, as the starter's reader wants them */
  use strict arg c
  if c["root"]==.nil | c["bench.place"]==.nil then call benchRefuse "PLUGIN_UNAVAILABLE","bench.places - needs root= and bench.place="
  names=.array~of("bench.place"); do i=2 to 9; names~append("bench.place."i); end
  t=""
  do n over names
    if c[n]==.nil then iterate
    l=c[n]
    if wordpos("mac=auto",l)>0 then do
      parse value c["listen"] with ten "." grid "." net "." host ":" .
      if ten\=="10" | grid\=="209" | host\=="2" | \net~datatype("W") then call benchRefuse "PLUGIN_UNAVAILABLE","mac=auto needs listen=10.209.N.2:PORT"
      l=l~changestr("mac=auto","mac=02:52:53:01:00:"net~d2x(2)~lower)
    end
    t=t||"PLACE" l||"0a"x
  end
  file=c["root"]"/places.conf"
  s=.stream~new(file)
  if s~open("write replace")\=="READY:" then call benchRefuse "PLUGIN_UNAVAILABLE","cannot write" file
  s~charout(t); s~close
  return file
::method orElse class private
  use strict arg v
  if v==.nil then return self~ENGINES
  if v~space=="" then return self~ENGINES
  return v
::method allow class                       /* a word that is not in the registry stops the bench: the operator meant something */
  use strict arg list,words
  do w over words~space~makearray(" ")
    x=.BenchLibraries~about(w)
    do e over list; if wordpos(w,e~libraries)>0 & wordpos(w,e~offers)=0 then e~offers=(e~offers w)~strip; end
  end
::method engineList class
  use strict arg words
  list=.array~new
  do w over words~space~makearray(" ")
    select case w
      when "c" then list~append(.BenchCEngine~new)
      when "cpp" then list~append(.BenchCppEngine~new)
      when "objc" then list~append(.BenchObjcEngine~new)
      when "pl1" then list~append(.BenchPl1Engine~new)
      when "asm" then do chip over .BenchMachineEngine~chips; list~append(.BenchMachineEngine~new(chip)); end
      otherwise do
        chip=w~substr(5)
        if w~left(4)\=="asm-" | \.BenchMachineEngine~chips~hasItem(chip) then call benchRefuse "PLUGIN_UNAVAILABLE","bench.engines: no engine" w
        list~append(.BenchMachineEngine~new(chip))
      end
    end
  end
  return list

/* The same calls as BenchStore, on the store that Cornerman gives a plugin for one tenant: text by key, in the plugin's own
   zone.  The surface binds the store of its call first; Cornerman never runs two calls of one tenant at one time.
   A put replaces a file in two moves, so nothing is put over an older copy: s7.12 after s7.11, then the older one goes. */
::class BenchPluginStore public
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-31"
::method init
  expose stores
  stores=.directory~new
::method bind guarded
  expose stores
  use strict arg tenant,store
  if store==.nil then call benchRefuse "INTERNAL","no store for this tenant"
  stores[c2x(tenant)]=store
::method release guarded
  expose stores
  use strict arg tenant
  stores~remove(c2x(tenant))
::method of private
  expose stores
  use strict arg tenant
  s=stores[c2x(tenant)]
  if s==.nil then call benchRefuse "INTERNAL","no store is bound for this tenant"
  return s
::method copies private                    /* name -> array of (number, text), highest first */
  use strict arg tenant,name
  list=.array~new; head=name"."
  do e over self~of(tenant)~entries
    if e["key"]~left(head~length)\==head then iterate
    n=e["key"]~substr(head~length+1)
    if \n~datatype("W") then iterate
    at=1
    do while at<=list~items
      if list[at][1]<n then leave
      at=at+1
    end
    if at=1 then list~insert(.array~of(n,e["value"]),.nil)
    else list~insert(.array~of(n,e["value"]),at-1)
  end
  return list
::method put private
  use strict arg tenant,name,text
  old=self~copies(tenant,name); n=1
  if old~items>0 then n=old[1][1]+1
  if \self~of(tenant)~put(name"."n,text) then call benchRefuse "INTERNAL","the store did not take the session"
  do o over old; self~of(tenant)~remove(name"."o[1]); end
::method newId guarded
  use strict arg tenant
  old=self~copies(tenant,"last"); n=1
  if old~items>0 then n=old[1][2]+1
  self~put(tenant,"last",n)
  return "s"n
::method list guarded
  use strict arg tenant
  numbers=.array~new
  do e over self~of(tenant)~entries
    parse value e["key"] with "s" n "." copy
    if e["key"]\=="s"n"."copy | \n~datatype("W") | \copy~datatype("W") then iterate
    if \numbers~hasItem(n) then numbers~append(n)
  end
  out=.array~new
  do n over numbers~sortWith(.NumericComparator~new); out~append("s"n); end
  return out
::method load guarded
  use strict arg tenant,sid
  do c over self~copies(tenant,self~sound(sid))
    lines=c[2]~makearray("0a"x)
    if lines~items>0 then if lines[lines~items]=="end" then return lines
  end
  return .nil
::method save guarded
  use strict arg tenant,sid,lines
  self~put(tenant,self~sound(sid),lines~makestring("L","0a"x))
::method erase guarded
  use strict arg tenant,sid
  do c over self~copies(tenant,self~sound(sid))
    if \self~of(tenant)~remove(sid"."c[1]) then call benchRefuse "INTERNAL","session file not deleted"
  end
::method eraseTenant guarded
  use strict arg tenant
  do e over self~of(tenant)~entries
    if \self~of(tenant)~remove(e["key"]) then call benchRefuse "INTERNAL","a file of the tenant was not deleted"
  end
::method sound private
  use strict arg sid
  if sid~left(1)\=="s" | \sid~substr(2)~datatype("W") | sid~verify("s0123456789")>0 then call benchRefuse "NOT_FOUND","no session" sid
  return sid
