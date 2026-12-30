/* UmiFabric.cls -- the starter's records over Queue Fabric: one link for each caller of a starter, each link with its own key.
 * rexxos_umi_starter v0.1-dev1.  Architecture: Tom Dyer (processes are wired through Queue Fabric).
 * Queue Fabric: ChatGPT.  The two ends of a link: CmWire of Cornerman (CornermanWire.cls; Claude (Opus 5.6), Cornerman chat),
 * used and not changed.  This file: Claude (Opus 5.6), grid chat, 24 Dec 2026.
 *
 *   MI side:  UmiFabricPlace~new(me, placeName, key, listen, to)   a carrier for UmiPlaces: ask(record, seconds)
 *   MU side:  UmiFabricDoor~new(starter, caller, key, listen, to)  hands what this caller sends to the starter
 *
 * dev4: to another node the same records go over XTP (UmiXtp.cls); listen and to are left out then.  dev5: from an MI too.
 *
 * Who a caller is follows from the link its record came over, never from the record.
 *
 * On the link a record travels in parts of 1 MiB (over TCP Queue Fabric writes each byte as 16; UmiXtp.cls since dev7 does not), each with a head of 32 characters:
 *   8 kind (ASK, ANSWER, PING, GONE, WORK, CALL, REPLY)   16 number of the question   4 part   4 parts
 * While a question is out, the MI's side asks every 5 seconds whether it is still in work.  GONE (the starter was started
 * again), or 20 seconds with nothing at all from the other end, ends the wait: the run may go to another place at once.
 * CALL is a message of the running µMI to its MI, REPLY the MI's answer; their first 8 characters count them.
 */
::class UmiLinkEnd                         /* what both sides do: parts out, parts in */
::constant PART 1048576
::constant PARTS_MOST 35
::method module_version class
  return "0.1-dev7"
::method module_lastChanged class
  return "2026-12-30"
::attribute wire get unguarded
::method carry unguarded                   /* dev7: the longest record taken from the other end, in MiB; a longer one is refused at its first part */
  expose parts
  use strict arg mib
  parts=mib+1
::method init
  expose wire halves parts
  use strict arg me, peer, key, listen="", to=""
  halves=.directory~new; parts=self~PARTS_MOST
  if listen=="" then wire=.UmiXtpLink~new(me, peer, key, self)      /* dev4: another node, over XTP; key is what opens a session, or .nil */
  else wire=.context~package~loadPackage("CornermanWire.cls")~findClass("CmWire")~new(me, peer, key, listen, to, self)      /* dev6: loaded only for a TCP link */
::method open
  expose wire
  if \wire~open then raise syntax 93.900 array("µMI link:" wire~lastError)
::method close unguarded
  expose wire
  wire~stop
::method tell unguarded                    /* one record, in parts */
  expose wire
  use strict arg kind, number, record=""
  n=max(1, (record~length+self~PART-1)%self~PART)
  do i=1 to n
    if \wire~post(kind~left(8)number || i~right(4, "0") || n~right(4, "0") || record~substr((i-1)*self~PART+1, min(self~PART, record~length-(i-1)*self~PART))) then return .false
  end
  return .true
/* called by the link's one receiving activity */
::method arrived unguarded
  expose parts
  use strict arg o
  if \o~isA(.string) then return
  if o~length<32 then return
  parse var o kind 9 number 25 i 29 n 33 .
  kind=kind~strip
  if number~verify("0123456789abcdef")>0 | \umiWhole(i~strip("L", "0"), 1, self~PARTS_MOST) | \umiWhole(n~strip("L", "0"), 1, self~PARTS_MOST) then return
  if n>parts then do; if i=1 then self~tooLong(kind, number, o~substr(33, 8), "a record of more than" parts-1 "MiB: this place carries no longer one"); return; end
  body=self~whole(kind number, i+0, n+0, o~substr(33))
  if body\==.nil then self~got(kind, number, body)
::method whole private                     /* parts come in order: a part out of order drops the record */
  expose halves
  use strict arg key, i, n, part
  if n=1 then return part
  if i=1 then do
    if halves~items>=8 then halves~empty   /* what was never finished */
    h=.directory~new; h["n"]=n; h["i"]=0; h["b"]=.mutableBuffer~new; halves[key]=h
  end
  else h=halves[key]
  if h==.nil then return .nil
  if h["n"]\=n | h["i"]+1\=i then do; halves~remove(key); return .nil; end
  h["i"]=i; h["b"]~append(part)
  if i<n then return .nil
  halves~remove(key)
  return h["b"]~string

