/* S370Offload.cls - an IBM 3172 with Offload: TCP runs on the interconnect controller, not in the guest. The real Model 3 did that too, to spare the
   mainframe the work. Architecture: Tom Dyer (a network after the IBM 3172 in place of a private instruction). Code: Claude (Opus 5.6), 27 December 2026.
   How the requests look is ours: IBM's own protocol for Offload was not published.

     offload 07C0 type=3172-3 connect=services: serve=8080,2121,22000-22200 reach=127.0.0.1:37075

   serve: ports a program of the guest may listen at. They open on 127.0.0.1 of this computer; 8080:18080 opens guest port 8080 here as 18080.
   reach: HOST:PORT a program of the guest may call. Without these two nothing is possible. Names are not looked up, except localhost.

   share: ports with one door for several machines of this process, 8080 or 8080:HERE. Whoever comes there is given to the machine with the fewest
   connections, of those that run and whose program listens. serve and share can name the same port with different numbers here: then a machine has the common door and one of its own.

   One request is WRITE with 32 bytes and the data, one answer READ with 32 bytes and the data; numbers have 4 bytes.
     request   0 kind: 01 call, 02 give the answer, 03 it has been taken (our handler no longer says so)   4 owner   8 task   12 id   16 function   20 and 24 its two values   28 length
     answer    0 0 or 1 unknown   4 id   8 result   12 length
   The function numbers and values are those the socket libraries of MVS 3.8 use. Nothing waits here: -2 says try again.
   A socket belongs to its owner, an address space; nobody else can use its number. */
::options digits 20
::class S370Offload public subclass S370Device
::constant module_version "0.4-dev25"
::constant module_lastChanged "2027-01-01"
::constant MOST 4064                                       /* bytes with one request or answer */
::attribute counts get
::method init
  expose ports calls sockets answers chosen errors heard counts id reply shares hall turns
  use arg options; shares=.directory~new; hall=.directory~new; turns=.directory~new
  self~init:super; ports=.directory~new; calls=.set~new; sockets=.directory~new; answers=.directory~new; chosen=.directory~new; errors=.directory~new; heard=.directory~new; counts=.directory~new; id=0; reply=""
  s=options["serve"]; if s\==.nil then do x over s~makearray(",")
    parse var x a ":" b; parse var a lo "-" hi; if hi="" then hi=lo; if b="" then b=lo
    if \lo~datatype("W") | \hi~datatype("W") | \b~datatype("W") then raise syntax 40.900 array("serve is PORT, PORT:PORT HERE or FROM-TO, not" x); do p=lo to hi; ports[p]=b+p-lo; end; end
  s=options["share"]; if s\==.nil then do x over s~makearray(","); parse var x a ":" b; if b="" then b=a; if \a~datatype("W") | \b~datatype("W") then raise syntax 40.900 array("share is PORT or PORT:PORT HERE, not" x); shares[a]=b; end
  s=options["reach"]; if s\==.nil then do x over s~makearray(","); parse var x h ":" p; if \p~datatype("W") then raise syntax 40.900 array("reach is ADDRESS:PORT, not" x); calls~put(x2c(self~address(h))||d2c(p,2)); end
::method address private; use arg s; if s="localhost" then s="127.0.0.1"; o=""; do 4; parse var s n "." s; if \n~datatype("W") then raise syntax 40.900 array("not an address" arg(1)); o=o||d2x(n,2); end; return o
::method delay; return 1
::method execute
  expose reply
  use arg cmd,data,count
  if self~connection==.nil then return self~refuse("40"x)
  select case cmd
    when 1 then do; reply=self~request(data); return .array~of(12,"",count); end
    when 2 then return .array~of(12,reply,min(reply~length,count))
    when 4 then return self~senseNow
    when 228 then return .array~of(12,"FF317203"x,4)
    otherwise return self~ok(count)
  end
