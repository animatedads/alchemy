/* S370Offload.cls - an IBM 3172 with Offload: TCP runs on the interconnect controller, not in the guest. The real Model 3 did that too, to spare the
   mainframe the work. Architecture: Tom Dyer (a network after the IBM 3172 in place of a private instruction). Code: Claude (Opus 5.6), 27 December 2026.
   How the requests look is ours: IBM's own protocol for Offload was not published.

     offload 07C0 type=3172-3 connect=services: serve=8080,2121,22000-22200 reach=127.0.0.1:37075

   serve: ports a program of the guest may listen at. They open on 127.0.0.1 of this computer; 8080:18080 opens guest port 8080 here as 18080.
   reach: HOST:PORT a program of the guest may call. Without these two nothing is possible. Names are not looked up, except localhost.

   One request is WRITE with 32 bytes and the data, one answer READ with 32 bytes and the data; numbers have 4 bytes.
     request   0 kind: 01 call, 02 give the answer, 03 it has been taken   4 owner   8 task   12 id   16 function   20 and 24 its two values   28 length
     answer    0 0 or 1 unknown   4 id   8 result   12 length
   The function numbers and values are those the socket libraries of MVS 3.8 use. Nothing waits here: -2 says try again.
   A socket belongs to its owner, an address space; nobody else can use its number. */
