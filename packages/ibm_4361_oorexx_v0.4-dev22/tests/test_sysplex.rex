/* Several bare machines, one clock, one coupling facility, one shared disk. No operating system: small S/370 programs, stepped or in blocks.
   rexx test_sysplex.rex [1 = with the block engine]
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 December 2026. */
numeric digits 20
parse arg blocks .; if blocks\==1 then blocks=0; bad=0; image="/tmp/plex."random(1,99999)
call image image
say "sysplex hardware," word("stepped blocks",1+blocks)
/* 1 - everybody adds 1 to the same record, many times. Without a lock some of it must get lost: otherwise the test proves nothing */
do n=2 to 4 by 2
  x=adders(n,40,"none"); call check x>=40 & x<n*40,"nobody locks," n "machines: an update gets lost:" x "of" n*40
  x=adders(n,40,"facility"); call check x=n*40,"a lock in the facility," n "machines:" x "of" n*40
  x=adders(n,40,"reserve"); call check x=n*40,"RESERVE and RELEASE," n "machines:" x "of" n*40
end
call messages 200
call buffers
call fencing
call orders
call frozen
call SysFileDelete image
say word("PASS FAIL",1+(bad>0)) "sysplex hardware," word("stepped blocks",1+blocks); exit bad>0

check: use arg ok,what; if ok then say "  ok  " what; else do; say "  WRONG" what; bad=bad+1; end; return ok

/* a machine with a program; everything that interrupts it without being asked stops it at X'BAD' */
machine: procedure expose blocks
  use arg plex,lines,volume=.nil,ext=""
  m=.S370Machine~new; if blocks then if \m~cpu~useBlocks then raise syntax 40.900 array("the block engine is not there")
  code=.S370Bare~assemble(lines); c=m~cpu
  if volume\==.nil then m~attach("0190",.S370Disk~new(volume))
  plex~join(m); c~load(4096,code[1]); do i=88 to 120 by 8; c~load(i,"0002000000000BAD"x); end; if ext\=="" then c~load(88,"00000000"x||d2c(code[2][ext],4))
  c~setGpr(12,4096); c~load(2040,"0002000000000D0E"x); c~load(2032,"0102000000000000"x)                      /* X'7F8' the end; X'7F0' wait for a signal */
  c~load(0,"0000000000001000"x); c~loadPsw(c~peek(0,8)); return m
block: use arg structure,name="",mode=0,data=0,length=0,number=0; return structure~left(8)||d2c(name,4)||d2c(8*(name\=""),2)||d2c(mode,1)||"00"x||d2c(data,4)||d2c(length,4)||d2c(number,4)||copies("00"x,20)
ccw: use arg cmd,at,flags,count; return d2c(cmd,1)||d2c(at,3)||d2c(flags,1)||"00"x||d2c(count,2)

