/* can_length.rex FILE - lengths of random CAN frames as the model counts them, for can_length.py.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg file; call random 0,1,7; out=.stream~new(file); out~open("write replace"); p=.Probe~new(.nil,1,"")
do 3000
  if random(1) then id=d2x(random(0,2047),3); else id=d2x(random(0,8191),4)~right(4,"0")d2x(random(0,65535),4)
  n=random(0,8); if random(5)=0 then t=id"#R"n
  else do; t=id"#"; do n; if random(3)=0 then t=t||word("00 FF",random(1,2)); else t=t||d2x(random(0,255),2); end; end
  out~lineout(t p~bits(t) p~back(t))
end
out~close
::class Probe subclass Stm32Can
::method bits; use arg t; return self~frameBits(self~frameOf(t))
::method back; use arg t; return self~textOf(self~frameOf(t))
::requires "Stm32Buses.cls"
::options digits 45
