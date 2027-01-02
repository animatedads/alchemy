/* AvrParts.cls - the peripherals of the ATmega family: ports, timers with PWM and capture, serial ports, the converter, pin
 * interrupts, SPI, EEPROM and the watchdog.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * From the data sheets DS40002061 and DS40002211.  What a part does not do is refused by name when a program asks for it. */
::requires "SocDevice.cls"
::options digits 45

::class AvrParts public                    /* which class is which part */
::constant module_version "0.1-dev7"
::constant module_lastChanged "2026-12-24"
::method part class
  use arg soc,kind,number,words
  select case kind
    when "timer" then return .AvrTimer~new(soc,number,words)
    when "usart" then return .AvrUsart~new(soc,number,words)
    when "adc" then return .AvrAdc~new(soc,number,words)
    when "extint" then return .AvrExtInt~new(soc,number,words)
    when "pinchange" then return .AvrPinChange~new(soc,number,words)
    when "spi" then return .AvrSpi~new(soc,number,words)
    when "eeprom" then return .AvrEeprom~new(soc,number,words)
    when "watchdog" then return .AvrWatchdog~new(soc,number,words)
    when "port" then return .AvrPort~new(soc,number,words)
    when "store" then return .AvrStore~new(soc,number,words)
    otherwise return .nil
  end

::class AvrSoc public subclass SocDevice
::constant module_version "0.1-dev7"
::constant module_lastChanged "2026-12-24"
::method init
  expose overrides
  use arg file,options=.nil
  have=.false
  do p over file~parts; if p[1]=="port" then have=.true; end
  if \have then do
    do c over file~value("ports")~makearray(" "); file~parts~append(.array~of("port",c,"")); end
    file~parts~append(.array~of("store",0,"SMCR MCUSR MCUCR GPIOR0 GPIOR1 GPIOR2 PRR PRR0 PRR1 CLKPR OSCCAL DIDR0 DIDR1 DIDR2 XMCRA XMCRB"))
  end
  self~init:super(file,.AvrParts,options)
  overrides=.array~new; self~put("ee.ready",1)
  do p over self~parts; if p~isA(.AvrTimer) then overrides~append(p); end
::method stateSchemaName class
  return "AVR_IO/1"
::method onlyThatBit                       /* SBI on a register of flags touches the one flag */
  use arg n
  return n~left(4)=="TIFR" | n=="EIFR" | n=="PCIFR" | n~left(3)=="PIN"
::method isPin
  expose known
  use arg pin
  if \var("KNOWN") then do
    known=.set~new
    do c over self~file~value("ports")~makearray(" ")
      r=self~file~named("DDR"c)
      do b=0 to 7; if r~bits[b+1]\=="-" then known~put("P"c||b); end
    end
    do p over self~parts; if p~isA(.AvrAdc) then do c over p~channels; known~put(c); end; end
  end
  return known~hasIndex(pin)
::method drives
  use arg pin
  if pin~left(1)\=="P" then return .false
  return self~get("DDR"pin~substr(2,1))%2**pin~substr(3)//2=1
::method driven
  expose overrides
  use arg pin
  do t over overrides
    v=t~drivesPin(pin)
    if v\==.nil then return v
  end
  return self~get("PORT"pin~substr(2,1))%2**pin~substr(3)//2
::method pulledUp
  use arg pin
  if pin~left(1)\=="P" then return .false
  return self~get("PORT"pin~substr(2,1))%2**pin~substr(3)//2=1 & self~get("MCUCR")%16//2=0
::method bit
  use arg a,b
  r=self~file~at(a)
  if r\==.nil then if r~name~left(3)=="PIN" then do
    pin="P"r~name~substr(4,1)||b
    if self~isPin(pin) then if self~level(pin)==.nil then self~machine~note("FLOATING_PIN","reads" pin", and nothing drives it: no pull-up, nothing connected. It is taken as 0 here; the real pin picks up whatever is in the air.")
  end
  return self~bit:super(a,b)
::method outputNames                       /* pins that the program drives */
  a=.array~new
  do c over self~file~value("ports")~makearray(" ")
    do b=0 to 7; if self~get("DDR"c)%2**b//2=1 then a~append("P"c||b); end
  end
  return a
::method pinRegister
  use arg pin,key,old,new
  if key\==("PORT"pin~substr(2,1)) & key\==("DDR"pin~substr(2,1)) then return .false
  p=2**pin~substr(3)
  return old%p//2\=new%p//2
::method timerPin                          /* for moves: a timer changes one of its outputs */
  use arg timer,x,level
  timer~keep("l"||x,level); self~moved
::method flagOn                            /* some flags also start the converter */
  use arg n,mask
  old=self~get(n); self~flagOn:super(n,mask); new=band(self~get(n),255-old,1)
  if new>0 then if n~left(4)=="TIFR" then do; a=self~partOf(.AvrAdc,0); if a\==.nil then a~flagRose(n,new,self~now); end
::method quietly                           /* for moves: a value goes in, the pins are compared before and after */
  use arg n,v
  self~put(n,v)