adders: procedure expose blocks image
  use arg n,times,how
  v=.S370Volume~new(image); plex=.S370Sysplex~new; t=v~update(3,1); t~append(.array~of("000300010200"x||"0004"x,"","00000000"x)); p=.array~new
  if how="facility" then do
    p~append("LOOP: LA 1,X'400'"); p~append("DIAGNOSE 1,0,X'C10'"); p~append("BC 8,MINE"); p~append("LPSW X'7F0'")
  end
  else p~append("LOOP: BC 0,LOOP")
  do l over .array~of("MINE: LA 2,X'500'","ST 2,X'048'","READ: SIO X'190'","BC 7,READ","R1: TIO X'190'","BC 7,R1","L 3,X'600'","LA 3,1(3)","ST 3,X'600'", -
     "LA 2,X'540'","ST 2,X'048'","WRITE: SIO X'190'","BC 7,WRITE","W1: TIO X'190'","BC 7,W1"); p~append(l); end
  if how="facility" then do; p~append("LA 1,X'400'"); p~append("DIAGNOSE 1,0,X'C11'"); end
  p~append("BCT 10,LOOP"); p~append("LPSW X'7F8'")
  do i=1 to n
    m=machine(plex,p,v,"LOOP"); c=m~cpu; c~setGpr(10,times)
    c~load(1024,block("LOCKS",1536+16,192)); c~load(1552,"RECORD 1")
    a=x2c(d2x(1280,8)); c~load(1288,ccw(7,1568,64,6)ccw(49,1570,64,5)ccw(8,1296-8+8,0,0)ccw(6,1536,0,4))
    c~load(1344,ccw(7,1568,64,6)ccw(49,1570,64,5)ccw(8,1352,0,0)ccw(5,1536,0,4)); c~load(1568,"000000030001"x||"02"x)
    if how="reserve" then do                               /* the chain that reads begins with RESERVE, the one that writes ends with RELEASE */
      c~load(1280,ccw(180,1600,96,24)); c~load(1368,ccw(5,1536,64,4)ccw(148,1600,32,24)); end
    else c~load(1280,ccw(3,0,96,1))
  end
  if how="facility" then call order plex~member(1)~machine,"C02","LOCKS",,1
  w=plex~run(2000000000); if w\="STOPPED" then say "  it ended with" w; do m over plex~members; if m~machine~cpu~pswString~right(3)\=="000D0E"x then say "  member" m~number "stopped at" m~machine~cpu~pswString~c2x m~stopped; end
  return v~track(3,1)~lastItem[3]~c2d

/* one order from outside, as if the machine had given it; the block stays at X'F00' */
order: procedure
  use arg m,code,structure,name="",mode=0,data="",room=0,number=0,owner=0
  c=m~cpu; if name\=="" then c~load(3840+64,name); if data\=="" then do; c~load(8192,data); room=data~length; end
  c~load(3840,structure~left(8)||d2c(3904,4)||d2c(name~length,2)||d2c(mode,1)||"00"x||d2c(8192,4)||d2c(room,4)||d2c(number,4)||copies("00"x,8)||d2c(owner,4)||copies("00"x,8)); return c~coupling~couple(c,x2d(code),3840)
answer: return arg(1)~cpu~peek(3840+28,4)~c2d
reason: return arg(1)~cpu~peek(3840+15,1)~c2d

/* 2 - one machine sends numbered messages with the time, the other waits for signals and takes them */
messages: procedure expose blocks bad
  use arg times
  plex=.S370Sysplex~new
  a=machine(plex,.array~of("LOOP: ST 10,X'600'","STCK X'608'","LA 1,X'400'","DIAGNOSE 1,0,X'C20'","LA 3,X'7D0'","PAUSE: BCT 3,PAUSE","BCT 10,LOOP","LPSW X'7F8'"))
  b=machine(plex,.array~of("LA 1,X'400'","DIAGNOSE 1,0,X'C24'","NEXT: LA 1,X'400'","DIAGNOSE 1,0,X'C21'","BC 8,GOT","LA 9,1(9)","LPSW X'7F0'","GOT: C 10,X'600'","BC 6,WRONG","STCK X'618'", -
      "L 4,X'608'","CL 4,X'618'","BC 2,WRONG","BC 4,FINE","L 4,X'60C'","CL 4,X'61C'","BC 10,WRONG","FINE: BCT 10,NEXT","LPSW X'7F8'","WRONG: LPSW X'7E8'"),,"NEXT")
  b~cpu~load(2024,"0002000000000EEE"x)
  call order a,"C02","MAIL",,2; do m over .array~of(a,b); m~cpu~load(1024,block("MAIL",0,0,1536,16,7)); m~cpu~setGpr(10,times); end
  w=plex~run(100000000); call check w="STOPPED" & b~cpu~pswString~right(3)=="000D0E"x,times "messages in their order, each sent before it came;" b~cpu~gpr(9) "waits" b~cpu~pswString~right(3)~c2x
  return

