/* The station that stands for this computer, frame by frame, with a service in this process.  rexx test_gateway.rex
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
bad=0; service=.Socket~new; port=0; do p=random(20000,40000) for 50 until port>0; if service~bind(.InetAddress~new("127.0.0.1",p))>=0 then port=p; end; service~listen(4)
gw=.S370Gateway~new("10.9.0.1","7:127.0.0.1:"port); net=.S370Segment~named("gatewaytest"); net~join(gw); me=.client~new; net~join(me)
me~sendArp; r=me~take; call check r~substr(13,2)=="0806"x & r~substr(23,6)==gw~mac & r~substr(29,4)=="0A090001"x,"it answers ARP with its address"
d="0800"x||"0000"x||"00010002"x||xrange("a","z")xrange("a","y"); me~ip("01"x,d~overlay(.S370Gateway~check(d),3)); r=me~take; call check r~substr(35,1)=="00"x & r~substr(39,55)==d~substr(5) & .S370Gateway~sum(r~substr(35,59))=0,"it answers ping, with an odd length and a right checksum"
me~seq=4294967290; me~tcp(9,"02"x,""); r=me~take; call check bitand(me~flags(r),"04"x)=="04"x & me~ackOf(r)=4294967291,"a port that is not named is refused with a reset"
me~seq=4294967290; me~tcp(7,"02"x,""); r=me~take; call check me~flags(r)=="12"x & me~ackOf(r)=4294967291,"SYN is answered with SYN and ACK"
me~seq=4294967291; me~ack=(me~seqOf(r)+1)//4294967296; me~tcp(7,"10"x,""); s=service~accept
t=copies("0123456789",120); me~tcp(7,"18"x,t); r=me~take; call check me~ackOf(r)=1195 & s~recv(5000)==t,"data arrive, and the numbers go round behind 4294967295"
me~tcp(7,"18"x,t); r=me~take; call check me~ackOf(r)=1195,"data that come twice are acknowledged and not given twice"
me~seq=1195; me~tcp(7,"18"x,"tail"); r=me~take; call check me~ackOf(r)=1199 & s~recv(5000)=="tail","so are the next"
big=copies("the service speaks. ",200); s~send(big); got=""; do 40 until got~length>=4000; gw~poll; do forever; r=me~take; if r==.nil then leave; b=me~data(r); if me~seqOf(r)=me~ack then do; got=got||b; me~ack=(me~ack+b~length)//4294967296; end; end; me~seq=1199; me~tcp(7,"10"x,""); call SysSleep 0.01; end
call check got==big,"what the service says comes in segments"
s~send("lost"); do 20 until r\==.nil; call SysSleep 0.01; gw~poll; r=me~take; end; do 40 until x\==.nil; call SysSleep 0.1; gw~poll; x=me~take; end; call check x\==.nil & r\==.nil & me~data(x)=="lost" & gw~counts["again"]=1,"what is not acknowledged is sent again"
me~ack=(me~ack+4)//4294967296; me~tcp(7,"11"x,""); r=me~take; call check me~ackOf(r)=1200 & s~recv(100)=="","the end of the program is the end for the service"
s~close; do 20 until r\==.nil; call SysSleep 0.01; gw~poll; r=me~take; end; call check bitand(me~flags(r),"01"x)=="01"x,"and the other way"; me~ack=(me~ack+1)//4294967296; me~seq=1200; me~tcp(7,"10"x,""); call check gw~sockets~items=0,"then nothing is left open"
/* the way back is dead: after ten times the connection is given up, and the station lives on */
me~seq=5000; me~tcp(7,"02"x,""); r=me~take; me~seq=5001; me~ack=(me~seqOf(r)+1)//4294967296; me~tcp(7,"10"x,""); s=service~accept; gw~patience=20000; net~leave(me); s~send("hello?"); do 60 until gw~counts["given up"]=1; call SysSleep 0.03; gw~poll; end
call check gw~counts["given up"]=1 & gw~sockets~items=0 & gw~counts["again"]=11,"a dead connection is given up"; call check gw~poll=.false,"and nobody asks about it any more"; s~close
service~close; if bad then exit 1; say "PASS"; exit 0
check: use arg ok,what; if \ok then do; say "FAIL:" what; bad=1; end; return
::options digits 20
::class client
::attribute segment
::attribute seq
::attribute ack
::method init; expose q id; q=.queue~new; id=1; self~seq=0; self~ack=0; self~segment=.nil
::method mac; return "020000000009"x
::method arrive; expose q; use arg f; if f~left(6)==self~mac then q~queue(f)
::method take; expose q; if q~items=0 then return .nil; return q~pull
::method sendArp; self~segment~send(self,"FFFFFFFFFFFF"x||self~mac||"0806"x||"0001080006040001"x||self~mac||"0A090009"x||"000000000000"x||"0A090001"x||copies("00"x,18))
::method ip; use arg p,d; h="4500"x||d2c(d~length+20,2)||"0001000040"x||p||"0000"x||"0A0900090A090001"x; h=h~overlay(.S370Gateway~check(h),11); do n over self~segment~members; if n~isA(.S370Gateway) then to=n~mac; end; self~segment~send(self,to||self~mac||"0800"x||h||d)
::method tcp; use arg port,flags,b; d="1000"x||d2c(port,2)||d2c(self~seq,4)||d2c(self~ack,4)||"50"x||flags||"8000"x||"00000000"x||b
  self~ip("06"x,d~overlay(.S370Gateway~check("0A0900090A090001"x||"0006"x||d2c(d~length,2)||d),17))
::method flags; use arg r; return r~subchar(48)
::method seqOf; use arg r; return r~substr(39,4)~c2d
::method ackOf; use arg r; return r~substr(43,4)~c2d
::method data; use arg r; return r~substr(35+(r~subchar(47)~c2d%16)*4,r~substr(17,2)~c2d-20-(r~subchar(47)~c2d%16)*4)
::requires "S370Lan.cls"
