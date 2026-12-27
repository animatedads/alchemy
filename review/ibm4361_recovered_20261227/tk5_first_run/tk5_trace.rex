/* IPL a volume on the 4361, record every instruction after the storage clear, stop at the first refusal.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
parse arg path unit volser from limit logf tracef .
media=.IBM370CCKDMedia~new(path,volser,"UNVERIFIED")
dev=.IBM3330Device~new(x2d(unit),media); m=.IBM4361Machine~new(16*1024*1024)
m~powerOn; m~attachDevice(dev); m~initialProgramLoad(x2d(unit))
tr=.nil; b=.mutablebuffer~new; k=0; cpu=m~cpu; st=m~storage; from=x2d(from); w=0
signal on syntax name stopped
do n=1 to limit
  ia=cpu~psw~instructionAddress
  if tr==.nil then if ia=from then do; tr=.stream~new(tracef); tr~open("write replace"); call lg "TRACING FROM TICK" n; end
  if tr\==.nil then do
    b~append(d2x(ia,6) st~fetchHex(ia,2) || "0a"x); k=k+1
    if k//500=0 then do; tr~charout(b~string); b~setBufferSize(0); end
    if k//10000=0 then call lg "TRACED" k "IA" d2x(ia,6) "SEC" time("E")
  end
  r=m~tick
  if r="WAIT" then do; w=w+1; if w>5000 then leave; else iterate; end
  if r\="OK" then leave
end
stopped:
if tr\==.nil then do; tr~charout(b~string); tr~close; end
if condition("C")="SYNTAX" then do; o=condition("O"); call lg "REFUSED" o~code o~message; end
call lg "END" r "TRACED" k "PSW" cpu~psw~rawHex "NEXT" st~fetchHex(cpu~psw~instructionAddress,6)
x=""; do g=0 to 15; v=cpu~gpr(g); if v<0 then v=v+4294967296; x=x "R"g"="d2x(v,8); end; call lg x
exit
lg: procedure expose logf
  o=.stream~new(logf); o~open("write append"); o~lineout(arg(1)); o~close; return
::requires "IBM4361.cls"
::requires "IBM370DASD.cls"