/* 3 - a bit in the other machine's storage says that its copy is old, and nobody asks the facility */
buffers: procedure expose blocks bad
  plex=.S370Sysplex~new
  a=machine(plex,.array~of("LOOK: TM X'700',X'04'","BC 1,LOOK","LPSW X'7F8'")); b=machine(plex,.array~of("LOOP: BCT 10,LOOP","LA 1,X'400'","DIAGNOSE 1,0,X'C31'","LPSW X'7F8'"))
  call order a,"C02","POOL",,3; c=a~cpu; c~load(3840,"POOL    "||copies("00"x,8)||d2c(1792,4)||d2c(0,4)||d2c(64,4)||copies("00"x,20)); call check c~coupling~couple(c,x2d("C03"),3840)=0,"a vector of 64 bits"
  call check order(a,"C30","POOL","BLOCK  1",,,4096,5)=1 & c~peek(1792,1)=="04"x,"registered: the bit is on, the data are still on the disk"
  b~cpu~load(1024,block("POOL",1536,0,1544,8)); b~cpu~load(1536,"BLOCK  1NEW DATA"); b~cpu~setGpr(10,3000); before=plex~counts~allItems~items
  w=plex~run(10000000); call check w="STOPPED" & c~pswString~right(3)=="000D0E"x & c~peek(1792,1)=="00"x,"the bit went off under a program that only looks at its own storage"
  call check c~ic>2900,"and it looked" c~ic%2 "times without a single order"
  call check order(a,"C30","POOL","BLOCK  1",,,4096,5)=0 & c~peek(8192,8)=="NEW DATA" & c~peek(1792,1)=="04"x,"reading it again brings the new data from the facility"
  call check order(a,"C30","POOL","BLOCK  2",,,4096,5)=1,"the same bit for another block"; call order b,"C31","POOL","BLOCK  1",,"NEWER"; call check c~peek(1792,1)=="04"x,"a change to the first block no longer touches it"
  call order b,"C31","POOL","BLOCK  2",,"X"; call check c~peek(1792,1)=="00"x,"a change to the second one does"
  return

