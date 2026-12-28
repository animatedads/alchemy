/* S370Lan.cls - an IBM 3172 Interconnect Controller, seen by the program as a LAN Channel Station (LCS), and the private virtual
   network behind it. Architecture: Tom Dyer (a private network device after the IBM 3172, in place of a private instruction).
   Code: Claude (Opus 5.6), 27 December 2026.

     lan 0600-0601 type=3172 connect=vnet:alchemy

   Two units: the even one is read from, the odd one written to. A block is a chain of frames; each begins with the place of the next
   frame in the block (2 bytes), a type (0 command, 1 Ethernet) and the port, and 0000 ends the chain. Commands: 07 STARTUP,
   01 STARTLAN, 04 LANSTAT, 02 STOPLAN, 08 SHUTDOWN; the answer is the command with a return code, and comes by reading.
   The layouts are published in lcs.h of the Linux kernel; no code of it is here. */
::options digits 20
::class S370Lan public subclass S370Device
::constant module_version "0.4-dev15"
::constant module_lastChanged "2026-12-27"
::attribute station get
::method init
  expose station
  use arg options
  self~init:super; station=.S370Station~new; station~setMac(options["mac"])
::method attached                                          /* the odd unit shares the station of the even one; called when both are there */
  expose station
  if x2d(self~number)//2=0 then do; station~reader=self; station~named(self~number,self~machine~cpu~identity); return; end
  other=self~machine~channels~device(d2x(x2d(self~number)-1,4)); if other==.nil then raise syntax 40.900 array("a 3172 needs its even unit before" self~number); if \other~isA(.S370Lan) then raise syntax 40.900 array("not a 3172:" other~number)
  station=other~station
::method execute
  expose station
  use arg cmd,data,count
  even=x2d(self~number)//2=0
  select case cmd
    when 4 then return self~senseNow
    when 228 then return .array~of(12,"FF308808"x,4)                                    /* SENSE ID */
    when 2 then do
      if \even then return self~refuse("80"x); if self~connection==.nil then return self~refuse("40"x)
      b=station~block(count); if b=="" then return "WAIT"; return .array~of(12,b,b~length)
    end
    when 1 then do; if even then return self~refuse("80"x); if self~connection==.nil then return self~refuse("40"x); station~take(data); return .array~of(12,"",count); end
    otherwise return self~ok(count)
  end
::method wake                                              /* something to read: end the READ that waits, if there is one */
  p=self~machine~channels~work[self~number]; if p\==.nil then if p["due"]=999999999999999999 then self~machine~channels~resume(self~number,self~machine~cpu)
::method state; expose station; d=self~state:super; if x2d(self~number)//2=0 then d["station"]=station~state; return d
::method restore; expose station; use arg d; self~restore:super(d); if d["station"]\==.nil then station~restore(d["station"])

/* one LAN adapter with its address, what waits to be read, and its counts */
::class S370Station public
::attribute mac get
::attribute reader
::attribute segment
::attribute up get                                         /* STARTLAN was done */
::method init; expose mac waiting up counts; mac=""; waiting=.queue~new; up=0; self~segment=.nil; self~reader=.nil; counts=.directory~new; do k over .array~of("in","out","dropped","large"); counts[k]=0; end
::method setMac; expose mac; use arg text; if text\==.nil then mac=x2c(text~changestr(":","")~changestr("-","")); if mac\=="" then if mac~length\=6 then raise syntax 40.900 array("not a LAN address:" text)
::method named; expose mac; use arg number,cpuid; if mac=="" then mac="02"x||cpuid~substr(2,3)||x2c(number)         /* locally administered: serial number and unit */
::method state; expose mac waiting up counts; d=.directory~new; d["mac"]=mac; d["waiting"]=waiting; d["up"]=up; d["counts"]=counts; return d
::method restore; expose mac waiting up counts; use arg d; mac=d["mac"]; waiting=d["waiting"]; up=d["up"]; counts=d["counts"]
::method queued; expose waiting; return waiting~items
/* a block from the program */
::method take
  expose counts mac up
  use arg s
  p=1; n=0
  do while p+3<=s~length
    next=s~substr(p,2)~c2d; if next=0 then leave; if next+1<=p+3 | next>s~length then do; counts["dropped"]=counts["dropped"]+1; leave; end
    f=s~substr(p,next+1-p); p=next+1
    if f~subchar(3)=="00"x then do; self~command(f); iterate; end
    if f~subchar(3)\=="01"x | \up | f~length<18 then do; counts["dropped"]=counts["dropped"]+1; iterate; end
    counts["out"]=counts["out"]+1; if self~segment\==.nil then self~segment~send(self,f~substr(5))
  end
  self~tell
::method command private
  expose counts mac up waiting
  use arg f
  c=f~subchar(5)~c2x; f=f~left(max(f~length,20),"00"x); rc="0000"x
  select case c
    when "07" then do; up=0; waiting~empty; end            /* STARTUP: the size of the program's buffer is at 12 */
    when "01","02" then do; if f~subchar(12)\=="00"x then rc="0001"x; else do; up=c="01"; end; end              /* this station has port 0, Ethernet */
    when "04" then f=f~left(22,"00"x)||mac||d2c(counts["out"],4)||d2c(counts["in"],4)||d2c(counts["out"],4)||"0000000000000000"x||d2c(counts["in"],4)||"00000000"x||d2c(counts["dropped"],4)||d2c(counts["large"],4)
    when "08" then up=0
    otherwise rc="0001"x
  end
  waiting~queue(f~substr(3)~overlay(rc,7)~overlay("01"x,9))                            /* 01 is Ethernet */
