/* UmiStarter.cls -- the program on a management unit that starts µMIs for the MIs that control them.
 * rexxos_umi_starter v0.1-dev7.
 *
 * Architecture: Tom Dyer, 24 Dec 2026: "it will need to be kick started. umi run outside the mi that controls the run for them";
 * "in operation, bench runs on a mi and the actual emulators can probably run on a umi"; not a fixed count of two.
 * Coding: Claude (Opus 5.6), grid chat.  What a run needs, and the zone rule: Claude (Opus 5.6), lane cornerman-bench.
 * The µMI itself, unchanged: UmiNativeHost of rexxos_grid_emulator (parent), ChatGPT's native ooRexx guest, Muse's BIOS and QEMU.
 *
 * One RUN is one fresh µMI: program, arguments and files in, one answer back, and the µMI is gone.  A RUN changes nothing
 * outside, so it may be sent again elsewhere when no answer comes.
 *
 * WHO DECIDES WHAT
 *   The MI:      what runs, in what order, how often it is tried, and when it is stopped.
 *   The starter: whether this caller may, whether it may be here (zone), and when there is room.
 *   A caller can never name a file, a command, a guest or a library's file: a library is one of the starter's own, by name
 *   and SHA-256.  What the caller says it is does not count: the carrier tells the starter who is asking.
 *
 * ROOM: at most `most` µMIs at once for the whole starter, `most` of each caller for that caller, and the memory rule of the
 * parent (it waits until the host has what the guest may write).  A run waits its turn for at most `wait` seconds, then BUSY.
 * Turns go round the callers, so one that sends a hundred runs does not hold up one that sends one.
 *
 * STATUS of an answer
 *   from the µMI:     OK, REXX_ERROR, DEADLINE, CRASHED, REFUSED (as UmiNativeHost gives them), STOPPED
 *   from the starter: BUSY (try later or elsewhere), NOT_HERE (zone), NOT_ALLOWED, BAD_REQUEST, SEND_PROGRAM
 */
/* dev3, dev4: ANOTHER NODE.  A starter may have peers: starters of other management units, each with the zones it serves (PEER lines).
 * A run of a caller with relay=1 goes to a peer when its zone is not served here, or when there is no room here within two
 * seconds.  Its messages go back the same way.  A peer is a caller there like any other, with limits of its own, and has
 * relay=0, so a run is passed on once at most.  The program, the arguments and the answer pass through this management unit. */
::class UmiStarter public
::method module_version class
  return "0.1-dev7"
::method module_lastChanged class
  return "2026-12-25"
::attribute name get unguarded
::attribute most get unguarded

/* config: a UmiStarterConfig; dir: this starter's own folder; log: note(text), or .nil; maker: for tests */
::method init
  expose config name dir log maker most free hosts waiting running active served stopping programs peers relayed
  use strict arg config, dir, log=.nil, maker=.nil
  if config~problem\=="" then raise syntax 93.900 array("µMI starter:" config~problem)
  name=config~name
  if \SysIsFileDirectory(dir) then call SysMkDir dir
  if maker==.nil then maker=.UmiHostMaker~new
  self~sweep(dir)
  most=config~most; if most=0 then most=maker~cores
  free=.queue~new; hosts=0; waiting=.array~new; running=.directory~new; active=.directory~new; programs=.directory~new; served=0; stopping=.false
  peers=.nil; relayed=.directory~new
  self~note("ready: zones" config~zones", at most" most "µMIs at once, heap to" config~heap "MiB, guest" maker~guest)
::method peerList private unguarded
  expose peers
  return peers
::method peers                            /* a UmiPlaces with the other starters */
  expose peers
  use strict arg peers
