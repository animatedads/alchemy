/* Configuration object, connections and panel, without a guest system and without files of others.  rexx test_devices.rex
   A small program of our own is loaded from cards; it writes a panel, waits for ENTER, prints what was typed and stops.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
bad=0; dir="/tmp/s370dev"random(1,99999); call SysMkDir dir
c=.S370Configuration~new("SMALL"); c~folders["deck"]=dir; c~folders["spool"]=dir
c~add("display","00C0-00C1","model=3279-S3G connect=panel:")~add("reader","000C","connect=deck:p.deck")~add("printer","000E","connect=spool:out.txt")~add("printer","000F")
call check c~check~items=0,"a sound configuration has nothing to complain of"
call check c~advice~items=1 & c~advice[1]~pos("000F")=1,"the unconnected printer is pointed out"
call write dir"/c.conf",c~asText; call check .S370Configuration~read(dir"/c.conf")~asText==c~asText,"written and read again it is the same"
signal on syntax name wrong; x=.S370Configuration~new~add("toaster","0001"); call check 0,"an unknown kind is refused"; signal more
wrong: call check (condition("O")~message condition("O")~additional~makestring)~pos("toaster")>0,"an unknown kind is refused by name"
more: signal off syntax
/* the program, at 400: SIO 0C0; wait for device end; wait for attention; read; print; stop */
image=copies("00"x,4096)
image=put(image,x2d(400),x2c("D20300480500"||"9C0000C0"||"9D0000C0"||"4770040A"||"82000510"))                 /* writes the panel, then waits */
image=put(image,x2d(440),x2c("D20300480504"||"9C0000C0"||"9D0000C0"||"4770044A"||"D20300480508"||"9C00000E"||"9D00000E"||"4770045C"||"82000520"))
image=put(image,x2d(500),x2c("00000580000005A0000005C00000000001020000000000000000000000000000")||copies("00"x,0))
image=put(image,x2d(510),x2c("8002000000000440"))                                                             /* wait with channel 0 open; the interruption goes on at 440 */
image=put(image,120,x2c("0000000000000440"))                                                                  /* input-output new PSW */
image=put(image,x2d(520),x2c("0002000000000AAA"))
screen="C3"x||"114040"x||"1DF8"x||.S370Text~toEbcdic("YOUR NAME")||"1D40"x||"13"x
image=put(image,x2d(580),x2c("05000600200000"d2x(screen~length,2))); image=put(image,x2d(600),screen)
image=put(image,x2d(5A0),x2c("0600070020000028")); image=put(image,x2d(5C0),x2c("0900070620000014")); image=put(image,x2d(700),copies("40"x,64))
/* cards: a loader of channel commands, then the image from 400 on */
first=x2c("0000000000000400")||x2c("0200080060000050")||x2c("0800080000000000"); chain=""; do a=x2d(400) to x2d(710) by 80; chain=chain||"02"x||d2c(a,3)||"60000050"x; end
chain=chain||"02"x||d2c(120,3)||"20000008"x
first=x2c("0000000000000400")||x2c("0200090060000050")||x2c("0800090000000000")                    /* the second card brings the third behind itself */
cards=first~left(80,"00"x)||x2c("0200095060000050")||chain~left(72)||chain~substr(73)~left(80,"00"x)
do a=x2d(400) to x2d(710) by 80; cards=cards||image~substr(a+1,80); end; cards=cards||image~substr(121,8)~left(80,"00"x)
call write dir"/p.deck",cards
m=.S370Configuration~read(dir"/c.conf")~build; d=m~channels~device("00C0"); m~connection("00C0")~on=.true
m~load("000C"); why=m~run(10000); call check why="IDLE" | why="WAIT","the program waits for a person ("why m~cpu~reason m~cpu~pswString~c2x")"
call check d~panel~has("YOUR NAME"),"its panel is there"
call check d~panel~typeHere("ANNA"),"the cursor is in the input field"
/* frozen with the panel switched on, half a line on the printer and a command typed ahead; thawed in another machine */
m~connection("000E")~line("HALF A LINE"); old=m~connection("000E")~keep; .S370State~save(m,dir"/on.state"); m=.S370Configuration~read(dir"/c.conf")~build; d=m~channels~device("00C0"); before=d~connected
.S370State~load(m,dir"/on.state"); call check \before & d~connected & m~connection("00C0")~on==.true & d~panel~has("ANNA"),"a panel that was on is on again, with what was typed"
call check m~connection("000E")~keep==old & old~pos("HALF A LINE")>0,"half a printed line is kept"; m~connection("000E")~resume(""); d~press("ENTER"); why=m~run(10000)
call check m~cpu~pswString~right(2)~c2x="0AAA","the program came to its end ("why m~cpu~reason m~cpu~pswString~c2x")"
m~connection("000E")~page; call check read(dir"/out.txt")~pos("ANNA")>0,"what was typed is on the printer"
/* programmed symbols: one symbol, 9 by 16, in plane 1 and plane 2 */
p=d~panel; r=p~write("F3"x||"0005"x||"01FF02"x~left(3)); call check r~left(1)=="88"x & r~pos("8185"x)>0,"the 3279-S3G answers a query and names its symbol sets"
f=x2c("0641"||"F0"||"41"||"02")||x2c("8001"||copies("80",15)||"FF"); r=p~write("F3"x||d2c(f~length+2,2)||f); g=p~graphics~symbolSet("F0"x)["41"][0]
call check g[1]=="110000000" & g[16]=="111111111" & g[2]=="010000000","a symbol is unpacked to its dots"
/* what disks say about themselves. The three answers of the witness, in the fields that are the same: device, class, size, track, formula, logs, record 0 */
do x over .array~of("3390 1114 339002 2026045900 0FE000E5A205940222130906740459000F 2626 DFEE 00000459","3380 886 338002 200E037500 0FDE00BB600440012001EC00EC0375000F 0E0E BB74 00000375","3390 1113 339002 2026045900 0FE000E5A2059402221309067400000000 2626 DFEE 00000459","3390 3340 339002 20260D0B00 0FE000E5A205940222130906740D0B000F 2626 DFEE 00000D0B")
  parse var x type cylinders unit class rest logs zero many; r=.S370Disk~new(.PaperVolume~new(type,cylinders))~execute(100,"",64); s=r[2]
  call check r[1]=12 & s~length=64 & s~substr(4,3)~c2x==unit & s~substr(11,22)~c2x==class||rest & s~substr(41,2)~c2x==logs & s~substr(45,2)~c2x==zero & s~right(4)~c2x==many,"a" type "of" cylinders "cylinders describes itself:" s~c2x