/* 4 - a member is cut off in the middle of its work; another repairs and goes on */
fencing: procedure expose blocks bad image
  v=.S370Volume~new(image); plex=.S370Sysplex~new; t=v~update(3,1); t~append(.array~of("000300010200"x||"0004"x,"","00000000"x))
  p=.array~of("LA 2,X'500'","ST 2,X'048'","LOOP: L 3,X'600'","LA 3,1(3)","ST 3,X'600'","SIO: SIO X'190'","BC 1,GONE","BC 6,SIO","WAIT: TIO X'190'","BC 1,GONE","BC 6,WAIT","BC 15,LOOP","GONE: L 4,X'600'","LA 4,1(4)","ST 4,X'600'","SIO X'190'","BC 15,GONE")
  a=machine(plex,p,v); b=machine(plex,.array~of("LPSW X'7F0'"),v,)
  do m over .array~of(a,b); m~cpu~load(1280,ccw(180,1600,96,24)ccw(7,1568,64,6)ccw(49,1570,64,5)ccw(8,1296,0,0)ccw(5,1536,0,4)); m~cpu~load(1568,"000000030001"x||"02"x); end
  call order b,"C02","LOCKS",,1; call check order(a,"C10","LOCKS","MASTER",128)=0,"A has a lock and reserves the disk"
  plex~run(500000); was=v~track(3,1)~lastItem[3]~c2d; call check was>5,"A writes and writes:" was
  call check b~channels~start(400,b~cpu,b~cpu~now)=1 & b~cpu~peek(68,1)=="10"x,"B finds the disk busy"
  call check order(b,"C10","LOCKS","MASTER",192)=1 & answer(b)=1,"and the lock with member 1"
  call check order(b,"C05","",,,,,1)=0 & plex~alive=2,"B cuts A off"; atEnd=v~track(3,1)~lastItem[3]
  plex~run(500000); call check a~cpu~peek(1536,4)~c2d>was+1000 & v~track(3,1)~lastItem[3]==atEnd,"A's processor runs on, and not one write reaches the disk"
  call check order(a,"C11","LOCKS","MASTER")=3 & reason(a)=1,"the facility does not know A any more"
  call check b~channels~start(400,b~cpu,b~cpu~now)=1 & b~cpu~peek(68,1)=="04"x,"B hears that the disk is free"; b~cpu~load(72,"00000500"x); call check b~channels~start(400,b~cpu,b~cpu~now)=0,"and gets it"
  call check order(b,"C10","LOCKS","MASTER",192)=2 & answer(b)=1,"the lock is kept for the repair: left behind by member 1"
  call check order(b,"C12","LOCKS",,,,,1)=0 & answer(b)=1,"B has repaired and gives it back"; call check order(b,"C10","LOCKS","MASTER",192)=0,"and now B has it"
  plex~rejoin(plex~member(1)); call check plex~alive=3 & order(a,"C10","LOCKS","MASTER",128)=1 & answer(a)=2,"A comes back as a new system, and finds B's lock"
  t=v~update(4,0); t~append(.array~of("000400000200"x||"0004"x,"","OLD!")); d=b~channels~device("0190"); d~begin; d~execute(7,"000000040000"x,6); d~execute(49,"0004000002"x,5)
  v2=a~channels~device("0190"); v2~begin; v2~execute(7,"000000040000"x,6); do until v2~execute(49,"0004000002"x,5)[1]=76; end; v2~execute(5,"NEW!",4)
  d~begin; do until d~execute(49,"0004000002"x,5)[1]=76; end; call check d~execute(6,"",4)[2]=="NEW!","a drive that stayed on the track sees what the other one wrote"
  w=.S370Volume~new(image); x=.S370Disk~new(w); y=.S370Disk~new(w); x~begin; x~execute(7,"000000050000"x,6); y~begin; y~execute(7,"000000050000"x,6)
  do until x~execute(49,"0005000001"x,5)[1]=76; end; x~execute(29,"000500000200"x||"0004"x||"MORE",12); y~begin; do 5 until y~execute(49,"0005000002"x,5)[1]=76; end; call check y~execute(6,"",4)[2]=="MORE","the same for the first change ever made to a track"
  return

