/* IPL a volume on the 4361 and run to the first stop.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
parse arg path unit volser limit logf .
if limit="" then limit=200000
media=.IBM370CCKDMedia~new(path,volser,"UNVERIFIED")
call lg "MEDIA" volser "type" media~deviceType "heads" media~heads "cyls" media~cylinders "trk" media~trackSize
dev=.IBM3330Device~new(x2d(unit),media)
m=.IBM4361Machine~new(16*1024*1024)
m~powerOn; m~attachDevice(dev)
signal on syntax name stopped
m~initialProgramLoad(x2d(unit))
call lg "IPL" m~machinePhase "PSW" m~cpu~psw~rawHex "CCHHR" dev~cylinder"/"dev~head"/"dev~record
ring=.queue~new; t=time("E"); n=0
do n=1 to limit
  ia=m~cpu~psw~instructionAddress
  ring~queue(d2x(ia,6) m~storage~fetchHex(ia,6) m~cpu~psw~rawHex)
  if ring~items>12 then ring~pull
  r=m~tick
  s=r
  if n//1000=0 then call lg "AT" n "IC" m~cpu~instructionCount "IA" d2x(m~cpu~psw~instructionAddress,6) "SEC" time("E")
  if s<>"OK" then do; call lg "STOP" s; leave; end
end
stopped:
if condition("C")="SYNTAX" then do; o=condition("O"); call lg "SYNTAX" o~code o~message "line" o~position "of" o~package~name; end
call lg "TICKS" n "ICOUNT" m~cpu~instructionCount "SECONDS" time("E")
call lg "PSW" m~cpu~psw~rawHex "EC" m~cpu~psw~ecMode
x=""; do g=0 to 15; x=x "R"g"="d2x(m~cpu~gpr(g),8); end; call lg x
do l over ring; call lg "  " l; end
exit
lg: procedure expose logf
  o=.stream~new(logf); o~open("write append"); o~lineout(arg(1)); o~close; return
::requires "IBM4361.cls"
::requires "IBM370DASD.cls"
