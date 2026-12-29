/* The 3172 and the virtual network, without a guest system: frames between two machines, and between segments joined by a port.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
bad=0; net="t"random(1,99999)
a=machine(net,"02000611AA01"); b=machine(net,"02000611BB01"); sa=a~channels~device("0600")~station; sb=b~channels~device("0600")~station
call check a~channels~device("0601")~station==sa,"both units have one station"
call check up(sa) & up(sb),"STARTUP and STARTLAN are answered with return code 0"
f="FFFFFFFFFFFF02000611AA0188B5"x||"HELLO"~left(46); call check write(a,"0040"x||"0100"x||f||"0000"x),"a frame is written"
call check read(b)=="0040"x||"0100"x||f||"0000"x,"the other machine reads it as it was written"; call check sa~queued=0,"the sender does not hear itself"
g="02000611AA0102000611BB0188B5"x||"ONE"~left(46); h="02000611CC0102000611BB0188B5"x||"NOT FOR A"~left(46)
call check write(b,"0040"x||"0100"x||g||"0080"x||"0100"x||h||"00C0"x||"0100"x||g||"0000"x),"three frames in one block"
call check read(a)=="0040"x||"0100"x||g||"0080"x||"0100"x||g||"0000"x,"two for this address come in one block, the third is for somebody else"
call check a~channels~device("0600")~execute(2,"",100)=="WAIT","a read without anything to read waits"
do 300; b~channels~device("0601")~execute(1,"0040"x||"0100"x||g||"0000"x,66); end; call check sa~queued=256,"what nobody reads is dropped after 256 frames"
x=write(a,"0014"x||"000001000009"x||"0000"x||"0103"x||copies("00"x,8)||"0000"x); do until r~subchar(3)=="00"x | r=="WAIT"; r=read(a,20); end; call check r~substr(9,2)\=="0000"x,"port 3 is not there"
call check refused(net),"two stations with one address are refused"
/* two segments that meet at a port, as two processes do */
port=random(20000,29999); p=.S370Segment~new("p@"port); q=.S370Segment~new("p@"port); r=.S370Segment~new("p@"port); mp=.member~new("A"); mq=.member~new("B"); mr=.member~new("C"); p~join(mp); q~join(mq); r~join(mr)
do 5; p~poll; q~poll; r~poll; end; p~send(mp,"one"); do 5; p~poll; q~poll; r~poll; end; q~send(mq,copies("x",1514)); do 5; p~poll; q~poll; r~poll; end
call check mq~got~items=1 & mr~got~items=2 & mp~got~items=1,"every process hears the others once ("mp~got~items mq~got~items mr~got~items")"
p~leave(mp); call SysSleep 1.1; do 9; q~poll; r~poll; call SysSleep 0.15; end; r~send(mr,"after"); do 3; q~poll; r~poll; end; call check mq~got~lastItem=="after","when the first process goes, another takes its place"; q~leave(mq); r~leave(mr)
say word("PASS FAIL",1+(bad>0)); exit bad>0
machine: procedure; use arg net,mac; c=.S370Configuration~new("LAN"); c~add("lan","0600-0601","type=3172 mac="mac "connect=vnet:"net); return c~build
refused: procedure; use arg net; signal on syntax name no; x=machine(net,"02000611AA01"); return x==.true; no: return condition("O")~additional~makestring~pos("two stations")>0
up: procedure; use arg s; s~take("0014"x||"000007000001"x||"0000"x||"0100"x||"1000"x||"000000000000"x||"0000"x); r=s~block(4096); s~take("0014"x||"000001000002"x||"0000"x||"0100"x||copies("00"x,8)||"0000"x); r=r||s~block(4096); return r~substr(9,2)=="0000"x & r~substr(31,2)=="0000"x & s~up
write: procedure; use arg m,b; r=m~channels~device("0601")~execute(1,b,b~length); return r[1]=12
read: procedure; use arg m,n=4096; r=m~channels~device("0600")~execute(2,"",n); if r=="WAIT" then return r; return r[2]
check: procedure expose bad; use arg ok,what; if ok then return; bad=bad+1; say "NOT SO:" what; return
::class member
::attribute mac
::attribute got get
::attribute segment
::method init; expose got; use arg n; self~mac=n; got=.array~new
::method arrive; expose got; use arg f; got~append(f)
::requires "S370Configuration.cls"