/* 5 - the finer points of the orders */
orders: procedure expose blocks bad
  plex=.S370Sysplex~new; p=.array~of("LPSW X'7F0'"); a=machine(plex,p); b=machine(plex,p); c=machine(plex,p)
  call check order(a,"C10","NOWHERE","X")=3 & reason(a)=2,"no such structure"; call check order(a,"C02","L",,1,,,2)=0 & order(b,"C02","L",,1)=1 & order(b,"C02","L",,2)=2,"allocated once; found again; of another kind"
  call check order(a,"C10","L","R")=0 & order(b,"C10","L","R")=0,"two share a lock"; call check order(c,"C10","L","R",192)=1 & answer(c)=3,"a third wants it alone and hears who has it"
  call check order(a,"C10","L","R")=0,"who has it has it"; call order a,"C11","L","R"; call check order(a,"C10","L","R")=1,"nobody overtakes the one who waits"
  call order b,"C11","L","R"; call check plex~member(3)~news=1,"it is given to him, with a signal"; call check order(c,"C10","L","R",192)=0,"and it is his"
  call check order(c,"C10","L","R2")=0 & order(c,"C10","L","R3")=3 & reason(c)=3,"no more locks than were asked for"; call check order(b,"C11","L","R")=1,"nobody gives back what he has not"
  call order a,"C02","T",,1
  call check order(a,"C10","T","DSN1",128,,,,11)=0 & order(a,"C10","T","DSN1",128,,,,12)=0 & order(b,"C10","T","DSN1",,,,,21)=1 & answer(b)=1,"two tasks of one system are not in each other's way, another system is"
  call order a,"C11","T","DSN1",,,,,11; call check order(b,"C10","T","DSN1",,,,,21)=1,"one of the two gives it back: still held"; call order a,"C11","T","DSN1",,,,,12; call check order(b,"C10","T","DSN1",,,,,21)=0,"both have: free"
  call check order(a,"C10","T","DSN1",,,,,11)=0 & order(a,"C10","T","DSN1",160,,,,11)=1,"shared; to have it alone one must wait for the other system"; call order b,"C11","T","DSN1",,,,,21
  call check order(a,"C10","T","DSN1",128,,,,11)=0 & reason(a)=5 & order(b,"C10","T","DSN1",,,,,22)=0,"asked again it says so, and changes nothing"; call order b,"C11","T","DSN1",,,,,22; call check order(a,"C10","T","DSN1",160,,,,11)=0 & order(b,"C10","T","DSN1",,,,,21)=1,"changed: alone now"
  call order a,"C10","T","ABC",,,,,7; call order a,"C10","T","ABC",,,,,9; call order b,"C10","T","ABC",,,,,8; text=""; n=""; w=0; do while order(a,"C13","T",n,,,100,,w)=0; c0=a~cpu; n=c0~peek(8192,c0~peek(3872,4)~c2d); w=c0~peek(3876,4)~c2d; text=text n"/"w"/"answer(a); end
  call check text==" ABC/7/0 ABC/9/0 DSN1/11/1","all my locks, one after the other:" text
  call order a,"C02","Q",,2,,,3; call order a,"C20","Q","K1",,"ONE",,1; call order a,"C20","Q","K2",,"TWO",,1; call order a,"C20","Q",,128,"FIRST",,1
  call check order(a,"C20","Q",,,"X",,1)=3 & reason(a)=3,"a full list"; call check order(b,"C20","Q","K1",64,"UNO",,1)=0 & answer(b)=3,"an entry replaced under its name"
  call check order(b,"C22","Q","K1",,,100,1)=0 & b~cpu~peek(8192,3)=="UNO","read by name"; call check order(b,"C21","Q",,,,2,1)=2 & b~cpu~peek(3872,4)~c2d=5,"too little room: nothing is taken, and the length is told"
  call check order(b,"C21","Q",,,,100,1)=0 & b~cpu~peek(8192,5)=="FIRST","the one put in front comes first"; call check order(b,"C23","Q","K1",,,,1)=0 & order(b,"C23","Q","K1",,,,1)=1,"deleted by name, once"
  do x over .array~of(a,b,c); call order x,"C01","",,64; end; call check order(a,"C04","",,,,,2)=0 & order(b,"C01","")=0 & answer(b)=7 & b~cpu~peek(3872,4)~c2d=4 & order(b,"C01","")=0 & b~cpu~peek(3872,4)~c2d=0,"a signal; who is there, and the news once"
  call order c,"C01","",,32; call order b,"C01",""; call check answer(b)=3,"one has left, two are present"
  call check order(a,"C05","",,,,,1)=-6,"nobody cuts himself off"; call check order(a,"C77","L")=3 & reason(a)=2 & order(a,"C0F","")=-6,"an order that is none"
  y=a~cpu~coupling~couple(a~cpu,3089,3844); call check y=-6,"a block that does not stand on a doubleword"
  t1=a~cpu~peek(3880,8); call order a,"C01",""; t1=a~cpu~peek(3880,8); call order b,"C01",""; t2=b~cpu~peek(3880,8); call order a,"C01",""; t3=a~cpu~peek(3880,8); call check t1<<t2 & t2<<t3,"every order has a later time than the one before it, on whichever machine"
  m=machine(plex,.array~of("DIAGNOSE 1,0,X'C01'","LPSW X'7F8'")); m~cpu~loadPsw("0001000000001000"x); plex~run(100); call check m~cpu~peek(42,2)~c2d=2,"not for a program in the problem state"
  s=.S370Machine~new; s~cpu~load(4096,"83100C01"x); s~cpu~setGpr(1,1024); s~cpu~loadPsw("0000000000001000"x); call check s~cpu~run(1)="LIMIT" & s~cpu~peek(1039,1)=="04"x & s~cpu~pswString~subchar(5)~c2d%16//4=3,"a machine without a sysplex says so when it is asked"
  s=.S370Machine~new; s~cpu~load(4096,"8310000C"x); s~cpu~loadPsw("0000000000001000"x); call check s~cpu~run(5)="REFUSED","and refuses the rest as before"
  return

