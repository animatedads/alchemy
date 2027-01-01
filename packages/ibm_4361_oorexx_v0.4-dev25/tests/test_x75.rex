/* The handler for X'75' (guest/x75offl.asm, as MVS assembled it) on a bare processor with translation, keys and pages that are not there.
   rexx test_x75.rex      Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
bad=0; parse source . . me; f=.stream~new(filespec("L",me)"vectors/x75offl.hex"); code=x2c(f~arrayin~makestring("L","")); f~close; data=xrange()~copies(12)
/* user pages 10 to 1F of 4 KB lie in frames 9F down to 90: neighbours are never neighbours */
m=user("75005000"x,3,0,1,3000,5,"12F01"); call go; call check m~dev~asked~items=1 & m~dev~asked[1]~substr(33)==data~left(3000) & m~dev~asked[1]~substr(17,16)=="00001111000022220000333300000BB8"x,"the request over three pages"
call check done() & r(14)="00000007" & r(4)="FFFFFFFE" & r(15)=0 & r(1)="00000BB8" & same("2 3 5 6 7 8 9 A B C D"),"registers after the request"
m=user("75006000"x,3,1,14,7,6,"14FFF"); call go; call check done() & r(4)="000004D2" & r(1)="00000BB8" & r(14)="00000007" & same("2 3 5 6 7 8 9 A B C D") & get("14FFF",3000)==data~left(3000)~reverse,"the answer"
call check m~dev~asked~items=1 & m~dev~asked[1]~subchar(1)=="02"x & m~dev~asked[1]~substr(13,4)=="00000007"x,"asked for, and nobody says that it was taken"; call check get("14FFE",1)=="AA"x & get("15BB7",1)=="AA"x,"not a byte more"
m=user("75005000"x,3,0,1,3000,5,"12F01","13"); call go; call check m~cpu~ia=x2d("DEAD") & low("28",8)~right(4)=="00010100"x & low("8E",2)=="0011"x & low("90",4)=="00013000"x & m~dev~asked~items=0 & same("0 1 2 3 4 5 6 7 8 9 A B C D E F"),"a page that is not there: a page fault of the instruction"
m=user("75006000"x,3,1,14,7,6,"14FFF",,"15"); call go; call check m~cpu~ia=x2d("DEAD") & low("8E",2)=="0004"x & low("28",8)~right(4)=="00010104"x & get("15000",1)=="AA"x,"storage of another key: protection exception"
m=user("76005000"x,3,0,1,3000,5,"12F01"); call go; call check m~cpu~ia=x2d("DEAD") & low("8E",2)=="0001"x & same("0 1 2 3 4 5 6 7 8 9 A B C D E F"),"another instruction goes to MVS as it was"
m=user("75005000"x,3,0,1,3000,5,"12F01"); m~cpu~channels~device("07C0")~online=.false; call go; call check m~cpu~ia=x2d("DEAD") & low("8E",2)=="0001"x & same("0 1 2 3 4 5 6 7 8 9 A B C D E F"),"without the unit it is what it always was"
m=user("75005000"x,3,0,1,0,5,"00000"); call go; call check done() & m~dev~asked[1]~length=32,"a request without data needs no address"
/* the answer that came back with the request is still in the block */
m=user("75006000"x,3,1,14,7,6,"14FFF"); call hold 7; call go; call check done() & m~dev~asked~items=0 & r(4)="00000063" & r(1)="00000BB8" & r(15)=0 & same("2 3 5 6 7 8 9 A B C D") & get("14FFF",3000)==data~substr(50,3000),"the answer is given from the block, the channel is not asked"
m=user("75006000"x,3,1,14,7,6,"14FFF"); call hold 8; call go; call check done() & m~dev~asked~items=1 & r(4)="000004D2" & get("14FFF",3000)==data~left(3000)~reverse,"the block holds the answer of another conversation: ask"
m=user("75006000"x,3,1,14,7,6,"14FFF","15"); call hold 7; call go; call check m~cpu~ia=x2d("DEAD") & low("8E",2)=="0011"x & low("90",4)=="00015000"x & low("28",8)~right(4)=="00010100"x & m~dev~asked~items=0 & m~cpu~peek(x2d("40000")+x2d("337"),1)=="01"x & get("14FFF",1)=="AA"x & same("0 1 2 3 4 5 6 7 8 9 A B C D E F"),"a page is not there: nothing is stored, and the block keeps the answer for the next time"
m=user("75005000"x,3,0,1,3000,5,"12F01"); call hold 7; call go; call check done() & m~dev~asked~items=1 & m~dev~asked[1]~left(16)~subchar(1)=="01"x & m~dev~asked[1]~substr(9,8)==copies("00"x,8) & m~cpu~peek(x2d("40000")+x2d("337"),1)=="01"x,"a new request clears the block, and its answer is held"
if bad then exit 1; say "PASS"; exit 0
check: use arg ok,what; if \ok then do; say "FAIL:" what "-" m~cpu~pswString~c2x low("28",8)~c2x low("8E",2)~c2x; bad=1; end; return
hold: m~cpu~load(x2d("41000"),"00000000"x||d2c(arg(1),4)||"00000063"x||d2c(3000,4)||copies("00"x,16)||data~substr(50,3000)); m~cpu~load(x2d("40000")+x2d("337"),"01"x); return
go: do 60 until m~cpu~waiting; m~cpu~run(1000); end; return
done: return m~cpu~ia=x2d("D00E")
r: return d2x(m~cpu~gpr(arg(1)),8)~strip("L","0")~right(max(1,d2x(m~cpu~gpr(arg(1)),8)~strip("L","0")~length),0)~translate~right(max(8*(m~cpu~gpr(arg(1))\=0),1),0)
same: do k over arg(1)~makearray(" "); if m~cpu~gpr(x2d(k))\=m~regs[x2d(k)+1]//4294967296 then return .false; end; return .true
low: return m~cpu~peek(x2d(arg(1)),arg(2))
get: procedure expose m; use arg at,n; at=x2d(at); o=""; do while n>0; k=min(n,4096-at//4096); o=o||m~cpu~peek((x2d("9F")-(at%4096-16))*4096+at//4096,k); at=at+k; n=n-k; end; return o
user: procedure expose code data                           /* instruction, two registers with values, one with an address; a page not there, a page of key 3 */
  use arg what,r1,v1,r2,v2,r3,v3,missing="",locked=""
  c=.S370Cpu~new(.context~package~findProgram("s370.isa")); c~channels=.S370Channels~new; h=.directory~new; h~cpu=c; h~dev=.echo~new(data); c~channels~attach("07C0",h~dev); h~cpu~load(0,copies("00"x,1048576))
  g=.array~new; do i=0 to 15; g~append(x2d("5A000000")+i); end; g[8]=x2d("1111"); g[9]=x2d("2222"); g[10]=x2d("3333"); g[r1+1]=v1; g[r2+1]=v2; g[r3+1]=x2d(v3); h~regs=g
  s=code~overlay("000C000000000700"x,x2d("2B0")+1)~overlay("041000"x,x2d("2B9")+1)~overlay("041000"x,x2d("2C1")+1)~overlay("00041000"x,x2d("308")+1)~overlay("07C0"x,x2d("330")+1); c~load(x2d("40000"),s)
  c~load(x2d("50000"),"F0050100"x~copies(16)); p=""; do i=0 to 15; v=(x2d("9F")-i)*16; if d2x(i+16)=missing then v=v+8; p=p||d2c(v,2); end; c~load(x2d("50100"),p)
  c~load(x2d("50000"),"F0050101"x); c~load(x2d("60"),"000A00000000D00E"x"000C000000040000"x)
  c~load(x2d("90000"),copies("AA"x,65536)); at=x2d(v3); if v1=0 then do i=0 to v2-1; a=at+i; c~load((x2d("9F")-(a%4096-16))*4096+a//4096,data~subchar(i+1)); end; c~load(x2d("9F100"),what||"0A00"x)
  c~load(x2d("500"),"000900000000008000000020"x"00000000"x"0080000000050000"x"078D0000"x"00010100"x); do i=1 to 16; c~load(x2d("520")+4*(i-1),d2c(g[i],4)); end
  lock="0700"x; if locked\="" then lock="0838"x                                                                      /* SSK 3,8 */
  c~load(x2d("600"),"58200500583005045840050805B00832412208004640B000"x||"5880056041300030"x||copies(lock,1)||"4188080041300030"x||lock||"B7010510"x"980F0520"x"82000518"x)
  if locked\="" then c~load(x2d("560"),d2c((x2d("9F")-(x2d(locked)-16))*4096,4)); c~load(x2d("700"),"82000708"x"00000000"x"000A00000000DEAD"x); c~loadPsw("0008000000000600"x); return h
::options digits 20
::class echo subclass S370Device
::attribute asked
::method init; expose data; use arg data; self~init:super; self~asked=.array~new
::method delay; return 1
::method execute
  expose data
  use arg cmd,s,n
  if cmd=1 then do; self~asked~append(s); return .array~of(12,"",n); end
  k=self~asked~lastItem~subchar(1)~c2d; a=""; v="FFFFFFFE"x; if k=2 then do; a=data~left(3000)~reverse; v="000004D2"x; end
  a="0000000000000007"x||v||d2c(a~length,4)||copies("00"x,16)||a; return .array~of(12,a,a~length)
::requires "S370Cpu.cls"
::requires "S370Channel.cls"