::method peek
  use arg n
  if n~left(3)=="PIN" then return self~partOf(.AvrPort,n~substr(4))~reading(n)
  if n~left(4)=="TCNT" then return self~partOf(.AvrTimer,n~substr(5,1))~look(n,self~now)
  return self~get(n)

/* registers that are only remembered */
::class AvrStore subclass SocPart
::method init
  expose names
  use arg soc,number,words
  self~init:super(soc,number); names=words~makearray(" ")
::method mine
  expose names
  a=.array~new
  do n over names; if self~soc~file~named(n)\==.nil then a~append(n); end
  return a
::method written
  use arg name,old,new
  if name=="CLKPR" then if new\=128 & new\=0 then call fault "NOT_MODELLED","divides the clock of the chip (CLKPR)","Give --hertz the clock that results: everything counts in clocks here."
  if name=="MCUCR" then if new//4>0 then call fault "NOT_MODELLED","moves the interrupt vectors to the boot section (IVSEL)"
  if name=="MCUSR" then return band(old,new,1)
  return new

::class AvrPort subclass SocPart
::method mine
  n=self~number
  return .array~of("PORT"n,"DDR"n,"PIN"n)
::method pins private
  use arg mask
  a=.array~new
  do b=0 to 7; if mask%2**b//2=1 then a~append("P"self~number||b); end
  return a
::method reading
  use arg name
  if name~left(3)\=="PIN" then return .nil
  v=0
  do b=0 to 7
    x=self~soc~level("P"self~number||b)
    if x==1 then v=v+2**b
  end
  return v
::method written
  use arg name,old,new
  s=self~soc
  if name~left(3)=="PIN" then do             /* a 1 turns the output round */
    p="PORT"self~number; s~moves(self~pins(new),"quietly",.array~of(p,bxor(s~get(p),new,1)))
    return 0
  end
  if old\=new then s~moves(self~pins(bxor(old,new,1)),"quietly",.array~of(name,new))
  return new

/* ---------- timers ---------- */
/* state: c the count, up its direction, s the clock it was right at, o where the prescaler began, A B C the compare values in use,
 * h the high byte on its way, lA lB lC the levels of the outputs */
::class AvrTimer subclass SocPart
::method init
  expose n max channels pinOf clockPin capturePin scale enableNames flagNames
  use arg soc,number,words
  self~init:super(soc,number); n=number; max=2**words~word(1)-1
  if words~word(2)="async" then scale=.array~of(0,1,8,32,64,128,256,1024)
  else scale=.array~of(0,1,8,64,256,1024,"fall","rise")
  channels=.array~new; pinOf=.directory~new; clockPin=""; capturePin=""
  do i=3 to words~words
    parse value words~word(i) with k "=" p
    if k="clock" then clockPin=p
    else if k="capture" then capturePin=p
    else do; channels~append(k); pinOf[k]=p; end
  end
::method mine
  expose n max channels
  a=.array~of("TCCR"n"A","TCCR"n"B","TIFR"n,"TIMSK"n,"GTCCR")
  if max=255 then do; a~append("TCNT"n); do c over channels; a~append("OCR"n||c); end; end
  else do
    a~append("TCCR"n"C"); a~append("TCNT"n"L"); a~append("TCNT"n"H"); a~append("ICR"n"L"); a~append("ICR"n"H")
    do c over channels; a~append("OCR"n||c"L"); a~append("OCR"n||c"H"); end
  end
  if n=2 then a~append("ASSR")
  return a
::method sources
  expose n max channels
  a=.array~of(.array~of("TIMER"n"_OVF","TIFR"n,0,"TIMSK"n,0,1)); i=0
  do c over channels; i=i+1; a~append(.array~of("TIMER"n"_COMP"c,"TIFR"n,i,"TIMSK"n,i,1)); end
  if max>255 then a~append(.array~of("TIMER"n"_CAPT","TIFR"n,5,"TIMSK"n,5,1))
  return a
::method wakes
  use arg mode
  return mode=0
::method slept
  use arg k
  self~keep("o",self~kept("o",0)+k); self~keep("s",self~kept("s",0)+k)
::method compare private                   /* the register of a channel as written */
  expose n max
  use arg c
  if max=255 then return self~soc~get("OCR"n||c)
  return self~soc~get("OCR"n||c"L")+256*self~soc~get("OCR"n||c"H")
