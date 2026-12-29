/* S370Gateway.cls - a station on the private network that stands for this computer: it answers ARP and ping, and gives chosen TCP ports to
   services of this computer. Architecture: Tom Dyer (a private network, no way out unless it is named). Code: Claude (Opus 5.6), 27 December 2026.

     lan 0600-0601 type=3172 connect=vnet:mq gateway=10.43.61.1 serve=37075:127.0.0.1:37075

   serve: PORT:HOST:PORT, more of them with commas. Any other port is refused with a reset. Nothing is looked up and nothing else goes out.
   TCP here is a server only. RFC 791, 792, 793 and 826 say what the packets look like. */
::options digits 20
::class S370Gateway public
::constant module_version "0.4-dev20"
::constant module_lastChanged "2026-12-28"
::constant SIZE 1460                                       /* bytes in a segment */
::constant ROOM 32768                                      /* the window that is offered: a service here takes everything at once */
::attribute mac get
::attribute segment
::attribute counts get
::attribute patience                                       /* microseconds until something is sent again; ten times, then the connection is given up */
::method init
  expose ip mac ports ways counts id
  use arg address,serve=""
  ip=self~class~address(address); mac="02"x||"61"x||ip; ports=.directory~new; ways=.directory~new; counts=.directory~new; id=0; self~patience=2000000; self~segment=.nil
  do k over .array~of("frames","wrong","connections","refused","in","out","again","given up"); counts[k]=0; end
  do x over serve~makearray(","); parse var x p ":" h ":" q; if \p~datatype("W") | \q~datatype("W") | h="" then raise syntax 40.900 array("serve is PORT:HOST:PORT, not" x); ports[p]=.array~of(h,q); end
::method address class; use arg s; o=""; do 4; parse var s n "." s; if \n~datatype("W") then raise syntax 40.900 array("not an address" arg(1)); o=o||d2c(n,1); end; return o
::method sum class                                         /* the ones complement sum; 0 is right for a packet that has its checksum in it */
  use arg s
  if s~length//2 then s=s||"00"x; n=0; do i=1 to s~length by 6; n=n+s~substr(i,6,"00"x)~c2d; end; return n//65535       /* six, so that the sum stays exact */
::method check class; use arg s; return d2c(65535-self~sum(s),2)
/* ---- from the network ---- */
::method arrive
  expose ip mac counts
  use arg f
  to=f~left(6); if to\==mac & to\=="FFFFFFFFFFFF"x then return; counts["frames"]=counts["frames"]+1
  if f~substr(13,2)=="0806"x then do
    if f~substr(15,8)=="0001080006040001"x & f~substr(39,4)==ip then self~out(f~substr(7,6),"0806"x,"0001080006040002"x||mac||ip||f~substr(23,10)||copies("00"x,18)); return; end
  if f~substr(13,2)\=="0800"x | f~length<34 then return
  p=f~substr(15); if p~subchar(1)\=="45"x | p~substr(17,4)\==ip then return
  n=p~substr(3,2)~c2d; if n<20 | n>p~length | bitand(p~substr(7,2),"3FFF"x)\=="0000"x then return; p=p~left(n)
  if self~class~sum(p~left(20))\=0 then do; counts["wrong"]=counts["wrong"]+1; return; end
  d=p~substr(21); from=p~substr(13,4)
  if p~subchar(10)=="01"x then do
    if d~subchar(1)=="08"x & self~class~sum(d)=0 then do; d="0000"x||"0000"x||d~substr(5); self~packet(f~substr(7,6),from,"01"x,d~overlay(self~class~check(d),3)); end; return; end
  if p~subchar(10)\=="06"x | d~length<20 then return
  if self~class~sum(from||ip||"0006"x||d2c(d~length,2)||d)\=0 then do; counts["wrong"]=counts["wrong"]+1; return; end
  self~tcp(f~substr(7,6),from,d)