/* 6 - frozen and thawed in the middle of everything */
frozen: procedure expose blocks bad image
  do round=1 to 2
    v=.S370Volume~new(image); plex=.S370Sysplex~new; p=.array~of("LPSW X'7F0'"); m=.array~new; do i=1 to 3; m~append(machine(plex,p,v)); end
    if round=1 then do
      call order m[1],"C02","L",,1; call order m[1],"C10","L","0A20FF"x,128; call order m[2],"C10","L","0A20FF"x,192; call order m[3],"C10","L","MINE"; call order m[1],"C02","Q",,2; call order m[1],"C20","Q","K",,"0A0D"x"DATA",,7; call order m[2],"C24","Q",,,,,8
      call order m[1],"C02","C",,3; c=m[2]~cpu; c~load(3840,"C       "||copies("00"x,8)||d2c(1792,4)||d2c(0,4)||d2c(64,4)||copies("00"x,20)); c~coupling~couple(c,x2d("C03"),3840); call order m[2],"C30","C","BLK",,,4096,9; call order m[1],"C31","C","OTHER",,"XYZ"
      m[2]~channels~start(400,m[2]~cpu,m[2]~cpu~now); m[2]~channels~device("0190")~execute(180,"",24); call order m[3],"C01","",,64; call order m[1],"C05","",,,,,3; t=plex~time; .S370State~savePlex(plex,image".ice"); iterate; end
    .S370State~loadPlex(plex,image".ice"); call check plex~alive=3 & plex~presence=0 & plex~member(3)~fenced,"thawed: who was cut off still is"
    call check order(m[1],"C10","L","MINE",192)=2 & answer(m[1])=4,"what he left behind is still kept"; call check m[1]~channels~device("0190")~barred & \m[2]~channels~device("0190")~barred,"the disk is still reserved by member 2"
    call order m[1],"C11","L","0A20FF"x; call check order(m[2],"C10","L","0A20FF"x,192)=0,"a lock passes to the one who waited for it before the frost"
    call check order(m[2],"C22","Q",,,,50,7)=0 & m[2]~cpu~peek(8192,6)=="0A0D"x"DATA","an entry of a list"; plex~member(2)~news=0; call order m[1],"C20","Q",,,"X",,8; call check plex~member(2)~news=2,"and who watches"
    call check order(m[2],"C30","C","OTHER",,,50,10)=0 & m[2]~cpu~peek(8192,3)=="XYZ","a block in the cache"; call order m[1],"C31","C","BLK"; call check answer(m[1])=1 & bitand(m[2]~cpu~peek(1793,1),"40"x)=="00"x,"and whose copy is old"
  end
  do i over .array~of("",".1",".2",".3"); call SysFileDelete image".ice"i; end; return

image: procedure
  use arg to; h="CKD_C370"||"02000000"x||"00F00000"x||"90"x; h=h~left(1024,"00"x)~overlay("01000000"x,517)~overlay("0A000000"x,553)~overlay("01"x,557)
  t="0000000000"x||"0000000000000008"x||copies("00"x,8)||"0000000003040050"x||"E5D6D3F1"x||.S370Text~toEbcdic("VOL1PLEX01")~left(80,"40"x)||copies("FF"x,8)
  h=h||(1028)~d2c(4)~reverse||((3076)~d2c(4)~reverse||d2c(t~length,2)~reverse||"0000"x)~left(2048,"00"x)||t
  f=.stream~new(to); f~open("write replace"); f~charout(h); f~close; return
::options digits 20
::requires "S370Machine.cls"
::requires "S370Dasd.cls"
::requires "S370Sysplex.cls"
::requires "S370State.cls"
::requires "S370Bare.cls"