/* a frame from the network; ours when it is for this address or for all */
::method arrive
  expose mac up waiting counts
  use arg frame
  if \up then return; to=frame~left(6); if to\==mac then if to~subchar(1)~c2d//2=0 then return
  if waiting~items>=256 then do; counts["dropped"]=counts["dropped"]+1; return; end
  counts["in"]=counts["in"]+1; waiting~queue("0100"x||frame); self~tell
::method tell; expose waiting; if waiting~items>0 then if self~reader\==.nil then self~reader~wake
/* what is there to read, as one block of at most so many bytes */
::method block
  expose waiting counts
  use arg most
  o=""
  do while waiting~items>0
    f=waiting~peek; n=o~length+2+f~length; if n+2>most then do; if o\=="" then leave; waiting~pull; counts["large"]=counts["large"]+1; iterate; end
    waiting~pull; o=o||d2c(n,2)||f
  end
  if o=="" then return ""; return o||"0000"x

/* ---- the virtual network ---- vnet:NAME joins the stations of this process; vnet:NAME@PORT also other processes of this computer.
   Nothing leaves the computer: the port is on 127.0.0.1. There is no check of who joins at the port. */
::class S370VnetConnection public subclass S370Connection
::method init
  expose segment gateway
  use arg rest,options
  self~init:super(rest,options); segment=.S370Segment~named(rest); gateway=.nil
  if options["gateway"]\==.nil then do; s=options["serve"]; if s==.nil then s=""; gateway=.S370Gateway~new(options["gateway"],s); segment~join(gateway); end
::method gateway; expose gateway; return gateway           /* the station of S370Gateway.cls, or .nil */
::method attach; expose segment; use arg device; self~attach:super(device); device~attached; if x2d(device~number)//2=0 then segment~join(device~station)
::method poll; expose segment gateway; some=segment~poll; if gateway\==.nil then if gateway~poll then some=.true; return some
::method sockets; expose segment gateway; a=segment~sockets; if gateway\==.nil then a~appendAll(gateway~sockets); return a
::method close; expose segment gateway; if gateway\==.nil then do; gateway~close; segment~leave(gateway); end; do d over self~devices; segment~leave(d~station); end
::class S370Segment public
::attribute members get
::method named class; expose all; use arg name; if \var("all") then all=.directory~new; if all[name]==.nil then all[name]=self~new(name); return all[name]
::method init; expose members name port listener peers tried buffers; use arg name; parse var name name "@" port; members=.array~new; listener=.nil; peers=.array~new; buffers=.array~new; tried=0
::method join                                              /* a member has mac and arrive(frame) */
  expose members
  use arg m
  do o over members; if o~mac==m~mac then raise syntax 40.900 array("two stations have the LAN address" m~mac~c2x); end; members~append(m); m~segment=self
::method leave
  expose members listener peers port
  use arg m; members~removeItem(m); if members~items>0 then return
  do s over peers; s~close; end; peers~empty; if listener\==.nil then do; listener~close; listener=.nil; end
::method send                                              /* from a station of this process to all others */
  expose members
  use arg from,frame
  do m over members~copy; if m\==from then m~arrive(frame); end; self~relay(.nil,frame)
::method relay private; expose peers; use arg not,frame; do s over peers~copy; if s\==not then self~put(s,d2c(frame~length,2)||frame); end
::method put private; use arg s,b; do while b\==""; n=s~send(b); if n<1 then do; self~drop(s); return; end; b=b~substr(n+1); end
::method drop private; expose peers buffers; use arg s; i=peers~index(s); if i==.nil then return; peers~delete(i); buffers~delete(i); s~close
::method sockets; expose listener peers; a=peers~copy; if listener\==.nil then a~append(listener); return a
::method open private                                      /* the first process listens, the others come to it; if it goes, the next one takes over */
  expose port listener peers buffers tried
  if port="" | listener\==.nil | peers~items>0 | time("F")-tried<1000000 then return; tried=time("F")
  s=.Socket~new; if s~connect(.InetAddress~new("127.0.0.1",port))>=0 then do; peers~append(s); buffers~append(""); return; end; s~close
  s=.Socket~new; s~setOption("SO_REUSEADDR",1); if s~bind(.InetAddress~new("127.0.0.1",port))<0 then do; s~close; return; end; s~listen(8); listener=s
::method poll
  expose listener peers buffers members
  self~open; ready=self~sockets; if ready~items=0 then return .false; if ready[1]~select(ready,.array~new,.array~new,0)<1 then return .false
  do x over ready; x=x~string                              /* numbers, or since December 2026 the sockets themselves */
    if listener\==.nil then if x=listener~string then do; n=listener~accept; if n\==.nil then do; peers~append(n); buffers~append(""); end; iterate; end
    do i=peers~items to 1 by -1; if peers[i]~string\=x then iterate
      s=peers[i]; b=s~recv(65000); if b==.nil | b=="" then do; self~drop(s); leave; end
      b=buffers[i]||b
      do while b~length>=2; n=b~left(2)~c2d; if b~length<n+2 then leave; f=b~substr(3,n); b=b~substr(n+3); do m over members~copy; m~arrive(f); end; self~relay(s,f); end
      i2=peers~index(s); if i2\==.nil then buffers[i2]=b
    end
  end
  return .true
::requires "S370Connections.cls"
::requires "S370Gateway.cls"