::method request private
  expose answers id heard counts
  use arg s
  if s~length<32 then return "00000001"x||copies("00"x,28); n=.array~new; do i=5 to 29 by 4; n~append(s~substr(i,4)~c2d); end
  parse value s~subchar(1)~c2d n[1] n[2] n[3] with kind owner task which
  if kind=1 then do
    heard[owner]=self~machine~cpu~now; id=id//4294967295+1; f=n[4]//256; if counts[f]==.nil then counts[f]=1; else counts[f]=counts[f]+1
    a=self~call(owner,task,n[4],s~substr(21,4),s~substr(25,4),s~substr(33,min(n[7],self~MOST))); if a[2]==.nil then a[2]=""
    answers[id]=a; if answers~items>512 then answers~remove(id-512); return self~answer(id,a)
  end
  a=answers[which]; if a==.nil then return "00000001"x||copies("00"x,28); if kind=3 then answers~remove(which); return self~answer(which,a)
::method answer private; use arg id,a; r=a[1]; if r<0 then r=r+4294967296; return "00000000"x||d2c(id,4)||d2c(r,4)||d2c(a[2]~length,4)||copies("00"x,16)||a[2]
/* ---- the functions ---- */
::method call private
  expose sockets errors ports calls chosen shares
  use arg owner,task,f,a,b,data
  high=f%65536; f=f//256; n=a~c2d; k=owner n; if f=6 | f=7 | f=15 then k=owner high; w=sockets[k]
  if wordpos(f,"6 7 8 9 10 11 15 16 19")>0 & w==.nil then return self~wrong(owner,38)                                   /* not a socket */
  if w\==.nil then if w~lost then if wordpos(f,"7 8 9 10 11 15 16 19")>0 then return self~wrong(owner,54)                       /* its connection did not survive a freeze */
  select case f
    when 1 then return .array~of(0)
    when 2,3 then do; e=errors[owner]; if e==.nil then e=0; return .array~of(e); end
    when 4 then do; t=.S370Text~toAscii(data)~strip~lower; if data~left(1)<<"80"x then t=data~strip~lower; if t="localhost" | t~verify("0123456789.")=0 & t~countstr(".")=3 then return .array~of(x2d(self~address(t))); return .array~of(0); end
    when 5 then do
      if a\=="00020001"x then return self~wrong(owner,43); do n=1 to 1023 while sockets[owner n]\==.nil; end; if n>1023 then return self~wrong(owner,24)
      sockets[owner n]=.S370OffloadSocket~new; return .array~of(n)
    end
    when 6 then do
      p=b~right(2)~c2d; if ports[p]==.nil & shares[p]==.nil then return self~wrong(owner,13); if w~port>0 then return self~wrong(owner,22)
      do i over sockets~allIndexes; o=sockets[i]; if o~port\==p | \o~listens then iterate; parse var i old .                  /* a server that has not said anything for 5 seconds is gone */
        if self~silent(old)>5 then self~gone(old); else return self~wrong(owner,48); end
      if \self~open(w,p) then return self~wrong(owner,48); return .array~of(0)
    end
    when 7 then do
      if w~peer\=="" then return self~wrong(owner,56); if \calls~hasItem(a||b~right(2)) then return self~wrong(owner,61)
      s=.Socket~new; h=a~c2x; h=x2d(h~substr(1,2))"."x2d(h~substr(3,2))"."x2d(h~substr(5,2))"."x2d(h~substr(7,2))
      if s~connect(.InetAddress~new(h,b~right(2)~c2d))<0 then do; s~close; return self~wrong(owner,61); end; if w~socket\==.nil then w~socket~close
      w~socket=s; w~peer="0002"x||b~right(2)||a||copies("00"x,8); if w~port=0 then w~port=40000+n//20000; w~heard(self~machine~cpu~now,.false); return .array~of(0)
    end
    when 8 then do; if w~port=0 | w~peer\=="" then return self~wrong(owner,22); if w~socket\==.nil then if w~socket~listen(max(1,min(128,b~c2d)))<0 then return self~wrong(owner,22); if \w~listens then w~since=self~machine~cpu~now; w~listens=.true; return .array~of(0); end
    when 9 then do
      if \w~listens then return self~wrong(owner,22); self~doors; s=.nil; if w~socket\==.nil then if self~ready(w~socket) then s=w~socket~accept; if s==.nil then s=self~fromHall(w~port); if s==.nil then return .array~of(-2)
      do n=1 to 1023 while sockets[owner n]\==.nil; end; if n>1023 then do; s~close; return self~wrong(owner,24); end
      q=.S370OffloadSocket~new; q~socket=s; q~port=w~port; q~peer="0002"x||d2c(50000+n,2)||"7F000001"x||copies("00"x,8); q~heard(self~machine~cpu~now,.false); sockets[owner n]=q; return .array~of(n,q~peer)
    end
    when 10 then do
      if w~peer=="" then return self~wrong(owner,57); if data=="" then return .array~of(0); if self~others(owner,task,w) then return .array~of(-2)
      w~heard(self~machine~cpu~now,.false); s=w~socket; if s~select(.array~new,.array~of(s),.array~new,0)<1 then do; w~waits=.true; return .array~of(-2); end
      n=s~send(data); if n<0 then return self~wrong(owner,54); return .array~of(n)
    end
    when 11 then do
      if w~peer=="" then return self~wrong(owner,57); w~heard(self~machine~cpu~now,.false); if \self~ready(w~socket) then do; w~waits=.true; return .array~of(-2); end
      x=w~socket~recv(max(1,min(b~c2d,self~MOST))); if x==.nil then return self~wrong(owner,54); return .array~of(x~length,x)
    end
    when 12 then do; if w==.nil then return self~wrong(owner,38); w~close; sockets~remove(k); return .array~of(0); end
    when 14 then return .array~of(0,.S370Text~toEbcdic("OOREXX370")||"00"x)
    when 15 then return .array~of(0)
    when 16 then return .array~of(0,"0002"x||d2c(w~port,2)||"7F000001"x||copies("00"x,8))
    when 17 then return self~select(owner,task,n,high,data)
    when 18 then return .array~of(0,"00"x)
    when 19 then do; if w~peer=="" then return self~wrong(owner,57); return .array~of(0,w~peer); end
    otherwise return self~wrong(owner,45)
  end