/* what a starter that died left in this folder: its µMIs are ended before the first new one */
::method sweep private
  use strict arg dir
  call SysFileTree dir"/qemu.pid", "f.", "FSO"
  do i=1 to f.0
    p=linein(f.i); call stream f.i, "c", "close"
    if \umiWhole(p, 2, 4194304) then iterate
    c="/proc/"p"/cmdline"; if \SysFileExists(c) then iterate
    s=.stream~new(c); ignore=s~open("read shared nobuffer"); t=""; do 64; x=s~charin(, 4096); if x=="" then leave; t=t||x; end; s~close
    if t~pos(f.i)=0 then iterate                    /* the number belongs to another program by now */
    ignore=SysKill(-p, 9); self~note("a µMI of an earlier starter ended:" p)
  end
::method note unguarded
  expose log
  use strict arg text
  if log\==.nil then log~note(text)

/* one record of a caller, one record back.  Unguarded: many activities are in here, each waiting for its own run. */
::method ask unguarded
  expose config
  use strict arg record, caller, back=.nil       /* back: call(record) reaches the MI while its run is in work */
  r=.UmiWire~unpack(record)
  if r~isA(.string) then return self~answer("", "BAD_REQUEST", r)
  c=config~caller(caller)
  if c==.nil then return self~answer(umiShort(r["id"], 64), "NOT_ALLOWED", "this caller is not known here")
  if \umiName(r["id"]) then return self~answer("", "BAD_REQUEST", "the id is not 1 to 64 letters, digits, '.', '_' or '-'")
  select
    when r["kind"]=="UMIRUN01" then return self~runOne(r, c, back)
    when r["kind"]=="UMISTO01" then do
      if self~isRelayed(c["name"], r["id"]) then do; peers=self~peerList; peers~stopRun(r["id"]); self~note(c["name"] r["id"] "stopped by its MI, at the peers"); return self~answer(r["id"], "OK", "stopped"); end
      return self~stopOne(r["id"], c)
    end
    when r["kind"]=="UMIASK01" then return self~can(r["id"], c)
    otherwise return self~answer(r["id"], "BAD_REQUEST", "a starter does not take" r["kind"])
  end

::method answer private unguarded
  expose name
  use strict arg id, status, msg, r=.nil, waited=0, ran=0, host=.nil, provision=.nil
  d=.directory~new; d["id"]=id; d["status"]=status; d["msg"]=umiShort(msg, 400); d["code"]=""; d["output"]=""; d["sha256"]=""
  d["waited"]=waited; d["ran"]=ran; d["slots"]=""; d["log"]=""; d["errors"]=""; d["place"]=name
  if r\==.nil then do
    d["code"]=r~code~string; d["output"]=r~output~string; d["sha256"]=umiSha(d["output"])
    l=host~logs
    d["log"]=l["JobOutput"]["text"]; d["errors"]=l["JobErrors"]["text"]
    if provision\==.nil & r~status=="OK" then do
      a=.array~new
      do s over provision~slotList
        if s["kind"]\=="OUTPUT" then iterate
        s=s~copy; s["bytes"]=host~collect(s["name"]); a~append(s)
      end
      d["slots"]=.UmiWire~packSlots(a)
    end
  end
  return .UmiWire~pack("UMIANS01", d)