::method tcp private
  expose ports ways counts
  use arg hw,from,d
  key=from||d~left(4); flags=d~subchar(14)~c2d; seq=d~substr(5,4)~c2d; w=ways[key]; syn=flags%2//2; rst=flags%4//2; ack=flags%16//2
  if rst then do; if w\==.nil then self~end(key); return; end
  if syn then do
    if w\==.nil then do; if w~next=(seq+1)//4294967296 then do; self~send(w,"12"x,"",w~start); return; end; self~end(key); end
    port=ports[d~substr(3,2)~c2d]; s=.nil; if port\==.nil then do; s=.Socket~new; if s~connect(.InetAddress~new(port[1],port[2]))<0 then do; s~close; s=.nil; end; end
    if s==.nil then do; counts["refused"]=counts["refused"]+1; self~segmentTo(hw,from,d~substr(3,2),d~left(2),0,(seq+1)//4294967296,"14"x,0,""); return; end
    w=.S370Way~new(hw,from,d~left(2),d~substr(3,2),s,(seq+1)//4294967296,time("F")//4294967296); ways[key]=w; counts["connections"]=counts["connections"]+1
    self~send(w,"12"x,"",w~start); return
  end
  if w==.nil then do; if ack then self~segmentTo(hw,from,d~substr(3,2),d~left(2),d~substr(9,4)~c2d,0,"04"x,0,""); return; end
  if ack then do; w~acknowledged(d~substr(9,4)~c2d,d~substr(15,2)~c2d); if w~over then do; self~end(key); return; end; end
  b=d~substr((d~subchar(13)~c2d%16)*4+1); fin=flags//2; if b=="" & \fin then return
  old=(w~next-seq+4294967296)//4294967296; if old>b~length then do; self~send(w,"10"x,""); return; end                                /* a gap, or all of it old */
  b=b~substr(old+1); if b\=="" then do; counts["in"]=counts["in"]+b~length; w~next=(w~next+b~length)//4294967296; if \w~give(b) then do; self~reset(key); return; end; end
  if fin & \w~hisEnd then do; w~hisEnd=.true; w~next=(w~next+1)//4294967296; w~noMore; end
  self~send(w,"10"x,"")
/* ---- called between stretches of work: what the services have to say, and what has not been acknowledged ---- */
::method poll
  expose ways counts
  if ways~items=0 then return .false; some=.false; ask=.array~new; of=.directory~new
  do key over ways~allIndexes; w=ways[key]; if w==.nil then iterate
    if w~flying & time("F")-w~sentAt>self~patience then do; w~tries=w~tries+1; if w~tries>10 then do; counts["given up"]=counts["given up"]+1; self~reset(key); end; else do; counts["again"]=counts["again"]+1; self~again(w); end; some=.true; end
  end
  do w over ways~allItems                                  /* only now: a connection that was given up above has no socket any more, and asking the system about it ends the process */
    if w~myEnd==.false & w~open & w~waiting<w~window then do; ask~append(w~socket); of[w~socket~string]=w; end
  end
  if ask~items=0 then return some; if ask[1]~select(ask,.array~new,.array~new,0)<1 then return some
  do x over ask; w=of[x~string]; if w==.nil then iterate
    b=w~socket~recv(min(16384,max(1,w~window-w~waiting)))
    if b==.nil | b=="" then w~myEnd=.true; else do; w~held=w~held||b; counts["out"]=counts["out"]+b~length; end; self~fresh(w); some=.true; end
  return some
::method sockets; expose ways; a=.array~new; do w over ways~allItems; if w~open then a~append(w~socket); end; return a
::method fresh private                                     /* send what is held and has not been sent */
  use arg w
  do while w~sent<w~held~length; b=w~held~substr(w~sent+1,min(self~SIZE,w~held~length-w~sent)); f="10"x; if w~sent+b~length=w~held~length then f="18"x
    self~send(w,f,b,(w~first+w~sent)//4294967296); w~sent=w~sent+b~length; end
  if w~myEnd==.true & \w~endSent then do; self~send(w,"11"x,"",(w~first+w~sent)//4294967296); w~endSent=.true; end; w~sentAt=time("F")
::method again private; use arg w; if \w~open then do; self~send(w,"12"x,"",w~start); w~sentAt=time("F"); return; end; w~sent=0; w~endSent=.false; self~fresh(w)
::method send private; use arg w,flags,b,seq=(w~place); self~segmentTo(w~hw,w~from,w~mine,w~his,seq,w~next,flags,self~ROOM,b)
::method segmentTo private
  expose ip
  use arg hw,to,mine,his,seq,ack,flags,window,b
  h="50"x; o=""; if bitand(flags,"02"x)=="02"x then do; h="60"x; o="020405B4"x; end
  d=mine||his||d2c(seq,4)||d2c(ack,4)||h||flags||d2c(window,2)||"00000000"x||o||b
  self~packet(hw,to,"06"x,d~overlay(self~class~check(ip||to||"0006"x||d2c(d~length,2)||d),17))
::method packet private
  expose ip id
  use arg hw,to,protocol,d
  id=(id+1)//65536; h="4500"x||d2c(d~length+20,2)||d2c(id,2)||"400040"x||protocol||"0000"x||ip||to; self~out(hw,"0800"x,h~overlay(self~class~check(h),11)||d)
::method out private; expose mac; use arg to,type,d; f=to||mac||type||d; if f~length<60 then f=f~left(60,"00"x); if self~segment\==.nil then self~segment~send(self,f)
::method reset private; expose ways; use arg key; w=ways[key]; if w==.nil then return; self~send(w,"14"x,""); self~end(key)
::method end private; expose ways; use arg key; w=ways~remove(key); if w\==.nil then w~socket~close
::method close; expose ways; do k over ways~allIndexes; self~end(k); end
::class S370Way                                            /* one connection. Numbers: start is the SYN, first the first byte that is held */
::attribute hw get
::attribute from get
::attribute his get
::attribute mine get
::attribute socket get
::attribute start get
::attribute first get
::attribute window get
::attribute open get
::attribute next
::attribute held
::attribute sent
::attribute sentAt
::attribute tries
::attribute myEnd
::attribute hisEnd
::attribute endSent
::method init
  expose hw from his mine socket start first window open
  use arg hw,from,his,mine,socket,next,start
  first=(start+1)//4294967296; window=self~class~ONE; open=.false; self~next=next; self~held=""; self~sent=0; self~sentAt=time("F"); self~tries=0; self~myEnd=.false; self~hisEnd=.false; self~endSent=.false
::constant ONE 1460
::method place; expose first; n=0; if self~endSent then n=1; return (first+self~sent+n)//4294967296
::method waiting; return self~held~length
::method flying; expose open; return \open | self~held\=="" | self~endSent
::method acknowledged
  expose first window open
  use arg n,window
  open=.true; k=(n-first+4294967296)//4294967296; most=self~sent; if self~endSent then most=most+1; if k=0 | k>most then return
  self~tries=0; self~sentAt=time("F"); if k>self~sent then do; k=k-1; first=(first+1)//4294967296; self~held=""; self~sent=0; self~endSent=.false; self~myEnd="DONE"; first=(first+k)//4294967296; return; end
  first=(first+k)//4294967296; self~held=self~held~substr(k+1); self~sent=self~sent-k
::method over; return self~myEnd=="DONE" & self~hisEnd
::method give; expose socket; use arg b; do while b\==""; n=socket~send(b); if n<1 then return .false; b=b~substr(n+1); end; return .true
::method noMore; expose socket; call SockShutDown socket~string,1                          /* he has sent everything */
::requires "socket.cls"
::requires "rxsock" LIBRARY