/* MVS has one processor, and the first task in its queue keeps it until it waits. A real network makes a sender wait now and then; here nothing ever does, so
   a server with several workers served one client again and again while the page of another stood still for half a minute. So a send is told to try again, which
   costs its task a tenth of a second, when another connection of the same program has been without a call for as long and is not waiting for its client.
   Only after 25 sends of the task since the last time: counted in work, not in time, so it always gets on, however late it wakes up (with a limit in time two
   workers told each other to wait for ever). One that stays silent after 20 times is waiting for something else */
::constant TURN 25
::constant PATIENCE 1000000                                /* tenths of a microsecond of this machine */
::method others private
  expose sockets turns
  use arg owner,task,mine
  key=owner task; n=turns[key]; if n==.nil then n=0; n=n+1; turns[key]=n; if n<=self~TURN then return .false
  now=self~machine~cpu~now
  do k over sockets~allIndexes; w=sockets[k]; if w==mine then iterate; if w~peer=="" | w~waits | w~lost | w~asked>=20 then iterate; if now-w~last<self~PATIENCE then iterate; if k~word(1)\=owner then iterate
    w~asked=w~asked+1; turns[key]=0; mine~heard(now,.false); n=self~counts["gave way"]; if n==.nil then n=0; self~counts["gave way"]=n+1; return .true; end
  return .false
/* a port of this machine: a listener of its own, a place at the common door, or both */
::method open private
  expose ports shares
  use arg w,p
  if ports[p]\==.nil then do; s=.Socket~new; s~setOption("SO_REUSEADDR",1); if s~bind(.InetAddress~new("127.0.0.1",ports[p]))<0 then do; s~close; return .false; end; w~socket=s; end
  if shares[p]\==.nil then if \.S370Door~at(shares[p])~join(self,p) then do; w~close; w~socket=.nil; return .false; end
  w~port=p; return .true
::method doors private; expose shares; do p over shares~allIndexes; .S370Door~at(shares[p])~poll; end
::method hall; expose hall; use arg p; if hall[p]==.nil then hall[p]=.queue~new; return hall[p]
::method fromHall private; expose shares; use arg p; if shares[p]==.nil then return .nil; return self~hall(p)~pull
::method busy; expose sockets; use arg p; n=self~hall(p)~items; do w over sockets~allItems; if w~port=p then if w~peer\=="" then n=n+1; else if w~listens then if self~machine~cpu~now-w~since<200000000 then n=n+1000; end; return n                /* connections it has, and those that wait in its hall. A server that has listened for less than 20 seconds is the last choice: it may not have its files yet */
::method takes                                             /* may somebody be sent here: the machine runs, and a program listens that has spoken lately */
  expose sockets
  use arg p
  m=self~machine; if m==.nil then return .false; c=m~cpu~member; if c\==.nil then if c~stopped\=="" | c~fenced then return .false
  do k over sockets~allIndexes; w=sockets[k]; if w~port=p & w~listens then if self~silent(k~word(1))<=5 then return .true; end; return .false