/* what is wrong with a RUN for this caller, as "STATUS text", or "" */
::method wrong private unguarded
  expose config
  use strict arg r, c
  if \umiName(r["zone"]) then return "BAD_REQUEST the zone is not a name"
  here=(wordpos(r["zone"], config~zones)>0)
  if \here & \self~relays(r["zone"], c) then return "NOT_HERE a run of zone" r["zone"] "may not run here; this place serves" config~zones
  if wordpos(r["zone"], c["zones"])=0 then return "NOT_ALLOWED this caller has no runs in zone" r["zone"]
  if \umiWhole(r["heap"], 16, 896) then return "BAD_REQUEST the heap is not 16 to 896 MiB"
  most=c["heap"]; if here then most=min(most, config~heap)
  if r["heap"]>most then return "NOT_ALLOWED a heap of" r["heap"] "MiB; this caller may have" most
  if \umiWhole(r["deadline"], 1, 86400000) then return "BAD_REQUEST the deadline is not a number of milliseconds"
  if r["deadline"]>c["seconds"]*1000 then return "NOT_ALLOWED a deadline of" r["deadline"] "ms; this caller may have" c["seconds"]*1000
  if \umiWhole(r["wait"], 0, 3600) then return "BAD_REQUEST the wait is not 0 to 3600 seconds"
  if \umiWhole(r["step"], 0, 999999999) | \umiWhole(r["attempt"], 1, 999999999) then return "BAD_REQUEST step or attempt"
  if r["sha"]~length\=64 | r["sha"]~verify("0123456789abcdef")>0 then return "BAD_REQUEST the program's SHA-256 is not one"
  if r["ops"]\=="" then do
    if r["ops"]~space\==r["ops"] | r["ops"]~words>32 then return "BAD_REQUEST the operations are not a list of at most 32 names"
    do o over r["ops"]~makeArray(" "); if \umiName(o) then return "BAD_REQUEST an operation is not a name"; end
  end
  return ""

::method relays private unguarded         /* may this caller's runs of this zone go to a peer? */
  expose config peers
  use strict arg zone, c
  if peers==.nil then return .false
  return c["relay"]=1 & wordpos(zone, config~peerZones)>0
/* a run at a peer: its answer, as the record for the MI */
::method runThere private unguarded
  expose peers
  use strict arg r, c, back
  id=r["id"]
  if \self~began(c["name"], id) then return self~answer(id, "BAD_REQUEST", "a run with this id is in work")
  t0=.DateTime~new; signal on any name odd
  desk=.nil; if r["ops"]\=="" & back\==.nil then desk=.UmiRelayDesk~new(back)
  a=peers~run(r, r["zone"], r["wait"]+r["deadline"]/1000+30, desk)
  self~ended(c["name"], id)
  if a~isA(.string) then do; parse var a st why; self~note(c["name"] id st "at the peers:" why); return self~answer(id, st, why, , umiMs(t0)); end
  self~note(c["name"] id a["status"] "at" umiShort(a["place"], 64) "zone" r["zone"] "after" umiMs(t0) "ms, answer" a["output"]~length "bytes")
  return .UmiWire~pack("UMIANS01", a)
odd:
  self~ended(c["name"], id); why=condition("O")~message~string
  self~note(c["name"] id "LOST at the peers:" umiShort(why, 200))
  return self~answer(id, "LOST", why, , umiMs(t0))
::method began private
  expose relayed
  use strict arg who, id
  if relayed~hasIndex(who id) then return .false
  relayed[who id]=1; return .true
::method ended private
  expose relayed
  use strict arg who, id
  relayed~remove(who id)
::method isRelayed private
  expose relayed
  use strict arg who, id
  return relayed~hasIndex(who id)

::method provisionFor private unguarded   /* raises with a message when the caller's slots or libraries will not do */
  expose config
  use strict arg r
  p=.UmiProvision~new; if r["heap"]>16 then p~heap(r["heap"])
  a=.UmiWire~unpackSlots(r["slots"]); if a~isA(.string) then raise syntax 93.900 array(a)
  do s over a
    select
      when s["kind"]=="INPUT" then p~input(s["name"], s["bytes"], s["cap"])
      when s["kind"]=="WORK" then p~work(s["name"], s["cap"])
      otherwise p~output(s["name"], s["cap"])
    end
  end
  ls=r["libraries"]~makeArray(" ")
  if ls~items//2\=0 | ls~items>32 then raise syntax 93.900 array("libraries are pairs of name and SHA-256")
  do i=1 to ls~items by 2
    l=config~library(ls[i])
    if l==.nil then raise syntax 93.900 array("this place has no library" umiShort(ls[i], 64))
    if l["sha"]\==ls[i+1] then raise syntax 93.900 array("the library" ls[i] "here is" l["sha"]~left(16)", not the one asked for")
    p~library(ls[i], l["file"], l["sha"])
  end
  return p