::options digits 20
::class S370Offload public subclass S370Device
::constant module_version "0.4-dev11"
::constant module_lastChanged "2026-12-27"
::constant MOST 4064                                       /* bytes with one request or answer */
::attribute counts get
::method init
  expose ports calls sockets answers chosen errors heard counts id reply
  use arg options
  self~init:super; ports=.directory~new; calls=.set~new; sockets=.directory~new; answers=.directory~new; chosen=.directory~new; errors=.directory~new; heard=.directory~new; counts=.directory~new; id=0; reply=""
  s=options["serve"]; if s\==.nil then do x over s~makearray(",")
    parse var x a ":" b; parse var a lo "-" hi; if hi="" then hi=lo; if b="" then b=lo
    if \lo~datatype("W") | \hi~datatype("W") | \b~datatype("W") then raise syntax 40.900 array("serve is PORT, PORT:PORT HERE or FROM-TO, not" x); do p=lo to hi; ports[p+0]=b+p-lo; end; end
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
  expose sockets errors ports calls chosen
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
      p=b~right(2)~c2d; if ports[p]==.nil then return self~wrong(owner,13); if w~socket\==.nil then return self~wrong(owner,22)
      do i over sockets~allIndexes; o=sockets[i]; if o~port\==p | \o~listens then iterate; parse var i old .                  /* a server that has not said anything for 5 seconds is gone */
        if self~silent(old)>5 then self~gone(old); else return self~wrong(owner,48); end
      s=.Socket~new; s~setOption("SO_REUSEADDR",1); if s~bind(.InetAddress~new("127.0.0.1",ports[p]))<0 then do; s~close; return self~wrong(owner,48); end
      w~socket=s; w~port=p; return .array~of(0)
    end
    when 7 then do
      if w~peer\=="" then return self~wrong(owner,56); if \calls~hasItem(a||b~right(2)) then return self~wrong(owner,61)
      s=.Socket~new; h=a~c2x; h=x2d(h~substr(1,2))"."x2d(h~substr(3,2))"."x2d(h~substr(5,2))"."x2d(h~substr(7,2))
      if s~connect(.InetAddress~new(h,b~right(2)~c2d))<0 then do; s~close; return self~wrong(owner,61); end; if w~socket\==.nil then w~socket~close
      w~socket=s; w~peer="0002"x||b~right(2)||a||copies("00"x,8); if w~port=0 then w~port=40000+n//20000; return .array~of(0)
    end
    when 8 then do; if w~socket==.nil then return self~wrong(owner,22); if w~socket~listen(max(1,min(128,b~c2d)))<0 then return self~wrong(owner,22); w~listens=.true; return .array~of(0); end
    when 9 then do
      if \w~listens then return self~wrong(owner,22); if \self~ready(w~socket) then return .array~of(-2); s=w~socket~accept; if s==.nil then return .array~of(-2)
      do n=1 to 1023 while sockets[owner n]\==.nil; end; if n>1023 then do; s~close; return self~wrong(owner,24); end
      q=.S370OffloadSocket~new; q~socket=s; q~port=w~port; q~peer="0002"x||d2c(50000+n,2)||"7F000001"x||copies("00"x,8); sockets[owner n]=q; return .array~of(n,q~peer)
    end
    when 10 then do
      if w~peer=="" then return self~wrong(owner,57); if data=="" then return .array~of(0); s=w~socket; if s~select(.array~new,.array~of(s),.array~new,0)<1 then return .array~of(-2)
      n=s~send(data); if n<0 then return self~wrong(owner,54); return .array~of(n)
    end
    when 11 then do
      if w~peer=="" then return self~wrong(owner,57); if \self~ready(w~socket) then return .array~of(-2)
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
::method wrong private; expose errors; use arg owner,e; errors[owner]=e; return .array~of(-1)
::method ready private; use arg s; return s~select(.array~of(s),.array~new,.array~new,0)>0
::method silent private; expose heard; use arg owner; return (self~machine~cpu~now-heard[owner])/10000000
::method gone private; expose sockets; use arg owner; do i over sockets~allIndexes; if i~word(1)=owner then sockets~remove(i)~close; end
/* select comes in parts: 0 begin, 1 to 3 the sets, 4 look, 5 to 7 the sets again, 8 end. Bit n is in word n%32, counted from the right */
::method select private
  expose sockets chosen
  use arg owner,task,part,high,data
  key=owner task; c=chosen[key]; if part=0 | c==.nil then do; c=.directory~new; chosen[key]=c; end
  select
    when part=0 then return .array~of(0)
    when part<=3 then do; c[part]=data; return .array~of(0); end
    when part=4 then do
      sets=.array~of(.array~new,.array~new,.array~new); of=.array~of(.directory~new,.directory~new,.directory~new); any=.nil; now=.array~of("","","")
      do i=1 to 3; d=c[i]; if d==.nil then iterate; now[i]=copies("00"x,d~length)
        do n over self~bits(d); w=sockets[owner n]; if w==.nil then return self~wrong(owner,38); if w~lost then return self~wrong(owner,54); if w~socket==.nil then iterate; sets[i]~append(w~socket); of[i][w~socket~string]=n; any=w~socket; end; end
      n=0; if any\==.nil then if any~select(sets[1],sets[2],sets[3],0)>0 then do i=1 to 3; do x over sets[i]; if x==.nil then iterate; k=of[i][x~string]; if k==.nil then iterate; now[i]=self~put(now[i],k); n=n+1; end; end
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
  expose sockets ports
  if self~connection==.nil then return
  do w over sockets~allItems; if w~socket\==.nil | \w~listens then iterate; w~listens=.false; if ports[w~port]==.nil then iterate
    s=.Socket~new; s~setOption("SO_REUSEADDR",1); if s~bind(.InetAddress~new("127.0.0.1",ports[w~port]))<0 then do; s~close; iterate; end; s~listen(16); w~socket=s; w~listens=.true; end
::method shut; expose sockets; do w over sockets~allItems; w~close; end; sockets~empty
::method waiting; expose sockets; a=.array~new; do w over sockets~allItems; if w~socket\==.nil then a~append(w~socket); end; return a
::class S370OffloadSocket
::attribute socket
::attribute port
::attribute peer
::attribute listens
::attribute lost
::method init; self~socket=.nil; self~port=0; self~peer=""; self~listens=.false; self~lost=.false
::method close; if self~socket\==.nil then self~socket~close
::class S370ServicesConnection public subclass S370Connection
::method close; do d over self~devices; d~shut; end
::requires "S370Connections.cls"
::requires "socket.cls"