::method mode private                      /* array: kind (up, dual), top, when compare values load (now, top, bottom), when TOV (max, top, bottom), pwm */
  expose n max
  a=self~soc~get("TCCR"n"A")//4; b=self~soc~get("TCCR"n"B")
  if max=255 then select case a+4*(b%8//2)
    when 0 then return .array~of("up",255,"now","max",.false)
    when 1 then return .array~of("dual",255,"top","bottom",.true)
    when 2 then return .array~of("up",self~compare("A"),"now","max",.false)
    when 3 then return .array~of("up",255,"bottom","top",.true)
    when 5 then return .array~of("dual",self~kept("A",0),"top","bottom",.true)
    when 7 then return .array~of("up",self~kept("A",0),"bottom","top",.true)
    otherwise call fault "NOT_MODELLED","timer" n "is set to a mode the manual reserves"
  end
  icr=self~soc~get("ICR"n"L")+256*self~soc~get("ICR"n"H")
  select case a+4*(b%8//4)
    when 0 then return .array~of("up",65535,"now","max",.false)
    when 1 then return .array~of("dual",255,"top","bottom",.true)
    when 2 then return .array~of("dual",511,"top","bottom",.true)
    when 3 then return .array~of("dual",1023,"top","bottom",.true)
    when 4 then return .array~of("up",self~compare("A"),"now","max",.false)
    when 5 then return .array~of("up",255,"bottom","top",.true)
    when 6 then return .array~of("up",511,"bottom","top",.true)
    when 7 then return .array~of("up",1023,"bottom","top",.true)
    when 8 then return .array~of("dual",icr,"bottom","bottom",.true)
    when 9 then return .array~of("dual",self~kept("A",0),"bottom","bottom",.true)
    when 10 then return .array~of("dual",icr,"top","bottom",.true)
    when 11 then return .array~of("dual",self~kept("A",0),"top","bottom",.true)
    when 12 then return .array~of("up",icr,"now","max",.false)
    when 14 then return .array~of("up",icr,"bottom","top",.true)
    when 15 then return .array~of("up",self~kept("A",0),"bottom","top",.true)
    otherwise call fault "NOT_MODELLED","timer" n "is set to a mode the manual reserves"
  end
::method topIsIcr private
  expose n max
  if max=255 then return .false
  w=self~soc~get("TCCR"n"A")//4+4*(self~soc~get("TCCR"n"B")%8//4)
  return wordpos(w,"8 10 12 14")>0
::method divider private                   /* clocks for one count, 0 standing, or an edge of the clock pin */
  expose n scale
  return scale[self~soc~get("TCCR"n"B")//8+1]
::method action private                    /* the COM bits of a channel */
  expose n channels
  use arg c
  return self~soc~get("TCCR"n"A")%4**(4-channels~index(c))//4
::method drivesPin                         /* its level when this timer has taken a pin over, else .nil */
  expose channels pinOf
  use arg pin
  do c over channels
    if pinOf[c]==pin then if self~active(c) then return self~kept("l"c,0)
  end
  return .nil
::method active private
  use arg c
  a=self~action(c)
  if a=0 then return .false
  if a>1 then return .true
  m=self~mode
  if \m[5] then return .true
  if c\=="A" then return .false              /* toggling in PWM: only channel A, and only when it is not the top */
  return \self~fixedTop
::method fixedTop private
  expose n max
  a=self~soc~get("TCCR"n"A")//4; b=self~soc~get("TCCR"n"B")
  if max=255 then return b%8//2=0
  return wordpos(a+4*(b%8//4),"9 11 14 15")=0
/* counting: k ticks from now on, with everything that happens on the way */
::method ticks private
  use arg from,to,div
  o=self~kept("o",0)
  return (to-o)%div-(from-o)%div
::method distance private                  /* ticks until the count leaves the next value where something happens; and that value */
  expose channels max
  use arg c,up,m
  top=m[2]
  if up then do
    v=top; if c>top then v=max
    do x over channels; w=self~inUse(x,m); if w>=c then if w<v then v=w; end
    return .array~of(v-c+1,v)
  end
  v=0
  do x over channels; w=self~inUse(x,m); if w<=c then if w>v then v=w; end
  return .array~of(c-v+1,v)
::method inUse private
  use arg x,m
  if m[3]=="now" then return self~compare(x)
  return self~kept(x,0)
::method run private
  expose n channels max
  use arg k
  m=self~mode; top=m[2]; c=self~kept("c",0); up=self~kept("up",1); flags=0; load=.false
  if m[1]=="up" then up=1
  if m[1]=="dual" & top<1 then do; self~keep("c",0); return; end
  if top=0 & c=0 then do
    f=1; i=0
    do x over channels; i=i+1; if self~inUse(x,m)=0 then f=f+2**i; end
    if m[4]=="max" then f=f-1
    if k>0 then self~soc~flagOn("TIFR"n,f)
    return
  end
  idle=.true
  do x over channels; if self~active(x) then idle=.false; end
  round=top+1; if m[1]=="dual" then round=2*top
  if idle then if k>4*round then if c<=top then if m[3]=="now" then k=k//round+2*round        /* whole rounds change nothing any more */
  do while k>0
    d=self~distance(c,up,m)
    if k<d[1] then do
      if up then c=c+k; else c=c-k
      leave
    end
    k=k-d[1]; v=d[2]; i=0
    do x over channels
      i=i+1
      if self~inUse(x,m)=v then do; flags=bor(flags,2**i,1); self~matched(x,up,m,v,top); end
    end
    if up then do
      if v=top then do
        if m[1]=="dual" then do; up=0; c=top-1; if m[3]=="top" then load=.true; end
        else do; c=0; if m[4]=="top" then flags=bor(flags,1,1); if m[3]=="bottom" then load=.true; self~bottom(m); end
        if self~topIsIcr then flags=bor(flags,32,1)
        if v=max & m[4]=="max" then flags=bor(flags,1,1)
      end
      else if v=max then do; c=0; if m[4]=="max" then flags=bor(flags,1,1); end
      else c=v+1
    end
    else do
      if v=0 then do; up=1; c=1; flags=bor(flags,1,1); if m[3]=="bottom" then load=.true; end
      else c=v-1
    end
    if load then do
      do x over channels; self~keep(x,self~compare(x)); end
      m=self~mode; top=m[2]; load=.false
      if m[1]=="dual" & top<1 then leave
    end
  end
  self~keep("c",c); self~keep("up",up)
  if flags>0 then self~soc~flagOn("TIFR"n,flags)
::method setPin private
  expose pinOf
  use arg x,level
  if self~kept("l"||x,0)=level then return
  self~soc~moves(.array~of(pinOf[x]),"timerPin",.array~of(self,x,level))
::method matched private                   /* a compare match at an output that is switched on */
  use arg x,up,m,v,top
  a=self~action(x)
  if a=0 then return
  if \self~active(x) then return
  l=self~kept("l"||x,0)
  if a=1 then new=1-l
  else if m[1]=="dual" then do
    new=(a=3); if \up then new=(a=2)
    if v=top then new=(a=2)                   /* equal to the top: always on; to 0: always off */
    if v=0 then new=(a=3)
  end
  else new=(a=3)
  self~setPin(x,new)
::method bottom private                    /* fast PWM: the outputs start again */
  expose channels
  use arg m
  if \m[5] then return
  do x over channels
    a=self~action(x)
    if a>1 then self~setPin(x,a=2)
  end
::method sync private                      /* right up to now */
  use arg now
  d=self~divider; from=self~kept("s",0)
  if d~datatype("W") then if d>0 then if now>from then do
    k=self~ticks(from,now,d)
    if k>0 then self~run(k)
  end
  self~keep("s",now)
::method due
  expose n channels
  use arg now
  d=self~divider
  if \d~datatype("W") | d==0 then return .nil
  if self~soc~get("TIMSK"n)=0 then if self~soc~get("TCCR"n"A")<16 then if \self~watched then return .nil
  m=self~mode
  if m[1]=="dual" & m[2]<1 then return .nil
  up=self~kept("up",1); if m[1]=="up" then up=1
  k=self~distance(self~kept("c",0),up,m)[1]
  s=self~kept("s",0); o=self~kept("o",0)
  return ((s-o)%d+k)*d+o
::method watched private                   /* does the converter start on this timer? */
  expose n
  a=self~soc~partOf(.AvrAdc,0)
  if a==.nil then return .false
  return a~startsOn("TIFR"n)
::method happen
  use arg at
  self~sync(at)
::method reading
  expose n max
  use arg name,now
  if name~left(4)=="TCNT" | name~left(4)=="TIFR" then self~sync(now)
  if max=255 then do
    if name~left(4)=="TCNT" then return self~kept("c",0)
    return .nil
  end
  if name=="TCNT"n"L" then do; c=self~kept("c",0); self~keep("h",c%256); return c//256; end
  if name=="ICR"n"L" then do; self~keep("h",self~soc~get("ICR"n"H")); return .nil; end
  if name=="TCNT"n"H" | name=="ICR"n"H" then return self~kept("h",0)
  return .nil
::method look                              /* the count for a debugger: nothing changes */
  expose max
  use arg name,now
  c=self~kept("c",0); d=self~divider; m=self~mode
  if d~datatype("W") then if d>0 then do
    k=self~ticks(self~kept("s",0),now,d); up=self~kept("up",1)
    if m[1]=="up" | up then c=c+k; else c=c-k
  end
  if max=255 then return c//256
  if name~right(1)=="L" then return c//256
  return c%256//256
::method written
  expose n max
  use arg name,old,new,now
  if name=="GTCCR" then do
    if new//2=1 & n\=2 | new%2//2=1 & n=2 then do; self~sync(now); self~keep("o",now); end
    if new>127 then call fault "NOT_MODELLED","holds the prescalers (TSM)"
    return 0
  end
  if name=="ASSR" then do; if new\=0 then call fault "NOT_MODELLED","runs timer 2 from a watch crystal (ASSR)"; return new; end
  self~sync(now)
  if name=="TIFR"n then return band(self~soc~get(name),255-new,1)             /* a 1 clears a flag */
  if max>255 & name~right(1)=="H" & name~left(4)\=="TCCR" then do; self~keep("h",new); return old; end
  if name=="TCCR"n"B" & max=255 | name=="TCCR"n"C" then do
    if new>63 then self~forced(new)
    if max=255 then return new//64
    return 0
  end
  return new
::method forced private                    /* FOC: a match without a match, outside PWM */
  expose channels
  use arg v
  m=self~mode
  if m[5] then return
  i=0
  do x over channels; if v%2**(7-i)//2=1 then self~matched(x,1,m,0,m[2]); i=i+1; end
::method after
  expose n max channels
  use arg name,now
  s=self~soc
  if max>255 & name~right(1)=="L" then do     /* the low byte takes the high byte with it */
    h=self~kept("h",0)
    if name=="TCNT"n"L" then self~counted(s~get(name)+256*h,now)
    else s~put(name~left(name~length-1)"H",h)
  end
  if name=="TCNT"n then self~counted(s~get(name),now)
  if name=="TCCR"n"B" | name=="TCCR"n"A" then self~keep("s",now)
  if self~mode[3]=="now" then do x over channels; self~keep(x,self~compare(x)); end
::method counted private
  use arg v,now
  self~keep("c",v); self~keep("s",now)
::method pinMoved
  expose n clockPin capturePin
  use arg pin,old,new,now
  if pin==clockPin then do
    d=self~divider
    if d=="fall" & new=0 | d=="rise" & new=1 then do; self~run(1); self~keep("s",now); end
  end
  if pin==capturePin then do
    if self~topIsIcr then return
    if self~soc~get("TCCR"n"B")%64//2\=new then return
    self~sync(now); c=self~kept("c",0); s=self~soc
    s~put("ICR"n"L",c//256); s~put("ICR"n"H",c%256); s~flagOn("TIFR"n,32)
  end
::method people
  expose n channels pinOf max
  a=.array~new; d=self~divider
  if d==0 then return a
  if \d~datatype("W") then return .array~of("timer" n "counts edges on its pin")
  m=self~mode; hz=self~soc~hertz/d; top=m[2]
  round=top+1; if m[1]=="dual" then round=2*top
  if round<1 then return a
  t="timer" n": counts at" people(hz) "Hz," word("up up-and-down",1+(m[1]=="dual")) "to" top", a round is" (round*d) "clocks," people(hz/round) "Hz"
  a~append(t)
  do x over channels
    if \self~active(x) then iterate
    c=self~action(x); v=self~inUse(x,m)
    if \m[5] | c=1 then do; a~append("  " pinOf[x] "(OC"n||x"): turns round at" v); iterate; end
    if m[1]=="dual" then on=min(v,top)/top; else on=min(v+1,top+1)/(top+1)
    if c=3 then on=1-on
    s=""; if \self~soc~drives(pinOf[x]) then s=", but the pin is not an output"
    a~append("  " pinOf[x] "(OC"n||x"): PWM" (100*on)~format(,2)"% at" people(hz/round) "Hz"s)
  end
  return a
::routine people private
  use arg x
  return x~format(,2)~strip("T","0")~strip("T",".")

/* ---------- serial port ---------- */
::class AvrUsart subclass SocPart
::method init
  expose n vector
  use arg soc,number,words
  self~init:super(soc,number); n=number; vector=words~word(1)
::method mine
  expose n
  return .array~of("UDR"n,"UCSR"n"A","UCSR"n"B","UCSR"n"C","UBRR"n"L","UBRR"n"H")
::method sources
  expose n vector
  return .array~of(.array~of(vector"_RX","UCSR"n"A",7,"UCSR"n"B",7,0),.array~of(vector"_UDRE","UCSR"n"A",5,"UCSR"n"B",5,0),.array~of(vector"_TX","UCSR"n"A",6,"UCSR"n"B",6,1))
::method frame                             /* clocks of one character */
  expose n
  s=self~soc; a=s~get("UCSR"n"A"); b=s~get("UCSR"n"B"); c=s~get("UCSR"n"C")
  if c>63 then call fault "NOT_MODELLED","sets USART" n "to a synchronous mode"
  bits=5+c%2//4; if b%4//2=1 then bits=9
  bits=bits+2+(c%8//2)+(c%32//2)
  each=16; if a%2//2=1 then each=8
  return bits*each*(1+s~get("UBRR"n"L")+256*(s~get("UBRR"n"H")//16))
::method reading
  expose n
  use arg name,now
  if name\=="UDR"n then return .nil
  q=self~kept("in","")
  if q=="" then return 0
  v=c2d(q~left(1)); self~keep("in",q~substr(2))
  if q~length=1 then self~soc~flagOff("UCSR"n"A",128)
  self~listen(now)
  return v
::method listen private                    /* the next character is on its way: the other end waits until the last one was taken */
  expose n
  use arg now
  if n\=0 then return
  if self~kept("rx","")\=="" | self~kept("in","")\=="" then return
  if self~soc~get("UCSR"n"B")%16//2=0 then return
  if self~soc~machine~environment~at("INPUT")=="" then return
  self~keep("rx",now+self~frame)
::method written
  expose n
  use arg name,old,new,now
  s=self~soc
  if name=="UCSR"n"A" then do
    v=old; if new%64//2=1 then v=band(v,191,1)
    return band(v,252,1)+new//4
  end
  if name\=="UDR"n then return new
  if s~get("UCSR"n"B")%8//2=0 then do; s~machine~note("USART_OFF","writes UDR"n "while the transmitter is off (TXEN"n"): nothing is sent"); return old; end
  if s~get("UCSR"n"A")%32//2=0 then do
    s~machine~note("USART_OVERRUN","writes UDR"n "while it is still full (UDRE"n "is 0): the character is lost")
    return old
  end
  if self~kept("tx","")=="" then self~send(new,now)
  else do; self~keep("wait",new); s~flagOff("UCSR"n"A",32); end
  return new
::method after
  expose n
  use arg name,now
  if name=="UCSR"n"B" then self~listen(now)
::method send private
  expose n
  use arg v,now
  self~keep("tx",now+self~frame)
  if n=0 then self~soc~machine~environment~print(d2c(v))
  else self~keep("sent",self~kept("sent","")d2c(v))
::method due
  t=self~kept("tx",""); r=self~kept("rx","")
  if t=="" then do; if r=="" then return .nil; return r; end
  if r=="" then return t
  return min(t,r)
::method happen
  expose n
  use arg at
  s=self~soc; t=self~kept("tx","")
  if t\=="" then if t<=at then do
    w=self~kept("wait",""); self~keep("tx","")
    if w=="" then s~flagOn("UCSR"n"A",64)
    else do; self~keep("wait",""); s~flagOn("UCSR"n"A",32); self~send(w,t); end
  end
  r=self~kept("rx","")
  if r\=="" then if r<=at then do
    self~keep("rx",""); c=s~machine~environment~take(1)
    if c\=="" then do; self~keep("in",self~kept("in","")c); s~flagOn("UCSR"n"A",128); end
  end
::method people
  expose n
  s=self~soc
  if s~get("UCSR"n"B")%8//4=0 then return .array~new
  bits=self~frame; c=s~get("UCSR"n"C"); each=16-8*(s~get("UCSR"n"A")%2//2)
  baud=s~hertz/(each*(1+s~get("UBRR"n"L")+256*(s~get("UBRR"n"H")//16)))
  a=.array~of("USART" n":" baud~format(,0) "baud")
  if self~kept("sent","")\=="" then a~append("  sent:" self~kept("sent")~translate(copies(".",32),xrange("00"x,"1F"x)))
  return a

/* ---------- analogue to digital ---------- */
::class AvrAdc subclass SocPart
::attribute channels get
::method init
  expose channels internal
  use arg soc,number,words
  self~init:super(soc,number)
  parse var words "internal=" internal " channels=" list
  channels=list~strip~makearray(",")
::method mine
  return .array~of("ADCSRA","ADCSRB","ADMUX","ADCL","ADCH")
::method sources
  return .array~of(.array~of("ADC","ADCSRA",4,"ADCSRA",3,1))
::method wakes
  use arg mode
  return mode<=1
::method trigger private                   /* what starts a conversion by itself: register and bit, "" for free running */
  t=self~soc~get("ADCSRB")//8
  return .array~of("","ACSR 4","EIFR 0","TIFR0 1","TIFR0 0","TIFR1 2","TIFR1 0","TIFR1 5")[t+1]
::method startsOn
  use arg register
  v=self~soc~get("ADCSRA")
  if v%32//2=0 | v<128 then return .false
  return self~trigger~word(1)==register
::method clock private
  p=self~soc~get("ADCSRA")//8
  return 2**max(1,p)
::method written
  use arg name,old,new,now
  if name~left(4)=="ADCS" & name\=="ADCSRB" then do
    if new%16//2=1 then new=band(new,239,1); else if old%16//2=1 then new=bor(new,16,1)          /* ADIF: a 1 clears it */
    if old%64//2=1 & new>127 then new=bor(new,64,1)                 /* ADSC cannot be taken back */
    if new<128 then do; self~keep("done",""); self~keep("first",1); new=band(new,191,1); end
    return new
  end
  if name=="ADCL" | name=="ADCH" then return old
  return new
::method after
  use arg name,now
  if name\=="ADCSRA" then return
  v=self~soc~get("ADCSRA")
  if v>127 & v%64//2=1 & self~kept("done","")=="" then self~start(now)
::method start private
  use arg now
  s=self~soc; mux=s~get("ADMUX")//32
  if s~file~bitNamed("MUX5")\==.nil then mux=mux+32*s~has("MUX5"); else mux=mux//16
  self~keep("mux",mux); s~flagOn("ADCSRA",64)
  long=13; if self~kept("first",1)=1 then long=25
  self~keep("first",0); c=self~clock
  self~keep("done",now-now//c+long*c)
::method due
  t=self~kept("done","")
  if t=="" then return .nil
  return t
::method happen
  expose channels internal
  use arg at
  s=self~soc; m=self~kept("mux",0); r=s~get("ADMUX")%64
  if s~file~bitNamed("MUX5")==.nil then do; if m>8 & m<14 then call fault "NOT_MODELLED","converts channel" m", which the manual reserves"; if m=14 then m="bandgap"; else if m=15 then m="ground"; else if m=8 then m="temperature"; end
  else do
    if m=30 then m="bandgap"; else if m=31 then m="ground"
    else if m>=32 & m<40 then m=m-24
    else if m>7 then call fault "NOT_MODELLED","converts a difference of two channels (MUX" m")"
  end
  if m=="temperature" then call fault "NOT_MODELLED","reads the temperature sensor of the chip"
  select
    when m=="bandgap" then mv=internal
    when m=="ground" then mv=0
    otherwise
      p=channels[m+1]; mv=s~at("volt."p)
      if mv==.nil then do
        l=.nil; if p~left(1)=="P" then l=s~level(p)
        if l==.nil then call fault "UNINITIALISED","converts" p "(channel" m"), and nothing is connected to it","Give the voltage: --pin" p"=2500mV, or in the debugger: pin" p "2500mV."
        mv=5000*l
      end
  end
  ref=5000
  if r=0 then do; ref=s~at("volt.AREF"); if ref==.nil then ref=5000; end
  if r=3 then do; ref=internal; if s~file~bitNamed("MUX5")\==.nil then ref=2560; end
  if r=2 then do; if s~file~bitNamed("MUX5")==.nil then call fault "NOT_MODELLED","sets a reference the manual reserves (REFS)"; ref=internal; end
  v=min(1023,mv*1024%ref)
  if s~get("ADMUX")%32//2=1 then v=v*64                             /* ADLAR */
  s~put("ADCL",v//256); s~put("ADCH",v%256); s~flagOn("ADCSRA",16); self~keep("done","")
  a=s~get("ADCSRA")
  if a%32//2=1 & self~trigger=="" then self~start(at)
  else s~flagOff("ADCSRA",64)
::method flagRose                          /* another part raised a flag that may start a conversion */
  use arg register,mask,now
  v=self~soc~get("ADCSRA")
  if v<128 | v%32//2=0 | self~kept("done","")\=="" then return
  t=self~trigger
  if t=="" then return
  if t~word(1)==register then if mask%2**t~word(2)//2=1 then self~start(now)
::method people
  v=self~soc~get("ADCSRA")
  if v<128 then return .array~new
  return .array~of("converter: a conversion takes" 13*self~clock "clocks")

/* ---------- interrupts from pins ---------- */
::class AvrExtInt subclass SocPart
::method init
  expose pins
  use arg soc,number,words
  self~init:super(soc,number); pins=words~makearray(" ")
::method mine
  a=.array~of("EICRA","EIMSK","EIFR")
  if self~soc~file~named("EICRB")\==.nil then a~append("EICRB")
  return a
::method sources
  expose pins
  a=.array~new
  do i=0 to pins~items-1; a~append(.array~of("INT"i,"EIFR",i,"EIMSK",i,1)); end
  return a
::method wakes
  return .true
::method sense private
  use arg i
  if i<4 then return self~soc~get("EICRA")%4**i//4
  return self~soc~get("EICRB")%4**(i-4)//4
::method written
  use arg name,old,new
  if name=="EIFR" then return band(old,255-new,1)
  return new
::method after
  expose pins
  use arg name,now
  self~levels
::method levels private                    /* a low level asks as long as it lasts */
  expose pins
  do i=0 to pins~items-1
    if self~soc~get("EIMSK")%2**i//2=1 then if self~sense(i)=0 then do
      l=self~soc~level(pins[i+1])
      if l==0 then self~soc~flagOn("EIFR",2**i)
    end
  end
::method due
  expose pins
  use arg now
  do i=0 to pins~items-1                      /* the handler has run and the level is still there */
    if self~soc~get("EIMSK")%2**i//2=1 then if self~sense(i)=0 then if self~soc~level(pins[i+1])==0 then if self~soc~get("EIFR")%2**i//2=0 then return now
  end
  return .nil
::method happen
  self~levels
::method pinMoved
  expose pins
  use arg pin,old,new,now
  i=pins~index(pin)
  if i==.nil then return
  i=i-1; s=self~sense(i)
  if s=1 | s=2 & new=0 | s=3 & new=1 then do
    self~soc~flagOn("EIFR",2**i)
    a=self~soc~partOf(.AvrAdc,0); if a\==.nil then a~flagRose("EIFR",2**i,now)
  end
  if s=0 then if new=0 then self~levels

::class AvrPinChange subclass SocPart
::method init
  expose n pins
  use arg soc,number,words
  self~init:super(soc,number); n=number; pins=words~makearray(" ")
::method mine
  expose n
  return .array~of("PCICR","PCIFR","PCMSK"n)
::method sources
  expose n
  return .array~of(.array~of("PCINT"n,"PCIFR",n,"PCICR",n,1))
::method wakes
  return .true
::method written
  use arg name,old,new
  if name=="PCIFR" then return band(self~soc~get(name),255-new,1)
  return new
::method pinMoved
  expose n pins
  use arg pin,old,new,now
  i=pins~index(pin)
  if i\==.nil then if self~soc~get("PCMSK"n)%2**(i-1)//2=1 then self~soc~flagOn("PCIFR",2**n)

/* ---------- SPI, as master ---------- */
::class AvrSpi subclass SocPart
::method mine
  return .array~of("SPCR","SPSR","SPDR")
::method sources
  return .array~of(.array~of("SPI_STC","SPSR",7,"SPCR",7,1))
::method written
  use arg name,old,new,now
  s=self~soc
  if name=="SPSR" then return old-old//2+new//2
  if name=="SPCR" then do
    if new%64//2=1 & new%16//2=0 then call fault "NOT_MODELLED","sets SPI to slave","The master (MSTR) is modelled."
    return new
  end
  if s~get("SPCR")%64//2=0 then return old
  if self~kept("done","")\=="" then do; s~flagOn("SPSR",64); return old; end
  s~flagOff("SPSR",192)
  self~keep("sent",self~kept("sent","")||d2x(new,2))
  self~keep("done",now+8*word("4 16 64 128",1+s~get("SPCR")//4)%(1+s~get("SPSR")//2))
  return old
::method reading
  use arg name
  if name=="SPDR" then self~soc~flagOff("SPSR",192)
  return .nil
::method due
  t=self~kept("done",""); if t=="" then return .nil
  return t
::method happen
  s=self~soc; self~keep("done",""); a=self~kept("answers","")
  v=255; if a\=="" then do; v=x2d(a~left(2)); self~keep("answers",a~substr(3)); end
  s~put("SPDR",v); s~flagOn("SPSR",128)
::method people
  if self~kept("sent","")=="" then return .array~new
  return .array~of("SPI sent:" self~kept("sent"))

/* ---------- EEPROM ---------- */
::class AvrEeprom subclass SocPart
::method mine
  return .array~of("EECR","EEDR","EEARL","EEARH")
::method sources                           /* it asks as long as nothing is being written; ready is kept under a name of its own */
  return .array~of(.array~of("EE_READY","ee.ready",0,"EECR",3,0))
::method cell private
  s=self~soc
  return (s~get("EEARL")+256*s~get("EEARH"))//s~file~value("eeprom")
::method written
  use arg name,old,new,now
  if name\=="EECR" then return new
  s=self~soc; m=s~machine~memoryNamed("EEPROM"); busy=(self~kept("done","")\=="")
  if new//2=1 then do                        /* EERE */
    if busy then do; s~machine~note("EEPROM_BUSY","reads the EEPROM while it is being written: nothing is read"); return old; end
    s~put("EEDR",c2d(m~read(self~cell,1))); s~machine~cpu~set("CYCLES",s~machine~cpu~at("CYCLES")+4)
    new=new-1
  end
  keep=band(new,56,1)
  if new%2//2=1 & \busy then do              /* EEPE, within four clocks of EEMPE */
    if self~kept("open",-1)<now then s~machine~note("EEPROM_LOCKED","sets EEPE without setting EEMPE at most four clocks before: nothing is written")
    else do
      v=s~get("EEDR"); mode=new%16//4; cell=c2d(m~peek(self~cell,1)~left(1))
      if mode=1 then v=255; else if mode=2 then v=band(v,cell,1)
      m~write(self~cell,d2c(v)); self~keep("done",now+(word("34 18 18 34",mode+1)*s~hertz/10000)%1); s~put("ee.ready",0)
      return keep+2
    end
  end
  if new%4//2=1 then self~keep("open",now+4+1)
  if busy then return keep+2
  return keep+4*(new%4//2)
::method due
  t=self~kept("done",""); if t=="" then return .nil
  return t
::method happen
  self~keep("done",""); self~soc~flagOff("EECR",2); self~soc~put("ee.ready",1)

/* ---------- watchdog ---------- */
::class AvrWatchdog subclass SocPart
::method mine
  return .array~of("WDTCSR")
::method sources
  return .array~of(.array~of("WDT","WDTCSR",7,"WDTCSR",6,1))
::method wakes
  return .true
::method time private
  v=self~soc~get("WDTCSR")
  return (2048*2**(v//8+8*(v%32//2))*self~soc~hertz/128000)%1
::method on private
  v=self~soc~get("WDTCSR")
  return v%8//2=1 | v%64//2=1
::method kick
  use arg now
  if self~on then self~keep("done",now+self~time)
::method written
  use arg name,old,new,now
  flag=old%128*128; if new>127 then flag=0
  open=(self~kept("open",-1)>=now)
  if new%16//2=1 & new%8//2=1 & \open then do      /* WDCE and WDE: the next four clocks may change it */
    self~keep("open",now+4+1)
    return flag+band(old,47,1)+new%64//2*64+8*(old%8//2=1 | new%8//2=1)
  end
  low=band(new,47,1)
  if \open then if band(old,39,1)\=band(new,39,1) | (old%8//2=1 & new%8//2=0) then do
    self~soc~machine~note("WATCHDOG_LOCKED","changes the time or stops the watchdog without WDCE and WDE at most four clocks before: the chip ignores that")
    low=band(old,39,1)+8*(old%8//2=1 | new%8//2=1)
  end
  self~keep("open",-1)
  return flag+band(new,64,1)+band(low,239,1)
::method after
  use arg name,now
  if self~on then self~keep("done",now+self~time); else self~keep("done","")
::method due
  t=self~kept("done",""); if t=="" then return .nil
  return t
::method happen
  use arg at
  v=self~soc~get("WDTCSR")
  if v%64//2=1 then do                       /* first the interrupt; with WDE too, the reset comes next time */
    self~soc~flagOn("WDTCSR",128); if v%8//2=1 then self~soc~flagOff("WDTCSR",64)
    self~keep("done",at+self~time)
    return
  end
  call fault "WATCHDOG","the watchdog ran out after" self~time "clocks: nobody executed WDR","A real chip starts again from address 0 now. Which loop takes so long, or does not come to an end?"
::method people
  if \self~on then return .array~new
  return .array~of("watchdog:" (self~time*1000/self~soc~hertz)~format(,0) "ms," (self~kept("done",0)-self~soc~now) "clocks left")