::method runOne private unguarded
  expose config
  use strict arg r, c, back
  id=r["id"]
  why=self~wrong(r, c)
  if why\=="" then do; parse var why st why; self~note(c["name"] id st why); return self~answer(id, st, why); end
  if r["source"]=="" then do
    r["source"]=self~programOf(c["name"], r["sha"])
    if r["source"]==.nil then return self~answer(id, "SEND_PROGRAM", "this place does not have the program")
  end
  else if umiSha(r["source"])\==r["sha"] then return self~answer(id, "BAD_REQUEST", "the program is not its SHA-256")
  else self~keepProgram(c["name"], r["sha"], r["source"])
  there=self~relays(r["zone"], c); wait=r["wait"]
  if wordpos(r["zone"], config~zones)=0 then return self~runThere(r, c, back)
  if there then wait=min(wait, 2)
  signal on syntax name bad
  p=self~provisionFor(r)
  signal off syntax
  t0=.DateTime~new
  ticket=self~enter(c, id)
  if ticket~isA(.string) then if there & ticket~word(1)=="BUSY" then return self~runThere(r, c, back)
  if ticket~isA(.string) then do; parse var ticket st why; self~note(c["name"] id st why); return self~answer(id, st, why); end
  /* its turn, or not in time */
  until=.DateTime~new~addSeconds(wait)
  do while ticket["host"]==.nil & \ticket["stop"]
    left=(until-.DateTime~new)~totalSeconds
    if left<=0 then do
      if self~leaveQueue(ticket) then do
        if there then return self~runThere(r, c, back)
        self~note(c["name"] id "BUSY after" r["wait"] "s")
        return self~answer(id, "BUSY", "no room within" r["wait"] "seconds", , umiMs(t0))
      end
      iterate                                          /* its turn came at this very moment */
    end
    ignore=ticket["bell"]~wait(min(left, 5))
  end
  waited=umiMs(t0)
  if ticket["host"]==.nil then return self~answer(id, "STOPPED", "stopped by its MI before it started", , waited)
  h=ticket["host"]; t1=.DateTime~new
  signal on syntax name broken
  h~provide(p)
  f=.nil; if r["ops"]\=="" then f=.UmiForward~new(id, r["ops"], back, config~carry)
  res=h~run(h~load(r["source"]), r["entry"], r["job"], r["step"], r["attempt"], r["args"], r["deadline"], "", f)
  ran=umiMs(t1); st=res~status; if ticket["stop"] then st="STOPPED"
  a=self~answer(id, st, res~msg~string, res, waited, ran, h, p)
  signal off syntax
  self~leave(ticket, h, ticket["stop"] | st=="CRASHED")
  self~note(c["name"] id st "zone" r["zone"] "heap" r["heap"] "waited" waited "ms, ran" ran "ms, answer" res~output~string~length "bytes")
  return a
bad:
  why=condition("O")~message~string
  self~note(c["name"] id "BAD_REQUEST" umiShort(why, 200))
  return self~answer(id, "BAD_REQUEST", why)
broken:                                                  /* the parent of the µMI failed, not the run: another place may do it */
  why=condition("O")~message~string
  self~leave(ticket, h, .true)
  self~note(c["name"] id "BUSY the parent failed:" umiShort(why, 200))
  return self~answer(id, "BUSY", "this place could not run it:" why, , waited, umiMs(t1))

/* ---- programs a caller sent, for that caller only: the last 16, together at most 16 MiB ---- */
::method programOf private
  expose programs
  use strict arg who, sha
  l=programs[who]; if l==.nil then return .nil
  do i=1 to l~items; if l[i][1]==sha then do; p=l[i]; l~delete(i); l~append(p); return p[2]; end; end
  return .nil