end
r=.S370Disk~new(.PaperVolume~new("3350",560))~execute(100,"",64); call check r[1]=14,"a 3350 does not know that command"
/* a screen without fields: one types anywhere, and only the characters go out */
p=.S370Panel~new("3278-2"); call check p~type(1,1,"KEBR"),"without fields one can type"; call check p~readModified("7D"x,0)~c2x=="7D40C4D2C5C2D9","no order in it:" p~readModified("7D"x,0)~c2x; call check p~has("KEBR"),"it is on the screen"
q=.S370Panel~new("3278-2"); q~take("7D40C4D2C5C2D9"x); call check q~has("KEBR"),"and comes from a real terminal in the same way"; q~blank; call check \q~has("KEBR"),"the kept text goes with the screen"
/* a terminal over TN3270, with the client of the Terminal Machine */
port=random(20000,29999); c=.S370Configuration~new("NET"); c~add("display","00C0-00C1","model=3278-2 connect=tn3270:"port); m=c~build; t=.TN3270LiveSession~new(.TcpTerminalTransport~new("127.0.0.1",port),.TN3270Wire~new(,.TN3270TelnetProfile~new("IBM-3278-2-E@00C1"))); r=t~open
do 40; m~poll; r=t~pumpOnce(0.02); end; call check t~wire~model~text(t~wire~stream~codepage)~pos("DISPLAY 00C1 IS CONNECTED")>0 & m~channels~device("00C1")~connected & \m~channels~device("00C0")~connected,"a terminal gets the display it asks for"
t~transport~close; do 5; m~poll; call SysSleep 0.02; end; call check \m~channels~device("00C1")~connected,"a terminal that has gone is gone"; m~close
call SysFileTree dir"/*","x.","FO"; do i=1 to x.0; call SysFileDelete x.i; end; call SysRmDir dir
say word("PASS FAIL",1+(bad>0)); exit bad>0
check: procedure expose bad; use arg ok,what; if ok then return; bad=bad+1; say "NOT SO:" what; return
put: procedure; use arg s,at,b; return s~overlay(b,at+1)
write: procedure; use arg f,s; o=.stream~new(f); o~open("write replace"); o~charout(s); o~close; return
read: procedure; use arg f; o=.stream~new(f); o~open("read"); s=o~charin(1,o~chars); o~close; return s
::class PaperVolume
::attribute type
::attribute cylinders
::attribute path
::method init; use arg t,c; self~type=t; self~cylinders=c; self~path="paper"
::method heads; if self~type=3350 then return 30; return 15
::method track; return .array~new
::requires "S370State.cls"
::requires "S370Dasd.cls"
::requires "S370Configuration.cls"
::requires "TN3270LiveSession.cls"
::requires "TerminalTransport.cls"