::method wrong private; expose errors; use arg owner,e; errors[owner]=e; return .array~of(-1)
::method ready private; use arg s; return s~select(.array~of(s),.array~new,.array~new,0)>0
::method silent private; expose heard; use arg owner; if heard[owner]==.nil then return 999999; return (self~machine~cpu~now-heard[owner])/10000000
::method gone private; expose sockets; use arg owner; do i over sockets~allIndexes; if i~word(1)=owner then sockets~remove(i)~close; end
/* select comes in parts: 0 begin, 1 to 3 the sets, 4 look, 5 to 7 the sets again, 8 end. Bit n is in word n%32, counted from the right */
::method select private
  expose sockets chosen shares
  use arg owner,task,part,high,data
  key=owner task; c=chosen[key]; if part=0 | c==.nil then do; c=.directory~new; chosen[key]=c; end
  select
    when part=0 then return .array~of(0)
    when part<=3 then do; c[part]=data; return .array~of(0); end
    when part=4 then do
      sets=.array~of(.array~new,.array~new,.array~new); of=.array~of(.directory~new,.directory~new,.directory~new); any=.nil; now=.array~of("","",""); waits=.directory~new
      do i=1 to 3; d=c[i]; if d==.nil then iterate; now[i]=copies("00"x,d~length)
        do n over self~bits(d); w=sockets[owner n]; if w==.nil then return self~wrong(owner,38); if w~lost then return self~wrong(owner,54); if i=1 & w~listens then do; self~doors; if shares[w~port]\==.nil then if self~hall(w~port)~items>0 then waits[n]=1; end; if w~socket==.nil then iterate; sets[i]~append(w~socket); of[i][w~socket~string]=n; any=w~socket; end; end
      n=0; if any\==.nil then if any~select(sets[1],sets[2],sets[3],0)>0 then do i=1 to 3; do x over sets[i]; if x==.nil then iterate; k=of[i][x~string]; if k==.nil then iterate; now[i]=self~put(now[i],k); n=n+1; waits~remove(k); end; end
      do k over waits~allIndexes; now[1]=self~put(now[1],k); n=n+1; end
      do i=1 to 3; if c[i]==.nil then iterate; do k over self~bits(c[i]); w=sockets[owner k]; if w\==.nil then w~heard(self~machine~cpu~now,n=0); end; end         /* whoever asks about it is not forgotten */
      c["found"]=now; if n=0 then return .array~of(-2); return .array~of(n)
    end
    when part<=7 then do; if c["found"]==.nil then return .array~of(0,""); return .array~of(0,c["found"][part-4]); end
    otherwise chosen~remove(key); return .array~of(0)
  end