::method keepProgram private
  expose programs
  use strict arg who, sha, source
  l=programs[who]; if l==.nil then do; l=.array~new; programs[who]=l; end
  do i=l~items to 1 by -1; if l[i][1]==sha then l~delete(i); end
  l~append(.array~of(sha, source))
  do forever
    n=0; do p over l; n+=p[2]~length; end
    if l~items<=16 & n<=16777216 then return
    l~delete(1)
  end

/* ---- room: these few methods are guarded, so there is one view of who runs and who waits ---- */
::method enter private
  expose waiting active stopping
  use strict arg c, id
  if stopping then return "BUSY this place is closing"
  key=c["name"] id
  if active~hasIndex(key) then return "BAD_REQUEST a run with this id is in work"
  n=0; do t over waiting; if t["caller"]==c["name"] then n+=1; end
  if n>=c["queue"] then return "BUSY" n "runs of this caller wait already"
  t=.directory~new; t["caller"]=c["name"]; t["limit"]=c["most"]; t["key"]=key; t["host"]=.nil; t["stop"]=.false; t["bell"]=.EventSemaphore~new
  active[key]=t; waiting~append(t); self~place
  return t
::method place private                    /* gives room to those who wait, going round the callers */
  expose waiting running most free hosts maker dir
  do forever
    n=0; do k over running~allIndexes; n+=running[k]; end
    if n>=most then return
    pick=.nil; best=.nil
    do t over waiting
      now=running[t["caller"]]; if now==.nil then now=0
      if now>=t["limit"] then iterate
      if best==.nil then do; pick=t; best=now; end
      else if now<best then do; pick=t; best=now; end      /* the caller with fewest running goes first; then the order of asking */
    end
    if pick==.nil then return
    if free~items>0 then h=free~pull
    else do
      hosts+=1; signal on syntax name none
      h=maker~make("P"hosts, dir"/p"hosts)
      signal off syntax
    end
    waiting~delete(waiting~index(pick)); running[pick["caller"]]=best+1; pick["host"]=h; pick["bell"]~post
  end
none:
  hosts-=1; self~note("no µMI parent could be made:" umiShort(condition("O")~message~string, 200))
  return
::method leaveQueue private               /* .false when its turn has come in the meantime */
  expose waiting active
  use strict arg t
  if t["host"]\==.nil then return .false
  i=waiting~index(t); if i\==.nil then waiting~delete(i)
  active~remove(t["key"]); return .true
::method leave private
  expose running active free served stopping
  use strict arg t, h, spoilt
  running[t["caller"]]=running[t["caller"]]-1; active~remove(t["key"]); served+=1
  if spoilt | stopping then h~stop
  else free~queue(h)
  self~place
::method stopOne private                  /* guarded: finds the run; stop itself does not wait */
  expose active waiting
  use strict arg id, c
  t=active[c["name"] id]
  if t==.nil then return self~answer(id, "NOT_HERE", "no such run in work")
  t["stop"]=.true
  if t["host"]==.nil then do
    i=waiting~index(t); if i\==.nil then waiting~delete(i)
    active~remove(t["key"]); t["bell"]~post
  end
  else t["host"]~stop
  self~note(c["name"] id "stopped by its MI")
  return self~answer(id, "OK", "stopped")
::method can private
  expose config most running waiting maker
  use strict arg id, c
  d=.directory~new; d["id"]=id; d["zones"]=config~zones; if c["relay"]=1 then d["zones"]=(config~zones config~peerZones)~strip; d["most"]=min(most, c["most"])
  n=0; do k over running~allIndexes; n+=running[k]; end
  d["running"]=n; d["waiting"]=waiting~items; d["heap"]=min(c["heap"], config~heap); d["freemb"]=.UmiProfile~available; d["guest"]=maker~guest
  d["libraries"]=config~libraryText
  return .UmiWire~pack("UMICAN01", d)
::method served
  expose served
  return served
::method close                            /* stops every run in work */
  expose active waiting free stopping
  stopping=.true
  do k over active~allIndexes
    t=active[k]; t["stop"]=.true
    if t["host"]\==.nil then t["host"]~stop; else t["bell"]~post
  end
  waiting~empty
  do while free~items>0; free~pull~stop; end

