/* The 3172 with Offload, request by request, with a client and a service in this process.  rexx test_offload.rex
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20; line=.array~new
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
/* one door for three machines */
x=.directory~new; x["share"]="8080:"here+1; a=.unit~new(x); b=.unit~new(x); y=.directory~new; y["share"]="8080:"here+1; y["serve"]="8080:"here+2; e=.unit~new(y); door=.S370Door~at(here+1)
do u over .array~of(a,b,e); k=u~do(5,"00020001"x,0); call check k=1 & u~do(6+65536,0,8080)=0 & u~do(8,1,5)=0,"bind and listen at the common door"; end; do u over .array~of(a,e); u~now=1300000000; u~do(9,1,0); end
call callers 4; n1=taken(a); n2=taken(b); n3=taken(e); call check n1+n3=4 & n2=0,"who has only just begun to listen gets nobody:" n1 n2 n3; b~now=1300000000; b~do(9,1,0)
call callers 9; do u over .array~of(a,b,e); u~got=0; end; n1=taken(a); n2=taken(b); n3=taken(e); call check n1=3 & n2=3 & n3=3,"nine callers in turn:" n1 n2 n3
c=.Socket~new; r1=c~connect(.InetAddress~new("127.0.0.1",here+2)); k=e~wait(9,1,0); call check r1>=0 & k>1 & a~do(9,1,0)=-2,"the own port of one machine leads to that one only"; e~do(12,k,0); c~close
bits="00000000"x~overlay(d2c(2),4); r1=0; do u over .array~of(a,b,e); call select1 u; call check r1=-2,"select: nobody there"; end
r2=.array~new; call callers 3; do u over .array~of(a,b,e); r2~append(u~do(9,1,0)); end; a~do(12,r2[1],0); e~do(12,r2[3],0); call callers 2; n1=taken(a); n2=taken(b); n3=taken(e); call check n1=1 & n2=0 & n3=1,"two come, one machine still has a visitor: they go to the others" n1 n2 n3; b~do(12,r2[2],0)
call callers 3; call SysSleep 0.05; do u over .array~of(a,b,e); call select1 u; call check r1=1 & keep==bits,"select sees who waits in the hall"; end; call check taken(a)+taken(b)+taken(e)=3,"and they are taken"
call callers 6; a~do(9,1,0); b~stopped="not loaded"; b1=b~hall(8080)~items; n1=0; n3=0; do 3; n1=n1+taken(a); n3=n3+taken(e); end; call check b1=2 & n1+n3=5 & b~hall(8080)~items=0,"one dies: those it had not taken go to the others:" b1 n1 n3
call callers 4; n1=taken(a)+taken(e); call check n1=4,"new callers do not go to it"; call check b~do(9,1,0)=-2,"not even when it asks"
do u over .array~of(a,e); u~stopped="not loaded"; end; call callers 2; call SysSleep 0.05; door~poll; a~stopped=""; call check taken(a)=2,"nobody lives: they wait, and get the first who comes back"
d=.directory~new; d["online"]=.true; d["sense"]=""; d["sockets"]=.array~of("1 1 8080 1 0"); b~shut; b~stopped=""; b~shut; b=.unit~new(x); b~now=1300000000; b~restore(d); b~settled; call callers 1; call check taken(a)=1 & b~hall(8080)~items=0,"thawed and not heard from yet: nobody is sent to it"; e~stopped=""; b~do(9,1,0); call callers 6; call check taken(a)+taken(b)+taken(e)=6 & b~hall(8080)~items=0,"after a freeze it is at the door again"
do u over .array~of(a,b,e); u~shut; end; c=.Socket~new; call check c~connect(.InetAddress~new("127.0.0.1",here+1))<0,"when all have gone the door is closed"
/* workers of one program give way to each other: p is served by task 1, q has been taken and nobody has come to it */
x=.directory~new; x["serve"]="8080:"here+3; g=.unit~new(x); g~do(5,"00020001"x,0); g~do(6+65536,0,8080); g~do(8,1,5); peers=.array~new; do 2; c=.Socket~new; c~connect(.InetAddress~new("127.0.0.1",here+3)); peers~append(c); end
p=g~wait(9,1,0); q=g~wait(9,1,0); g~task=1
call sends 60,0; call check told=0,"nobody is told to wait while the other has been silent for a moment only:" told
call sends 104,2000000; call check told=4 & apart>=25,"26 sends, then once: try again, also when the task wakes up late:" told apart
g~task=2; call check g~do(11,q,10)=-2,"the other worker waits for its client"; g~task=1; call sends 104,2000000; call check told=0,"then nobody gives way to it:" told
peers[2]~send("x"); g~task=2; call check g~wait(11,q,10)=1,"its client has spoken"; g~task=1; call sends 1000,2000000; call check told=20,"20 times, then it is waiting for something else:" told
g~task=2; call check g~do(10,q,0,"y")=1,"it sends"; g~task=1; call sends 104,2000000; call check told=4,"and counts again:" told
g~do(12,q,0); call sends 104,2000000; call check told=0,"alone nobody is told to wait:" told; do c over peers; c~close; end; g~shut
if bad then exit 1; say "PASS"; exit 0
sends: told=0; apart=999; since=0; do arg(1); g~now=g~now+arg(2); k=g~do(10,p,0,"z"); if k=-2 then do; told=told+1; if told>1 then apart=min(apart,since); since=0; end; else since=since+1; end; return
select: r1=m~do(17,0,40); m~do(17,1,0,arg(1)); r1=m~do(17,4,0); m~do(17,5,0); keep=m~got; m~do(17,8,0); m~got=keep; return
callers: do arg(1); c=.Socket~new; if c~connect(.InetAddress~new("127.0.0.1",here+1))<0 then call check 0,"the door is open"; line~append(c); end; call SysSleep 0.05; return
taken: procedure; use arg u; n=0; do forever; k=u~do(9,1,0); if k<0 then return n; n=n+1; u~do(12,k,0); end
select1: use arg u; u~do(17,0,40); u~do(17,1,0,bits); r1=u~do(17,4,0); u~do(17,5,0); keep=u~got; u~do(17,8,0); return
check: use arg ok,what; if \ok then do; say "FAIL:" what; bad=1; end; return
::options digits 20
::class unit subclass S370Offload                           /* asks as the channel does */
::attribute got
::attribute owner
::attribute task
::method init; use arg o; self~init:super(o); self~owner=1; self~task=77; self~got=""; self~connection=1; self~machine=self; self~stopped=""; self~now=1000000000
::method cpu; return self
::attribute now
::method member; return self
::attribute stopped
::method fenced; return .false
::method raw; use arg s; a=self~execute(1,s,s~length); a=self~execute(2,"",4096); return a[2]
::method do; use arg f,a,b,data=""
  if a~datatype("W") then a=d2c(a,4); r=self~raw("01000000"x||d2c(self~owner,4)||d2c(self~task,4)||copies("00"x,4)||d2c(f,4)||a||d2c(b,4)||d2c(data~length,4)||data)
  r=self~raw("02000000"x||copies("00"x,8)||r~substr(5,4)||copies("00"x,16)); self~got=r~substr(33); self~raw("03000000"x||copies("00"x,8)||r~substr(5,4)||copies("00"x,16)); return r~substr(9,4)~c2d(4)
::method wait; use arg f,a,b; do 200 until r\=-2; r=self~do(f,a,b); if r=-2 then call SysSleep 0.01; end; return r
::requires "S370Offload.cls"
::requires "S370Channel.cls"
