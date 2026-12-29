/* The 3172 with Offload, request by request, with a client and a service in this process.  rexx test_offload.rex
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
bad=0; service=.Socket~new; port=0; do p=random(20000,40000) for 50 until port>0; if service~bind(.InetAddress~new("127.0.0.1",p))>=0 then port=p; end; service~listen(4); here=port+7
o=.directory~new; o["serve"]="8080:"here",2121,300-302"; o["reach"]="127.0.0.1:"port; m=.unit~new(o)
call check m~do(5,"00020002"x,0)=-1 & m~do(3,0,0)=43,"only TCP"
s=m~do(5,"00020001"x,0); call check s=1,"a socket"
call check m~do(6+s*65536,0,99)=-1 & m~do(3,0,0)=13,"a port that is not named is refused"
call check m~do(7+s*65536,"7F000001"x,port+1)=-1 & m~do(3,0,0)=61,"so is a call to an address that is not named"
call check m~do(6+s*65536,0,8080)=0 & m~do(8,s,5)=0,"bind and listen"; call check m~do(9,s,0)=-2,"nobody has called"
t=m~do(5,"00020001"x,0); call check m~do(6+t*65536,0,8080)=-1 & m~do(3,0,0)=48,"the port is in use"; call check m~do(12,t,0)=0 & m~do(12,t,0)=-1 & m~do(3,0,0)=38,"closed is closed"
c=.Socket~new; call check c~connect(.InetAddress~new("127.0.0.1",here))>=0,"a client of this computer calls"
r=m~wait(9,s,0); call check r>0 & m~got~left(2)=="0002"x & m~got~substr(5,4)=="7F000001"x,"accept, with the address"
m~owner=2; call check m~do(11,r,100)=-1 & m~do(3,0,0)=38,"another address space cannot use the number"; m~owner=1
call check m~do(11,r,100)=-2,"nothing sent yet"; c~send("GET /"); call check m~wait(11,r,100)=5 & m~got=="GET /","receive"
c~send("abcdef"); call check m~wait(11,r,4)=4 & m~got=="abcd" & m~wait(11,r,4)=2 & m~got=="ef","receive in parts"
/* select: bit n of word n%32, from the right */
bits="00000000"x~overlay(d2c(2**r),4); call select bits; call check r1=-2,"select: nothing"
c~send("x"); do 100 until r1>0; call SysSleep 0.01; call select bits; end; call check r1=1 & m~got==bits,"select: the connection, in its bit"; m~wait(11,r,9)
big=xrange()~copies(15); sent=0; got=""; do while sent<big~length; k=m~do(10,r,0,big~substr(sent+1,min(1000,big~length-sent))); if k>0 then sent=sent+k; end; do while got~length<big~length; got=got||c~recv(5000); end; call check got==big,"send, all 256 bytes"
c~close; call check m~wait(11,r,100)=0,"the end of the client"; m~do(12,r,0); m~do(12,s,0)
s=m~do(5,"00020001"x,0); call check m~do(7+s*65536,"7F000001"x,port)=0 & m~do(10,s,0,"hello")=5,"call the service that is named"; a=service~accept; call check a~recv(100)=="hello","it hears"
call check m~do(4,0,0,.S370Text~toEbcdic("localhost"))=x2d("7F000001") & m~do(4,0,0,.S370Text~toEbcdic("example.org"))=0 & m~do(4,0,0,.S370Text~toEbcdic("10.1.2.3"))=x2d("0A010203"),"names: numbers and localhost"
call check m~do(99,0,0)=-1 & m~do(3,0,0)=45,"a function there is not"
call check m~raw("02"x||copies("00"x,31))~left(4)=="00000001"x,"an answer there is not"
v=m~do(5,"00020001"x,0); m~do(6+v*65536,0,2121); o2=.directory~new; o2["serve"]="2121:"here; f=.unit~new(o2)
m~do(12,v,0); d=.directory~new; d["online"]=.true; d["sense"]=""; d["sockets"]=.array~of("1 1 2121 1 0","1 2 2121 0 1"); f~restore(d); f~settled; c=.Socket~new
call check c~connect(.InetAddress~new("127.0.0.1",here))>=0 & f~wait(9,1,0)>2,"after a freeze the server listens again"; call check f~do(11,2,10)=-1 & f~do(3,0,0)=54,"and a connection is lost"; c~close; f~shut
m~shut; call check m~do(10,s,0,"x")=-1,"after shut all numbers are unknown"; a~close; service~close
if bad then exit 1; say "PASS"; exit 0
select: r1=m~do(17,0,40); m~do(17,1,0,arg(1)); r1=m~do(17,4,0); m~do(17,5,0); keep=m~got; m~do(17,8,0); m~got=keep; return
check: use arg ok,what; if \ok then do; say "FAIL:" what; bad=1; end; return
::options digits 20
::class unit subclass S370Offload                           /* asks as the channel does */
::attribute got
::attribute owner
::method init; use arg o; self~init:super(o); self~owner=1; self~got=""; self~connection=1; self~machine=self
::method cpu; return self
::method now; return 1
::method raw; use arg s; a=self~execute(1,s,s~length); a=self~execute(2,"",4096); return a[2]
::method do; use arg f,a,b,data=""
  if a~datatype("W") then a=d2c(a,4); r=self~raw("01000000"x||d2c(self~owner,4)||d2c(77,4)||copies("00"x,4)||d2c(f,4)||a||d2c(b,4)||d2c(data~length,4)||data)
  r=self~raw("02000000"x||copies("00"x,8)||r~substr(5,4)||copies("00"x,16)); self~got=r~substr(33); self~raw("03000000"x||copies("00"x,8)||r~substr(5,4)||copies("00"x,16)); return r~substr(9,4)~c2d(4)
::method wait; use arg f,a,b; do 200 until r\=-2; r=self~do(f,a,b); if r=-2 then call SysSleep 0.01; end; return r
::requires "S370Offload.cls"
::requires "S370Channel.cls"