/* between a peer and the MI: passes on, and counts */
::class UmiRelayDesk
::attribute served get unguarded
::method init
  expose back served
  use strict arg back
  served=0
::method call unguarded
  expose back served
  use strict arg record
  served+=1
  return back~call(record)

/* what a running µMI asks goes to the MI that sent the run, and to nobody else; the MI's answer goes back */
::class UmiForward
::attribute umiOps get unguarded
::method init
  expose id umiOps back carry
  use strict arg id, umiOps, back, carry
::method umiService unguarded
  expose id back carry
  use strict arg op, data
  if back==.nil then raise syntax 93.900 array("this way to the starter carries no messages")
  if data~length>carry*1048576 then raise syntax 93.900 array("a message of" data~length "bytes: this place carries" carry "MiB")
  d=.directory~new; d["id"]=id; d["op"]=op; d["data"]=data
  a=back~call(.UmiWire~pack("UMIMSG01", d)); if a==.nil then raise syntax 93.900 array("no answer from the MI")
  if a~left(8)=="UMIBIG01" then raise syntax 93.900 array(a~substr(9))      /* dev7 */
  r=.UmiWire~unpack(a); if r~isA(.string) then raise syntax 93.900 array("the MI's answer is none:" r)
  if r["kind"]\=="UMIREP01" | r["id"]\==id then raise syntax 93.900 array("the MI's answer is for something else")
  if r["status"]\=="OK" then raise syntax 93.900 array(umiShort(r["data"], 200))
  return r["data"]

/* makes the parent object of one µMI: the native ooRexx guest in QEMU, as rexxos_grid_emulator runs it */
::class UmiHostMaker public
::method module_version class
  return "0.1-dev1"
::method module_lastChanged class
  return "2026-12-24"
::method make
  use strict arg name, dir
  h=.UmiNativeHost~new(name, dir, 16, .UmiSilent~new, "rexx"); ignore=h~start
  return h
::method guest
  c=.UmiNativeHost~bankConfig("rexx")
  return c["guestSha"]~left(16) c["accel"]
::method cores
  return .UmiNativeHost~guestSlots["n"]~max(1)
::class UmiSilent                          /* the parent's own lines: a run is noted once, by the starter */
::method log
  return

/* the starter's file: what this place is, who may ask, which libraries it has.
     STARTER name=ed209a-umi zones=UKEU [most=0] [heap=64] [carry=32]
     CALLER name=MI-BENCH zones=UKEU [most=2] [heap=64] [seconds=60] [queue=32] [relay=0]
     PEER name=ed209a-umi zones=UKEU               another starter; its XTP service is in the same line (bin/umi-starter.rex)
     LIBRARY name=umicrypto file=/opt/... sha=<sha256>
   carry (dev7): MiB, the longest message between a µMI and its MI that this place passes on.  16 holds any run and its answer.
   One record at a time costs the starter about 120 MB and 11 times the record.
   most=0: one for each processor.  Any line that is not sound: the starter does not start. */
::class UmiStarterConfig public
::method module_version class
  return "0.1-dev7"
::method module_lastChanged class
  return "2026-12-25"