::class UmiFabricPlace public subclass UmiLinkEnd
::constant PING_EVERY 5
::constant SILENT 20
::method init
  expose out count mark heard
  use strict arg me, place, key, listen="", to=""
  out=.directory~new; count=0; heard=.DateTime~new
  mark=""; do 4; mark=mark||random(0, 65535)~d2x(4); end; mark=mark~lower~left(8)
  self~init:super(me, place, key, listen, to)
::method ask unguarded
  expose out
  use strict arg record, seconds, desk=.nil
  q=self~question; q["desk"]=desk
  if \self~tell("ASK", q["number"], record) then do; self~done(q); return .nil; end
  q["until"]=.DateTime~new~addSeconds(seconds); q["heard"]=.DateTime~new
  do while q["answer"]==.nil & \q["lost"]
    left=(q["until"]-.DateTime~new)~totalSeconds
    if left<=0 then leave
    ignore=q["bell"]~wait(min(left, self~PING_EVERY))
    if q["answer"]\==.nil | q["lost"] then leave
    if (.DateTime~new-self~lastHeard(q))~totalSeconds>self~SILENT then leave
    self~tell("PING", q["number"])
  end
  self~done(q)
  return q["answer"]
::method why unguarded                     /* what the way there says, for the log and the MI */
  return self~wire~lastError~string~left(160)~strip
::method question private
  expose out count mark
  count+=1
  q=.directory~new; q["number"]=mark||count~d2x(8)~lower; q["answer"]=.nil; q["lost"]=.false; q["bell"]=.EventSemaphore~new
  out[q["number"]]=q
  return q
::method done private
  expose out
  use strict arg q
  out~remove(q["number"])
::method lastHeard private unguarded
  expose heard
  use strict arg q
  if heard>q["heard"] then return heard
  return q["heard"]
::method arrived unguarded                 /* any part at all shows that the other end lives */
  expose heard
  use strict arg o
  heard=.DateTime~new
  self~arrived:super(o)
::method got
  expose out
  use strict arg kind, number, body
  q=out[number]; if q==.nil then return
  select case kind
    when "ANSWER" then q["answer"]=body
    when "GONE" then q["lost"]=.true
    when "CALL" then do; if q["desk"]\==.nil & body~length>8 then self~start("serve", q, number, body); return; end
    otherwise return
  end
  q["bell"]~post
::method tooLong                            /* a message on its way to the MI: the µMI's job gets it as an error */
  use strict arg kind, number, count, why
  if kind=="CALL" then self~tell("REPLY", number, count"UMIBIG01"why)
::method serve unguarded                    /* the time the MI takes is not the run's */
  use strict arg q, number, body
  t0=.DateTime~new
  a=q["desk"]~call(body~substr(9))
  q["until"]=q["until"]~addSeconds((.DateTime~new-t0)~totalSeconds)
  self~tell("REPLY", number, body~left(8)a)
::method notSent                           /* the other end is not there */
  expose out
  use strict arg o, why
  if o~left(8)\="ASK" then return
  q=out[o~substr(9, 16)]; if q==.nil then return
  q["lost"]=.true; q["bell"]~post

::class UmiFabricDoor public subclass UmiLinkEnd
::constant SILENT 30
::method init
  expose starter caller work
  use strict arg starter, caller, key, listen="", to=""
  work=.directory~new
  self~init:super(starter~name, caller, key, listen, to)
::method got unguarded
  use strict arg kind, number, body
  select case kind
    when "ASK" then do; b=self~began(number); if b\==.nil then self~start("serve", number, body, b); end
    when "PING" then do; b=self~inWork(number); if b\==.nil then do; b~heard=.DateTime~new; self~tell("WORK", number); end; else self~tell("GONE", number); end
    when "REPLY" then do; b=self~inWork(number); if b\==.nil then b~arrived(body); end
    otherwise nop
  end
::method tooLong unguarded
  use strict arg kind, number, count, why
  if kind=="REPLY" then do; b=self~inWork(number); if b\==.nil then b~arrived(count"UMIBIG01"why); end
::method began private
  expose work
  use strict arg number
  if work~hasIndex(number) then return .nil
  work[number]=.UmiWayBack~new(self, number); return work[number]
::method inWork private
  expose work
  use strict arg number
  return work[number]
::method serve unguarded
  expose starter caller
  use strict arg number, body, back
  signal on any name odd
  a=starter~ask(body, caller, back)
  self~tell("ANSWER", number, a); self~ended(number)
  return
odd:
  starter~note(caller "a question failed:" condition("O")~message~string~left(200)); self~ended(number)
::method ended private
  expose work
  use strict arg number
  work~remove(number)
::method notSent unguarded                 /* the MI is away; it asks again when it is back */
  use strict arg o, why