::method bits private; use arg s; a=.array~new; do i=1 to s~length by 4; b=s~substr(i,4)~c2x~x2b~reverse; p=b~pos("1"); do while p>0; a~append(i%4*32+p-1); p=b~pos("1",p+1); end; end; return a
::method put private; use arg s,n; i=n%32*4+4-(n//32)%8; if i>s~length then return s; return s~overlay(bitor(s~subchar(i),d2c(2**(n//8))),i)
/* A freeze keeps the numbers. A server that listened listens again after it; a connection is lost, and its program is told so */
::method state
  expose sockets
  d=self~state:super; a=.array~new; do k over sockets~allIndexes~sort; w=sockets[k]; a~append(k w~port w~listens (w~peer\=="")); end; d["sockets"]=a; return d
::method restore
  expose sockets
  use arg d; self~restore:super(d); self~shut; if d["sockets"]==.nil then return
  do x over d["sockets"]; parse var x owner n port listens talks .; w=.S370OffloadSocket~new; w~port=port; w~lost=talks; w~listens=listens; sockets[owner n]=w; end
::method settled                                           /* now it is known what is connected */
  expose sockets ports shares
  if self~connection==.nil then return
  do w over sockets~allItems; if w~socket\==.nil | \w~listens then iterate; w~listens=.false; if ports[w~port]==.nil & shares[w~port]==.nil then iterate; if \self~open(w,w~port) then iterate; if w~socket\==.nil then w~socket~listen(16); w~listens=.true; end
::method shut; expose sockets hall shares; do w over sockets~allItems; w~close; end; sockets~empty; do p over shares~allIndexes; .S370Door~at(shares[p])~leave(self); end; do q over hall~allItems; do s over q; s~close; end; q~empty; end
::method waiting; expose sockets; a=.array~new; do w over sockets~allItems; if w~socket\==.nil then a~append(w~socket); end; return a
::class S370OffloadSocket
::attribute socket
::attribute port
::attribute peer
::attribute listens
::attribute lost
::attribute since                                          /* when it began to listen */
::attribute last                                           /* when its program last said something about it */
::attribute waits                                          /* the last answer was: try again */
::attribute asked                                          /* how often somebody gave way to it since then */
::method heard; use arg now,w; self~last=now; self~waits=w; self~asked=0
::method init; self~socket=.nil; self~port=0; self~peer=""; self~listens=.false; self~lost=.false; self~since=-999999999; self~last=0; self~waits=.true; self~asked=0
::method close; if self~socket\==.nil then self~socket~close
::class S370ServicesConnection public subclass S370Connection
::method close; do d over self~devices; d~shut; end
::method hangUp; do d over self~devices; d~shut; end       /* no power: whoever was connected is cut off */
/* One port of this computer in front of several machines, as the Sysplex Distributor of IBM is one address in front of several systems. A connection that its machine
   has not taken when it dies goes to another one; one that it has taken dies with it. If nobody listens, whoever comes waits, 30 seconds at most */
::class S370Door public
::attribute counts get                                     /* how many were sent to which machine: its place in the order of joining */
::method at class; expose all; use arg here; if \var("all") then all=.directory~new; if all[here]==.nil then all[here]=self~new(here); return all[here]
::method init; expose here listener members ports turn waiting counts; use arg here; listener=.nil; members=.array~new; ports=.array~new; turn=0; waiting=.array~new; counts=.array~new
::method join
  expose here listener members ports counts
  use arg who,port
  if listener==.nil then do; s=.Socket~new; s~setOption("SO_REUSEADDR",1); if s~bind(.InetAddress~new("127.0.0.1",here))<0 then do; s~close; return .false; end; s~listen(64); listener=s; end
  i=members~index(who); if i==.nil then do; members~append(who); ports~append(port); counts~append(0); end; else ports[i]=port; return .true
::method leave
  expose listener members ports waiting
  use arg who; i=members~index(who); if i==.nil then return
  q=who~hall(ports[i]); do while q~items>0; waiting~append(.array~of(q~pull,time("F"))); end; ports[i]=0
  do p over ports; if p\=0 then return; end; do x over waiting; x[1]~close; end; waiting~empty; if listener\==.nil then listener~close; listener=.nil
::method poll
  expose listener members ports turn waiting counts
  if listener==.nil then return
  do i=1 to members~items; if ports[i]=0 then iterate; if members[i]~takes(ports[i]) then iterate; q=members[i]~hall(ports[i]); do while q~items>0; waiting~append(.array~of(q~pull,time("F"))); end; end
  do while listener~select(.array~of(listener),.array~new,.array~new,0)>0; s=listener~accept; if s==.nil then leave; waiting~append(.array~of(s,time("F"))); end
  do while waiting~items>0
    x=waiting[1]; to=0; least=0; do n=1 to members~items; i=(turn+n-1)//members~items+1; if ports[i]=0 then iterate; if \members[i]~takes(ports[i]) then iterate; k=members[i]~busy(ports[i]); if to=0 | k<least then do; to=i; least=k; end; end
    if to=0 then do; if time("F")-x[2]<30000000 then return; x[1]~close; waiting~delete(1); iterate; end
    turn=to; counts[to]=counts[to]+1; members[to]~hall(ports[to])~queue(x[1]); waiting~delete(1)
  end
::requires "S370Connections.cls"
::requires "socket.cls"