::attribute name get unguarded
::attribute zones get unguarded
::attribute most get unguarded
::attribute heap get unguarded
::attribute carry get unguarded
::attribute problem get unguarded
::attribute peerZones get unguarded
::method init
  expose name zones most heap carry problem callers libs peerZones
  use strict arg text
  name=""; zones=""; most=0; heap=64; carry=32; problem=""; callers=.directory~new; libs=.directory~new; no=0; peerZones=""
  do l over text~makeArray("0a"x)
    no+=1; l=l~strip; if l=="" | l~left(1)=="#" then iterate
    w=l~word(1); f=self~pairs(l~subword(2), w)
    if f~isA(.string) then do; problem="line" no":" f; return; end
    select
      when w=="STARTER" then do
        if name\=="" then why="a second STARTER"
        else do; name=f["name"]; zones=f["zones"]~translate(" ", ","); most=f["most"]; heap=f["heap"]; carry=f["carry"]; why=""; end
      end
      when w=="CALLER" then do
        why=""; if callers~hasIndex(f["name"]) then why="a second CALLER" f["name"]
        f["zones"]=f["zones"]~translate(" ", ","); callers[f["name"]]=f
      end
      when w=="PEER" then do
        why=""; do z over f["zones"]~makeArray(","); if wordpos(z, peerZones)=0 then peerZones=(peerZones z)~strip; end
      end
      when w=="LIBRARY" then do
        why=""; if libs~hasIndex(f["name"]) then why="a second LIBRARY" f["name"]
        if f["sha"]~length\=64 | f["sha"]~verify("0123456789abcdef")>0 then why="sha is not a SHA-256"
        else if \SysFileExists(f["file"]) then why="no file" f["file"]
        else if umiFileSha(f["file"])\==f["sha"] then why="the file is not its SHA-256"
        libs[f["name"]]=f
      end
      otherwise why="is not STARTER, CALLER, PEER or LIBRARY"
    end
    if why\=="" then do; problem="line" no":" why; return; end
  end
  if name=="" then do; problem="no STARTER line"; return; end
  do k over callers~allIndexes; do z over callers[k]["zones"]~makeArray(" "); if wordpos(z, zones)=0 & \(callers[k]["relay"]=1 & wordpos(z, peerZones)>0) then problem="caller" k "has zone" z", which this place does not serve"; end; end
::method pairs private
  use strict arg text, w
  select
    when w=="STARTER" then do; need="name zones"; may="most:0:0:64 heap:64:16:896 carry:32:16:32"; end
    when w=="CALLER" then do; need="name zones"; may="most:2:1:64 heap:64:16:896 seconds:60:1:3600 queue:32:0:1000 relay:0:0:1"; end
    when w=="PEER" then do; need="name zones"; may=""; end
    when w=="LIBRARY" then do; need="name file sha"; may=""; end
    otherwise return .directory~new
  end
  d=.directory~new
  do p over text~space~makeArray(" ")
    parse var p k "=" v
    if k=="" | v=="" then return "a field is not NAME=VALUE:" umiShort(p, 40)
    if d~hasIndex(k) then return k "is there twice"
    if wordpos(k, need)=0 & (" "may)~pos(" "k":")=0 then return w "has no field" umiShort(k, 40)
    d[k]=v
  end
  do k over need~makeArray(" "); if \d~hasIndex(k) then return w "needs" k; end
  if \umiName(d["name"]) then return "the name is not letters, digits, '.', '_' or '-'"
  do m over may~makeArray(" ")
    parse var m k ":" v ":" low ":" high
    if \d~hasIndex(k) then d[k]=v
    if \umiWhole(d[k], low, high) then return k "is not" low "to" high
  end
  if d~hasIndex("zones") then do z over d["zones"]~makeArray(","); if \umiName(z) then return "a zone is not a name"; end
  return d
::method caller unguarded
  expose callers
  use strict arg n
  return callers[n]
::method library unguarded
  expose libs
  use strict arg n
  return libs[n]
::method libraryText unguarded
  expose libs
  t=""; do n over libs~allIndexes~sort; t=t n libs[n]["sha"]; end
  return t~strip

::routine umiMs
  use strict arg from
  return ((.DateTime~new-from)~totalSeconds*1000)~format(, 0)~strip
::routine umiFileSha
  use strict arg f
  .UmiHost~nativeCrypto
  s=.stream~new(f); ignore=s~open("read"); b=s~charin(1, s~chars); s~close
  return umiSha(b)
::requires "UmiWire.cls"
::requires "UmiRemote.cls"
::requires "UmiNativeHost.cls"
::requires "UmiProvision.cls"
::requires "UmiProfile.cls"
::requires "rxunixsys" library