/* from the starter to the MI while its run is in work: one message at a time.  .nil when the MI is not there any more. */
::class UmiWayBack
::attribute heard unguarded
::method init
  expose door number count bell answer
  use strict arg door, number
  count=0; bell=.EventSemaphore~new; answer=.nil; self~heard=.DateTime~new
::method call unguarded
  expose door number count bell answer
  use strict arg record
  count+=1; answer=.nil; bell~reset
  if \door~tell("CALL", number, count~right(8, "0")record) then return .nil
  do while answer==.nil
    ignore=bell~wait(2)
    if answer\==.nil then leave
    if (.DateTime~new-self~heard)~totalSeconds>door~SILENT then return .nil
  end
  return answer
::method arrived unguarded
  expose count bell answer
  use strict arg body
  self~heard=.DateTime~new
  if body~left(8)\==count~right(8, "0") then return
  answer=body~substr(9); bell~post

/* a link's key: a file of 64 hex digits that nobody but its owner may read */
::routine umiLinkKey public
  use strict arg file
  if \SysFileExists(file) then raise syntax 93.900 array("µMI link: no key file" file)
  ignore=SysFileTree(file, "t.", "F")
  if t.0=1 then if t.1~word(4)~length=10 & t.1~word(4)~right(6)\=="------" then
    raise syntax 93.900 array("µMI link: the key file" file "may be read by others:" t.1~word(4))
  s=.stream~new(file); ignore=s~open("read"); k=s~linein; s~close
  k=k~strip
  if k~length\=64 | k~verify("0123456789abcdef")>0 then raise syntax 93.900 array("µMI link: the key file" file "does not hold 64 lower-case hex digits")
  return k
::routine umiPort public                   /* IP:PORT */
  use strict arg t
  parse var t a "." b "." c "." d ":" p
  return umiWhole(a, 0, 255) & umiWhole(b, 0, 255) & umiWhole(c, 0, 255) & umiWhole(d, 0, 255) & umiWhole(p, 1, 65535)
/* xtp=PEER/SERVICE, both names as xtpd takes them */
::routine umiXtpName public
  use strict arg t
  return t\=="" & t~length<=128 & t~verify("abcdefghijklmnopqrstuvwxyz0123456789.-_")=0
/* the places of an MI from its file, their links open:
     PLACE name=ed209a-umi zones=UKEU,TEST me=MI-BENCH listen=IP:PORT to=IP:PORT key=FILE */
::routine umiPlacesFrom public
  use strict arg text
  places=.UmiPlaces~new; no=0
  do l over text~makeArray("0a"x)
    no+=1; l=l~strip; if l=="" | l~left(1)=="#" then iterate
    xtp=l~pos(" xtp=")>0                   /* dev5: over XTP, on the MI's own wire; the other form is the TCP link of dev1, for tests */
    if xtp then f=umiFields(l~subword(2), "name zones me xtp mac nic key"); else f=umiFields(l~subword(2), "name zones me listen to key")
    if l~word(1)\=="PLACE" then f="is not PLACE"
    if f~isA(.string) then raise syntax 93.900 array("µMI places, line" no":" f)
    c=umiPlaceOf(f); c~open
    places~add(f["name"], f["zones"]~translate(" ", ","), c)
  end
  return places
::routine umiPlaceOf public                /* dev5: the carrier of one PLACE line, not yet open */
  use strict arg f
  if \f~hasIndex("xtp") then return .UmiFabricPlace~new(f["me"], f["name"], umiLinkKey(f["key"]), f["listen"], f["to"])
  if \umiXtpName(f["xtp"]) then raise syntax 93.900 array("µMI places: xtp is not the name of a service")
  /* loaded here: only an MI that uses it needs the XTP library */
  return .UmiFabricPlace~new(f["me"], f["name"], .context~package~loadPackage("UmiXtpMi.cls")~findClass("UmiWireOpener")~new(f["xtp"], f["mac"], f["nic"], f["key"]))
::routine umiFields public                 /* NAME=VALUE fields, exactly these: a directory, or what is wrong */
  use strict arg text, names
  d=.directory~new
  do p over text~space~makeArray(" ")
    parse var p k "=" v
    if k=="" | v=="" then return "a field is not NAME=VALUE"
    if wordpos(k, names)=0 then return "no field" umiShort(k, 40) "here"
    if d~hasIndex(k) then return k "is there twice"
    d[k]=v
  end
  do k over names~makeArray(" ")
    if \d~hasIndex(k) then return k "is missing"
    if (k=="listen" | k=="to") & \umiPort(d[k]) then return k "is not IP:PORT"
    if wordpos(k, "name me caller")>0 & \umiName(d[k]) then return k "is not letters, digits, '.', '_' or '-'"
  end
  return d

::requires "UmiWire.cls"
::requires "UmiRemote.cls"
::requires "UmiXtp.cls"
