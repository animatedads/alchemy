/* Stm32Parts.cls - the peripherals of the STM32F1: clocks, ports, pin interrupts, timers with PWM, dead time, capture and encoder,
 * serial ports, SPI, converters, DMA, watchdog, CRC.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * From the reference manual RM0008 and the data sheet DS5319.  What a part does not do is refused by name when a program asks for it.
 * All times are clocks of the core (HCLK).  A bus divides them; timers behind a divided bus run at twice the bus. */
::requires "Stm32Buses.cls"
::options digits 45

::class Stm32Parts public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-24"
::method part class
  use arg soc,kind,number,words
  select case kind
    when "rcc" then return .Stm32Rcc~new(soc,number,words)
    when "flash" then return .Stm32Flash~new(soc,number,words)
    when "gpio" then return .Stm32Gpio~new(soc,number,words)
    when "afio" then return .Stm32Afio~new(soc,number,words)
    when "exti" then return .Stm32Exti~new(soc,number,words)
    when "dma" then return .Stm32Dma~new(soc,number,words)
    when "timer" then return .Stm32Timer~new(soc,number,words)
    when "usart" then return .Stm32Usart~new(soc,number,words)
    when "spi" then return .Stm32Spi~new(soc,number,words)
    when "i2c" then return .Stm32I2c~new(soc,number,words)
    when "can" then return .Stm32Can~new(soc,number,words)
    when "adc" then return .Stm32Adc~new(soc,number,words)
    when "iwdg" then return .Stm32Iwdg~new(soc,number,words)
    when "crc" then return .Stm32Crc~new(soc,number,words)
    when "backup" then return .Stm32Backup~new(soc,number,words)
    otherwise return .CortexParts~part(soc,kind,number,words)
  end

::class Stm32Soc public subclass CortexSoc
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-24"
::attribute allPins get
::method init
  expose allPins known signalsAt clocks
  use arg file,options=.nil
  allPins=.array~new; known=.set~new; signalsAt=.directory~new; clocks=.directory~new
  do w over file~value("pins")~makearray(" ")
    parse var w p =3 a "-" b; if b=="" then b=a
    do i=a to b; allPins~append(p||i); known~put(p||i); end
  end
  self~init:super(file,.Stm32Parts,options)
  self~set("hz",8000000); self~set("clk.c",0); self~set("clk.t",0)
  do s over file~signals; do w over file~signals[s]
    parse var w p ":" .
    if signalsAt[p]==.nil then signalsAt[p]=.array~new; signalsAt[p]~append(.array~of(s,w))
  end; end
  do r over file~registers                   /* which enable bit belongs to a register */
    parse value r~name with u "_"
    if u~left(4)=="GPIO" then u="IOP"u~substr(5)
    do bus over .array~of("RCC_AHBENR","RCC_APB1ENR","RCC_APB2ENR")
      d=file~named(bus)~fields[u"EN"]; if d\==.nil then clocks[r~name]=.array~of(bus,d[3],u"EN")
    end
  end
::method stateSchemaName class
  return "STM32_IO/1"
::method accepts
  use arg key,value
  if key=="hz" | key=="clk.c" | key=="clk.t" then return value~datatype("W")
  return self~accepts:super(key,value)
/* ---- time ---- */
::method hertz                             /* of the core now */
  return self~at("hz")
::method crystal                           /* the one on the board: --hertz */
  return self~hertz:super
::method milliseconds                      /* since the reset; the clock may have changed on the way */
  return self~at("clk.t")+(self~now-self~at("clk.c"))*1000/self~at("hz")
::method clockIs                           /* from now on so many hertz */
  use arg hz
  if hz=self~at("hz") then return
  t=self~milliseconds; self~set("clk.t",t%1); self~set("clk.c",self~now-((t-t%1)*hz/1000)%1); self~set("hz",hz)
::method statistics
  return self~file~chip":" self~now "clocks," self~milliseconds~format(,3) "ms, now at" (self~hertz/1000000)~format(,3)~strip("T","0")~strip("T",".") "MHz"
::method bus                               /* clocks of the core in one clock of APB1 or APB2 */
  use arg n
  p=self~f("RCC_CFGR","PPRE"n)
  if p<4 then return 1
  return 2**(p-3)
::method timerBus
  use arg n
  b=self~bus(n); if b>1 then b=b%2
  return b
::method settleAll
  do x over self~parts; if x~hasMethod("SETTLE") then x~settle(self~now); end
::method usable
  expose clocks
  use arg r,verb
  c=clocks[r~name]
  if c==.nil then return .true
  if self~at(c[1])%c[2]//2=1 then return .true
  self~machine~note("CLOCK_OFF",verb r~name "while its clock is off (bit" c[3] "of" c[1]"): the chip ignores that, and reads 0")
  return .false
::method narrow
  use arg r
  if wordpos(r~name~left(4),"NVIC SCB_ RCC_")>0 then return "keep"
  return "repeat"
::method restarts
  use arg why
  call fault "CHIP_RESET","the program starts the chip again ("why")","That is where this run ends."
::method ask                               /* a part wants a transfer by DMA */
  use arg request
  d=self~partOf(.Stm32Dma,1); if d\==.nil then d~serve(request)
::method transfersLeft                     /* of the DMA channel that serves this request */
  use arg request
  d=self~partOf(.Stm32Dma,1); if d==.nil then return 0
  return d~left(request)
::method trigger                           /* an event that other parts can listen to */
  use arg name
  do x over self~parts; if x~hasMethod("TRIGGERED") then x~triggered(name,self~now); end
/* ---- pins ---- */
::method isPin
  expose known
  use arg pin
  return known~hasIndex(pin)
::method pinNames                          /* those that something outside drives */
  expose allPins
  a=.array~new; do p over allPins; if self~at("pin."p)\==.nil then a~append(p); end
  return a
::method isPlace
  use arg name
  if self~isPin(name) then return .true
  parse var name bus ":" a
  if bus=="CAN1" & a=="" then return self~partOf(.Stm32Can,1)\==.nil
  if bus~left(3)\=="I2C" | a~length\=2 then return .false
  if \a~datatype("X") then return .false
  return x2d(a)<128 & self~partOf(.Stm32I2c,bus~substr(4))\==.nil
::method setRegister
  use arg pin,v
  pin=pin~upper
  if self~isPin(pin) | \self~isPlace(pin) then do; self~setRegister:super(pin,v); return; end
  parse var pin bus ":" a
  if a=="" then self~partOf(.Stm32Can,1)~plug(v~string); else self~partOf(.Stm32I2c,bus~substr(4))~plug(a,v~string)
  self~moved
::method pinOf                             /* where a function comes out with the present remapping, or "" */
  use arg signal
  a=self~file~signals[signal]; if a==.nil then return ""
  do w over a; if self~mapped(w) then return w~left((w":")~pos(":")-1); end
  return ""
::method mapped private
  use arg w
  parse var w . ":" fld "=" v
  if fld=="" then return .true
  return self~f("AFIO_MAPR",fld)=v
::method setting                           /* the four bits of a pin: CNF*4+MODE */
  use arg pin
  n=pin~substr(3); r="CRL"; if n>7 then r="CRH"
  return self~at("GPIO"pin~substr(2,1)"_"r)%16**(n//8)//16
::method debugPin                          /* still taken by the debug port? */
  use arg pin
  if wordpos(pin,"PA13 PA14 PA15 PB3 PB4")=0 then return .false
  j=self~f("AFIO_MAPR","SWJ_CFG")
  if j=4 then return .false
  if j=2 then return wordpos(pin,"PA13 PA14")>0
  return \(j=1 & pin=="PB4")
::method alternate                         /* the level a function gives to a pin, or .nil */
  expose signalsAt
  use arg pin
  if signalsAt[pin]==.nil then return .nil
  have=.nil
  do s over signalsAt[pin]
    if \self~mapped(s[2]) then iterate
    parse value s[1] with unit "_" what
    if unit~left(3)=="TIM" then x=self~partOf(.Stm32Timer,unit~substr(4))
    else if unit~left(3)=="SPI" then x=self~partOf(.Stm32Spi,unit~substr(4))
    else if unit~left(3)=="I2C" then x=self~partOf(.Stm32I2c,unit~substr(4))
    else if unit~left(3)=="CAN" then x=self~partOf(.Stm32Can,1)
    else x=self~partOf(.Stm32Usart,unit~right(1))
    v=x~output(what); if v==.nil then iterate
    if have==.nil then do; have=v; first=s[1]; end
    else self~machine~note("PIN_SHARED",pin "is given to" first "and to" s[1] "at the same time; use another pin, or move one of them with AFIO_MAPR")
  end
  return have
::method drives
  use arg pin
  c=self~setting(pin)
  if c//4=0 then return .false
  if self~debugPin(pin) then return .false
  if c<4 then return .true
  if c<8 then return self~odr(pin)=0
  v=self~alternate(pin)
  if v==.nil then return .false
  return c<12 | v=0
::method driven
  use arg pin
  if self~setting(pin)<8 then return self~odr(pin)
  return self~alternate(pin)
::method odr
  use arg pin
  return self~at("GPIO"pin~substr(2,1)"_ODR")%2**pin~substr(3)//2
::method level
  use arg pin
  if self~drives(pin) then return self~driven(pin)
  x=self~at("pin."pin)
  if x\==.nil then return x
  if self~setting(pin)=8 then return self~odr(pin)
  return .nil
::method pinRegister
  use arg pin,key,old,new
  p="GPIO"pin~substr(2,1)"_"; n=pin~substr(3)
  if key==p"ODR" then return old%2**n//2\=new%2**n//2
  if key==p"CRL" then return n<8 & old%16**(n//8)//16\=new%16**(n//8)//16
  if key==p"CRH" then return n>7 & old%16**(n//8)//16\=new%16**(n//8)//16
  return .false
::method outputNames
  a=.array~new
  do p over self~allPins; if self~setting(p)//4>0 then a~append(p); end
  return a
::method setQuiet                          /* for moves: values go in, the pins are compared before and after */
  use arg n,v
  self~put(n,v)
::method keepIn                            /* for moves: a part keeps a level of its own */
  use arg part,key,v
  part~keep(key,v)
::method pinsOfUnit                        /* pins where a unit's functions come out now */
  use arg unit
  a=.array~new
  do s over self~file~signals~allIndexes~sort; if s~left(unit~length+1)==unit"_" then do; p=self~pinOf(s); if p\=="" then a~append(p); end; end
  return a
::method sendTo                            /* for moves: a message to a part */
  use arg part,what,a,b
  if what=="turn" then part~turn(a,b); else part~arrive(a,b)
::method enable                            /* for moves: the outputs of a timer are switched */
  use arg part,n,v
  self~put(n,v); part~pairNow
::method input                             /* level at the input of a function: 0 when nothing drives it */
  use arg signal
  p=self~pinOf(signal); if p=="" then return 0
  v=self~level(p); if v==.nil then return 0
  return v
::method untilWake                         /* in Stop only the pins can wake it, and it goes on with its own oscillator */
  use arg mode,how=""
  if mode\==0 then if self~f("PWR_CR","PDDS")=1 then call fault "NOT_MODELLED","goes to Standby; from there the chip starts again from the beginning","Stop (PDDS=0) and Sleep are modelled."
  t=self~untilWake:super(mode,how)
  if mode\==0 & t\==.nil then self~partOf(.Stm32Rcc,0)~stopped
  return t

/* ---------- clocks ---------- */
/* an oscillator is ready 200 clocks after it was switched on; the real ones take microseconds to milliseconds */
::class Stm32Rcc subclass CortexPart
::method mine
  a=.array~new
  do r over self~soc~file~registers; if r~name~left(4)=="RCC_" then a~append(r~name); end
  return a
::method written
  use arg name,old,new,now
  s=self~soc
  select case name
    when "RCC_CR" then do
      ready=band(old,2+131072+33554432,4); v=band(new,4294967295-(2+131072+33554432),4)
      sw=s~f("RCC_CFGR","SWS")
      if old//2=1 & v//2=0 then if sw=0 | sw=2 & s~f("RCC_CFGR","PLLSRC")=0 then v=v+1              /* what runs the core cannot be stopped */
      if old%65536//2=1 & v%65536//2=0 then if sw=1 | sw=2 & s~f("RCC_CFGR","PLLSRC")=1 then v=v+65536
      if old%16777216//2=1 & v%16777216//2=0 then if sw=2 then v=v+16777216
      do b over .array~of(0,16,24)
        on=v%2**b//2; if on=0 then ready=band(ready,4294967295-2**(b+1),4)
        else if old%2**b//2=0 then do
          if b=24 then if s~f("RCC_CFGR","PLLSRC")=1 then if s~f("RCC_CR","HSERDY")=0 then s~machine~note("PLL_SOURCE","starts the PLL while the crystal, its source, is not ready")
          self~keep("r"||b,now+200)
        end
      end
      return v+ready
    end
    when "RCC_CFGR" then do
      new=band(new,4294967295-12,4)+band(old,12,4); s~settleAll       /* timers go on from here with the new divisors */
      if s~f("RCC_CR","PLLON")=1 then if band(old,4128768,4)\=band(new,4128768,4) then s~machine~note("PLL_LOCKED","changes the source or the factor of the PLL while it is on: the chip ignores that")
      if new%16777216//8>3 then call fault "NOT_MODELLED","gives a clock out on PA8 (MCO)"
      return new
    end
    when "RCC_APB1RSTR","RCC_APB2RSTR" then do
      if new\=0 then call fault "NOT_MODELLED","resets a peripheral through" name
      return 0
    end
    when "RCC_CIR" then do; if new%256//32>0 then call fault "NOT_MODELLED","asks for interrupts of the oscillators (RCC_CIR)"; return 0; end
    when "RCC_BDCR" then do
      if new%32768>0 then call fault "NOT_MODELLED","uses the real-time clock (RCC_BDCR)"
      return new//2+2*(new//2)
    end
    when "RCC_CSR" then do
      flags=old%16777216*16777216; if new%16777216//2=1 then flags=0
      return flags+new//2+2*(new//2)
    end
    otherwise return new
  end
::method after
  use arg name,now
  if name=="RCC_CFGR" then self~switch
::method switch private                    /* the core goes to the chosen clock as soon as that is ready */
  s=self~soc; w=s~f("RCC_CFGR","SW")
  if w=3 then call fault "UNDEFINED_RESULT","chooses the clock 3, which there is not (SW)"
  if s~f("RCC_CR",word("HSIRDY HSERDY PLLRDY",w+1))=1 then if s~f("RCC_CFGR","SWS")\=w then s~setF("RCC_CFGR","SWS",w)
  self~news
::method news private
  s=self~soc; hz=self~core; if hz=s~hertz then return
  s~clockIs(hz); s~moved
  if hz>72000000 then s~machine~note("TOO_FAST","runs the core at" hz%1000000 "MHz; the chip is made for 72")
  need=(hz>24000000)+(hz>48000000)
  if s~f("FLASH_ACR","LATENCY")<need then s~machine~note("FLASH_LATENCY","runs the core at" hz%1000000 "MHz with" s~f("FLASH_ACR","LATENCY") "wait states of the flash;" need "are needed, or the real chip reads wrong instructions")
  if hz/s~bus(1)>36000000 then s~machine~note("BUS_TOO_FAST","runs APB1 at" hz%s~bus(1)%1000000 "MHz; it is made for 36 (PPRE1)")
::method core                              /* hertz of HCLK by the registers */
  s=self~soc; hse=s~crystal
  select case s~f("RCC_CFGR","SWS")
    when 0 then hz=8000000
    when 1 then hz=hse
    otherwise
      if s~f("RCC_CFGR","PLLSRC")=0 then hz=4000000
      else hz=hse%(1+s~f("RCC_CFGR","PLLXTPRE"))
      hz=hz*min(16,s~f("RCC_CFGR","PLLMULL")+2)
  end
  h=s~f("RCC_CFGR","HPRE")
  if h>7 then hz=hz%word("2 4 8 16 64 128 256 512",h-7)
  return hz
::method stopped                           /* after Stop */
  s=self~soc
  s~setF("RCC_CFGR","SW",0); s~setF("RCC_CFGR","SWS",0)
  s~flagOff("RCC_CR",65536+131072+16777216+33554432); s~flagOn("RCC_CR",3); self~news
::method due
  t=.nil
  do b over .array~of(0,16,24); d=self~kept("r"||b,""); if d\=="" then if t==.nil then t=d; else t=min(t,d); end
  return t
::method happen
  use arg at
  do b over .array~of(0,16,24)
    d=self~kept("r"||b,""); if d=="" then iterate
    if d<=at then do; self~keep("r"||b,""); if self~soc~get("RCC_CR")%2**b//2=1 then self~soc~flagOn("RCC_CR",2**(b+1)); end
  end
  self~switch
::method people
  s=self~soc; m=1000000
  return .array~of("clocks: core" show(s~hertz/m) "MHz from" word("HSI HSE PLL",s~f("RCC_CFGR","SWS")+1)", APB1" show(s~hertz/m/s~bus(1))", APB2" show(s~hertz/m/s~bus(2)) "MHz")
::routine show private
  use arg x
  x=x~format(,3)
  if x~pos(".")>0 then x=x~strip("T","0")~strip("T",".")
  return x

::class Stm32Flash subclass CortexPart
::method mine
  a=.array~new
  do r over self~soc~file~registers; if r~name~left(6)=="FLASH_" then a~append(r~name); end
  return a
::method written
  use arg name,old,new
  if name=="FLASH_ACR" then return band(new,31,4)+32*(new%16//2)
  if name=="FLASH_SR" then return old
  if new=old then return old
  call fault "NOT_MODELLED","programs or erases the flash (" || name || ")"

::class Stm32Backup subclass CortexPart
::method mine
  a=.array~of("PWR_CR","PWR_CSR","DBGMCU_CR","DBGMCU_IDCODE")
  do r over self~soc~file~registers; if r~name~left(6)=="BKP_DR" then a~append(r~name); end
  return a
::method written
  use arg name,old,new
  if name~left(6)=="BKP_DR" then if self~soc~f("PWR_CR","DBP")=0 then do
    self~soc~machine~note("BACKUP_LOCKED","writes" name "without DBP in PWR_CR: the chip ignores that"); return old
  end
  if name=="PWR_CSR" | name=="DBGMCU_IDCODE" then return old
  if name=="PWR_CR" then if new%16//2=1 then call fault "NOT_MODELLED","watches the supply voltage (PVD)"
  return new

/* ---------- ports ---------- */
::class Stm32Gpio subclass CortexPart
::method init
  expose p has
  use arg soc,number,words
  self~init:super(soc,number); p="GPIO"number"_"; has=0
  do b=0 to 15; if soc~isPin("P"number||b) then has=has+2**b; end
::method mine
  expose p
  return .array~of(p"CRL",p"CRH",p"IDR",p"ODR",p"BSRR",p"BRR",p"LCKR")
::method pins private
  use arg mask
  a=.array~new
  do b=0 while mask>0; if mask//2=1 then if self~soc~isPin("P"self~number||b) then a~append("P"self~number||b); mask=mask%2; end
  return a
::method look
  expose p has
  use arg name
  if name\==p"IDR" then return .nil
  v=0
  do b=0 to 15
    if has%2**b//2=0 then iterate
    x=self~soc~level("P"self~number||b)
    if x==1 then if self~soc~setting("P"self~number||b)>0 then v=v+2**b        /* an analogue input reads 0 */
  end
  return v
::method reading
  use arg name
  if name~right(3)\=="IDR" then return .nil
  return self~look(name)
::method written
  expose p
  use arg name,old,new
  s=self~soc; o=p"ODR"
  select case name~substr(7)
    when "IDR" then return old
    when "BSRR" then do; self~odr(bor(band(s~get(o),65535-new%65536,4),new//65536,4)); return 0; end
    when "BRR" then do; self~odr(band(s~get(o),65535-new//65536,4)); return 0; end
    when "ODR" then do; self~odr(new); return s~get(o); end
    when "LCKR" then do; if new\=0 then call fault "NOT_MODELLED","locks the settings of a port ("name")"; return 0; end
    otherwise
  end
  first=0; if name~right(3)=="CRH" then first=8
  if new=old then return old
  mask=0
  do i=0 to 7
    a=new%16**i//16; if old%16**i//16=a then iterate
    mask=mask+2**(first+i); pin="P"self~number||(first+i)
    if a//4>0 then if s~isPin(pin) then if s~debugPin(pin) then s~machine~note("DEBUG_PIN","sets" pin "as an output, and it still belongs to the debug port: nothing comes out. Set SWJ_CFG in AFIO_MAPR first.")
  end
  s~moves(self~pins(mask),"setQuiet",.array~of(name,new))
  return new
::method odr private
  expose p
  use arg new
  s=self~soc; old=s~get(p"ODR")
  if new\=old then s~moves(self~pins(bxor(old,new,4)),"setQuiet",.array~of(p"ODR",new))

::class Stm32Afio subclass CortexPart
::method mine
  return .array~of("AFIO_EVCR","AFIO_MAPR","AFIO_EXTICR1","AFIO_EXTICR2","AFIO_EXTICR3","AFIO_EXTICR4","AFIO_MAPR2")
::method written
  use arg name,old,new
  if name=="AFIO_EVCR" then if new%128=1 then call fault "NOT_MODELLED","gives events out on a pin (AFIO_EVCR)"
  if name=="AFIO_MAPR" then if new\=old then self~soc~moves(self~soc~allPins,"setQuiet",.array~of(name,new))
  return new

/* ---------- pin interrupts ---------- */
::class Stm32Exti subclass CortexPart
::method mine
  return .array~of("EXTI_IMR","EXTI_EMR","EXTI_RTSR","EXTI_FTSR","EXTI_SWIER","EXTI_PR")
::method lines
  a=.array~new
  do i=0 to 4; a~append(.array~of("EXTI"i,"EXTI_PR.PR"i,"EXTI_IMR.MR"i)); end
  b=.array~of("EXTI9_5"); do i=5 to 9; b~append("EXTI_PR.PR"i); b~append("EXTI_IMR.MR"i); end; a~append(b)
  b=.array~of("EXTI15_10"); do i=10 to 15; b~append("EXTI_PR.PR"i); b~append("EXTI_IMR.MR"i); end; a~append(b)
  return a
::method wakes
  return .true
::method written
  use arg name,old,new
  s=self~soc
  select case name
    when "EXTI_PR" then do; s~put("EXTI_SWIER",band(s~get("EXTI_SWIER"),4294967295-new,4)); return band(old,4294967295-new,4); end
    when "EXTI_SWIER" then do
      s~put(name,new); do i=0 to 18; if new%2**i//2=1 & old%2**i//2=0 then self~rose(i); end
      return new
    end
    when "EXTI_IMR","EXTI_EMR","EXTI_RTSR","EXTI_FTSR" then do
      if new>=65536 then s~machine~note("EXTI_LINE","uses a line of EXTI above 15 (supply, clock or USB); nothing here raises it")
      return new
    end
  end
::method rose private
  use arg i
  s=self~soc; on=0
  if s~get("EXTI_IMR")%2**i//2=1 then on=1
  if s~get("EXTI_EMR")%2**i//2=1 then s~machine~cpu~set("EVENT",1)
  if on then s~flagOn("EXTI_PR",2**i)
  s~trigger("EXTI"i)
::method pinMoved
  use arg pin,old,new
  s=self~soc; i=pin~substr(3); r="EXTI_FTSR"; if new=1 then r="EXTI_RTSR"
  if s~get(r)%2**i//2=0 then return
  if s~get("AFIO_EXTICR"i%4+1)%16**(i//4)//16\=pin~substr(2,1)~c2d-65 then return
  self~rose(i)

/* ---------- transfers without the core ---------- */
/* state of channel k: pk, mk the next addresses, nk the count at the start, tk the clock when a copy inside the memory is done */
::class Stm32Dma subclass CortexPart
::method init
  expose requests
  use arg soc,number,words
  self~init:super(soc,number); requests=.array~new
  do w over words~makearray(" "); requests~append(w~makearray(",")); end
::method mine
  a=.array~of("DMA1_ISR","DMA1_IFCR")
  do k=1 to 7; do r over .array~of("CCR","CNDTR","CPAR","CMAR"); a~append("DMA1_Channel"k"_"r); end; end
  return a
::method lines
  a=.array~new
  do k=1 to 7; c="DMA1_Channel"k; a~append(.array~of(c,"DMA1_ISR.TCIF"k,c"_CCR.TCIE","DMA1_ISR.HTIF"k,c"_CCR.HTIE","DMA1_ISR.TEIF"k,c"_CCR.TEIE")); end
  return a
::method flag private
  use arg k,bits
  self~soc~flagOn("DMA1_ISR",bits*16**(k-1))
::method written
  use arg name,old,new,now
  s=self~soc
  if name=="DMA1_ISR" then return old
  if name=="DMA1_IFCR" then do
    m=0; do k=0 to 6; n=new%16**k//16; if n//2=1 then n=15; m=m+n*16**k; end
    v=band(s~get("DMA1_ISR"),4294967295-m,4)
    do k=0 to 6; n=v%16**k//16; v=v-n*16**k; if n>1 then v=v+(n%2*2+1)*16**k; end
    s~put("DMA1_ISR",v); return 0
  end
  k=name~substr(13,1); w=name~substr(15)
  if w\=="CCR" then do
    if s~f("DMA1_Channel"k"_CCR","EN")=1 then do; s~machine~note("DMA_ON","writes" name "while the channel is on: the chip ignores that"); return old; end
    return new
  end
  if new//2=1 & old//2=0 then do
    if new%256//4=3 | new%1024//4=3 then call fault "UNDEFINED_RESULT","sets a transfer size the manual reserves in" name
    self~keep("p"k,s~get("DMA1_Channel"k"_CPAR")); self~keep("m"k,s~get("DMA1_Channel"k"_CMAR")); self~keep("n"k,s~get("DMA1_Channel"k"_CNDTR"))
  end
  if new//2=0 then self~keep("t"k,"")
  return new
::method after
  expose requests
  use arg name,now
  if name~right(4)\=="_CCR" then return
  k=name~substr(13,1); s=self~soc
  if s~f(name,"EN")=0 then return
  if s~f(name,"MEM2MEM")=1 then do; n=s~get("DMA1_Channel"k"_CNDTR"); if n>0 & self~kept("t"k,"")=="" then self~keep("t"k,now+5*n); return; end
  do r over requests[k]                       /* a request may be waiting already */
    parse var r unit "_" what
    if unit~left(5)=="USART" then x=s~partOf(.Stm32Usart,unit~substr(6)); else if unit~left(3)=="SPI" then x=s~partOf(.Stm32Spi,unit~substr(4)); else if unit~left(3)=="I2C" then x=s~partOf(.Stm32I2c,unit~substr(4)); else iterate
    x~asks
  end
::method due
  t=.nil
  do k=1 to 7; d=self~kept("t"k,""); if d\=="" then if t==.nil then t=d; else t=min(t,d); end
  return t
::method happen
  use arg at
  do k=1 to 7
    d=self~kept("t"k,""); if d=="" | d>at then iterate
    self~keep("t"k,""); do while self~soc~get("DMA1_Channel"k"_CNDTR")>0; if \self~one(k) then leave; end
  end
::method serve
  expose requests
  use arg request
  do k=1 to 7
    if \requests[k]~hasItem(request) then iterate
    c="DMA1_Channel"k"_"; s=self~soc
    if s~f(c"CCR","EN")=1 then if s~f(c"CCR","MEM2MEM")=0 then if s~get(c"CNDTR")>0 then self~one(k)
    return
  end
::method left                              /* how many transfers the channel of this request still has, 0 when it is off */
  expose requests
  use arg request
  do k=1 to 7; if requests[k]~hasItem(request) then if self~soc~f("DMA1_Channel"k"_CCR","EN")=1 then return self~soc~get("DMA1_Channel"k"_CNDTR"); end
  return 0
::method one private                       /* one transfer of channel k */
  use arg k
  s=self~soc; c="DMA1_Channel"k"_"; v=s~get(c"CCR"); pz=2**(v%256//4); mz=2**(v%1024//4)
  p=self~kept("p"k); m=self~kept("m"k); mem=s~machine~memory; down=v%16//2
  if down then do; from=m; fz=mz; to=p; tz=pz; end; else do; from=p; fz=pz; to=m; tz=mz; end
  from=from-from//fz; to=to-to//tz
  signal on syntax name failed
  d=mem~read(from,fz); known=mem~known
  if fz<tz then do; d=d||copies("00"x,tz-fz); known=known||copies("1",tz-fz); end
  if v%64//2=1 then self~keep("p"k,p+pz)      /* first the books: the write may bring the next request */
  if v%128//2=1 then self~keep("m"k,m+mz)
  n=s~get(c"CNDTR")-1; s~put(c"CNDTR",n); all=self~kept("n"k)
  if n=0 then if v%32//2=1 then do; s~put(c"CNDTR",all); self~keep("p"k,s~get(c"CPAR")); self~keep("m"k,s~get(c"CMAR")); end
  mem~write(to,d~left(tz),known~left(tz))
  signal off syntax
  if n=all%2 & all>1 then self~flag(k,5)
  if n=0 then self~flag(k,3)
  return .true
failed:
  f=faultFrom(condition("O"))
  if f~code=="UNINITIALISED" then call fault f~code,"DMA channel" k f~message
  s~machine~note("DMA_ERROR","DMA channel" k f~message": the channel stops with a transfer error")
  s~setF(c"CCR","EN",0); self~flag(k,9)
  return .false
::method people
  a=.array~new
  do k=1 to 7
    c="DMA1_Channel"k"_"; if self~soc~f(c"CCR","EN")=1 then a~append("DMA channel" k":" self~soc~get(c"CNDTR") "of" self~kept("n"k,0) "left")
  end
  return a

/* ---------- timers ---------- */
/* state: c the count, s the clock when it became that, down 1 while a centred count goes down, psc arr r1..r4 the values in use,
 * o1..o4 the reference levels, rep the repetitions left, e1..e3 an edge that waits for the dead time: twice its clock, plus its level, a1..a3 b1..b3 the
 * levels of an output pair with dead time, k1..k4 prescaler of the captures, x edges counted for the prescaler of an outside clock */
::class Stm32Timer subclass CortexPart
::method init
  expose p chain advanced
  use arg soc,number,words
  self~init:super(soc,number); p="TIM"number"_"; advanced=(words~word(1)=="advanced"); chain=words~word(2)~makearray(",")
::method mine
  expose p advanced
  a=.array~new; do r over self~soc~file~registers; if r~name~left(5)==p then a~append(r~name); end
  return a
::method lines
  expose p advanced
  all="UIF UIE CC1IF CC1IE CC2IF CC2IE CC3IF CC3IE CC4IF CC4IE TIF TIE"; t=p~left(4)
  if \advanced then return .array~of(self~pairs(t,all))
  return .array~of(self~pairs(t"_UP","UIF UIE"),self~pairs(t"_CC","CC1IF CC1IE CC2IF CC2IE CC3IF CC3IE CC4IF CC4IE"),self~pairs(t"_BRK","BIF BIE"),self~pairs(t"_TRG_COM","TIF TIE COMIF COMIE"))
::method pairs private
  expose p
  use arg v,w
  a=.array~of(v); do i=1 to w~words by 2; a~append(p"SR."w~word(i)); a~append(p"DIER."w~word(i+1)); end
  return a
::method f private
  expose p
  use arg r,n
  return self~soc~f(p||r,n)
::method reg private
  expose p
  use arg r
  return self~soc~get(p||r)
::method isInput private                   /* is channel i a capture? */
  use arg i
  return self~f("CCMR"||(i+1)%2,"CC"i"S")>0
::method mode private
  use arg i
  return self~f("CCMR"||(i+1)%2,"OC"i"M")
::method each private                      /* clocks of one count */
  expose advanced
  b=1+advanced                               /* TIM1 is on APB2 */
  return (self~kept("psc",0)+1)*self~soc~timerBus(b)
::method timed private                     /* counts it the clock of the chip? */
  m=self~f("SMCR","SMS")
  return m=0 | m>3 & m<7
::method slept
  use arg n
  self~keep("s",self~kept("s",0)+n)
  do i=1 to 3; e=self~kept("e"i,""); if e\=="" then self~keep("e"i,e+2*n); end
::method settle
  use arg now
  if self~f("CR1","CEN")=1 & self~timed then do
    k=(now-self~kept("s",0))%self~each
    if k>0 then self~walk(k,.true)
    self~keep("s",now)
  end
/* ---- counting ---- */
::method catchUp private                   /* everything until now */
  use arg now
  if self~f("CR1","CEN")=0 | \self~timed then return
  k=(now-self~kept("s",0))%self~each
  if k>0 then self~walk(k,.true)
::method round private                     /* counts in one round */
  a=self~kept("arr",65535)
  if self~f("CR1","CMS")>0 then return 2*a
  return a+1
::method distance private                  /* array: counts until something happens, the count then, what: "" match, "over", "under" */
  c=self~kept("c",0); a=self~kept("arr",65535); centre=self~f("CR1","CMS")>0; down=self~kept("down",0)
  if \centre then down=self~f("CR1","DIR")
  if \down then do
    if centre then do; if c<a then e=.array~of(a-c,a,"over"); else e=.array~of(65536-c,0,""); end
    else if c<=a then e=.array~of(a-c+1,0,"over")
    else e=.array~of(65536-c,0,"")
    do i=1 to 4; if self~isInput(i) then iterate; v=self~kept("r"i,0); if v>c then if v-c<e[1] then e=.array~of(v-c,v,""); end
    return e
  end
  if centre then do; if c>0 then e=.array~of(c,0,"under"); else e=.array~of(a,a,""); end
  else e=.array~of(c+1,a,"under")
  do i=1 to 4; if self~isInput(i) then iterate; v=self~kept("r"i,0); if v<c then if c-v<e[1] then e=.array~of(c-v,v,""); end
  return e
::method walk private
  use arg k,timed
  if self~kept("arr",65535)=0 then return
  p_=self~round
  if \self~busy then do                       /* nobody watches: whole rounds change nothing after a few */
    q=p_*(1+self~repeats)
    if k>4*q then do; j=(k-3*q)%q*q; k=k-j; if timed then self~keep("s",self~kept("s",0)+j*self~each); end
  end
  do while k>0
    d=self~distance
    if k<d[1] then do
      step=k; if self~goesDown then step=-k
      self~keep("c",self~kept("c",0)+step)
      if timed then self~keep("s",self~kept("s",0)+k*self~each)
      return
    end
    before=self~goesDown; e=self~each
    if timed then self~keep("s",self~kept("s",0)+d[1]*e)
    k=k-d[1]; self~keep("c",d[2])
    if d[3]=="over" | d[3]=="under" then do
      if self~f("CR1","CMS")>0 then self~keep("down",(d[3]=="over"))
      self~beyond(d[3]=="over")
      self~update
      if self~f("CR1","CEN")=0 then do; self~matches(d[2],before); return; end
      if timed then if self~each\=e then k=(k*e)%self~each
      if self~kept("arr",65535)=0 then do; self~matches(d[2],before); return; end
    end
    self~matches(d[2],before)
  end
::method repeats private
  expose advanced
  if advanced then return self~reg("RCR")
  return 0
::method goesDown private
  if self~f("CR1","CMS")>0 then return self~kept("down",0)
  return self~f("CR1","DIR")
::method matches private                   /* the count has become v */
  expose p
  use arg v,down
  m=self~f("CR1","CMS")
  do i=1 to 4
    if self~isInput(i) then iterate
    if self~kept("r"i,0)\=v then iterate
    if m=0 | m=3 | m=1 & down | m=2 & \down then self~hit(i)
    o=self~kept("o"i,0)
    select case self~mode(i)
      when 1 then o=1
      when 2 then o=0
      when 3 then o=1-o
      otherwise iterate i
    end
    self~reference(i,o)
  end
  self~levels
::method hit private                       /* a compare event */
  expose p
  use arg i
  s=self~soc; s~flagOn(p"SR",2**i)
  if self~f("DIER","CC"i"DE")=1 then s~ask(p"CH"i)
  s~trigger(p"CC"i)
  if i=1 then if self~f("CR2","MMS")=3 then s~trigger(p"TRGO")
::method beyond private                    /* a compare value above the top matches when the count turns */
  expose p
  use arg over
  a=self~kept("arr",65535)
  do i=1 to 4; if \self~isInput(i) then if self~kept("r"i,0)>a then if self~mode(i)>5 then self~hit(i); end
::method levels private                    /* PWM: the level follows from the count */
  c=self~kept("c",0); down=self~goesDown
  do i=1 to 4
    if self~isInput(i) then iterate
    m=self~mode(i); r=self~kept("r"i,0)
    select case m
      when 4 then o=0
      when 5 then o=1
      when 6,7 then do
        if down then o=(c<=r); else o=(c<r)
        if m=7 then o=1-o
      end
      otherwise iterate
    end
    self~reference(i,o)
  end
::method reference private                 /* a reference level changes: the pins follow */
  expose p
  use arg i,o
  if self~kept("o"i,0)=o then return
  s=self~soc; a=s~pinOf(p"CH"i); b=s~pinOf(p"CH"i"N"); q=.array~new
  if a\=="" then q~append(a); if b\=="" then q~append(b)
  s~moves(q,"sendTo",.array~of(self,"turn",i,o))
  if o=1 then if self~f("CR2","MMS")=i+3 then s~trigger(p"TRGO")
::method turn                              /* for moves */
  use arg i,o
  self~keep("o"i,o); t=self~deadTime(i)
  if t=0 then return
  /* with dead time: what goes off goes off now, what comes on waits */
  if o=1 then self~keep("b"i,0); else self~keep("a"i,0)
  self~keep("e"i,o+2*(self~moment+t))
::method moment private                    /* the clock this happens at */
  if self~timed & self~f("CR1","CEN")=1 then return self~kept("s",0)
  return self~soc~now
::method deadTime private                  /* clocks, when both outputs of a pair are on */
  expose advanced
  use arg i
  if \advanced | i>3 then return 0
  if self~f("CCER","CC"i"E")=0 | self~f("CCER","CC"i"NE")=0 then return 0
  d=self~reg("BDTR")//256; b=self~soc~timerBus(2)*2**self~f("CR1","CKD")
  select
    when d<128 then return d*b
    when d<192 then return (64+d//64)*2*b
    when d<224 then return (32+d//32)*8*b
    otherwise return (32+d//32)*16*b
  end
::method output                            /* CH1, CH1N: its level when it is switched to the pin, or .nil */
  expose advanced
  use arg what
  if what~left(2)\=="CH" then return .nil
  i=what~substr(3,1); n=(what~right(1)=="N")
  if self~isInput(i) then return .nil
  if n then do; if self~f("CCER","CC"i"NE")=0 then return .nil; inv=self~f("CCER","CC"i"NP"); end
  else do; if self~f("CCER","CC"i"E")=0 then return .nil; inv=self~f("CCER","CC"i"P"); end
  if advanced then if self~f("BDTR","MOE")=0 then do
    if self~f("BDTR","OSSI")=0 then return .nil
    if n then return self~f("CR2","OIS"i"N")
    return self~f("CR2","OIS"i)
  end
  o=self~kept("o"i,0)
  if advanced & i<4 then if self~deadTime(i)>0 then do
    if n then return bxor(self~kept("b"i,1-o),inv,1)
    return bxor(self~kept("a"i,o),inv,1)
  end
  if n then if self~f("CCER","CC"i"E")=1 then o=1-o             /* alone it follows the reference itself */
  return bxor(o,inv,1)
::method update private                    /* overflow or underflow: the repetitions, then an update event */
  expose p advanced
  if advanced then do
    n=self~kept("rep",0); if n>0 then do; self~keep("rep",n-1); return; end
  end
  if self~f("CR1","UDIS")=1 then return
  self~load; self~soc~flagOn(p"SR",1)
  if self~f("DIER","UDE")=1 then self~soc~ask(p"UP")
  if self~f("CR1","OPM")=1 then self~soc~flagOff(p"CR1",1)
  if self~f("CR2","MMS")=2 then self~soc~trigger(p"TRGO")
::method load private                      /* the values that were written before come into use */
  expose advanced
  self~keep("psc",self~reg("PSC")); self~keep("arr",self~reg("ARR"))
  do i=1 to 4; if \self~isInput(i) then self~keep("r"i,self~reg("CCR"i)); end
  if advanced then self~keep("rep",self~reg("RCR"))
::method busy private                      /* does it matter when things happen? */
  if self~reg("DIER")>0 then return .true
  do i=1 to 4; if \self~isInput(i) then if self~f("CCER","CC"i"E")=1 then return .true; end
  if self~number=1 then do i=1 to 3; if self~f("CCER","CC"i"NE")=1 then return .true; end
  if self~f("CR1","OPM")=1 | self~f("CR2","MMS")>1 then return .true
  return self~soc~partOf(.Stm32Adc,1)~listens("TIM"self~number) | self~soc~partOf(.Stm32Adc,2)~listens("TIM"self~number)
::method due
  t=.nil
  do i=1 to 3; e=self~kept("e"i,""); if e\=="" then if t==.nil then t=e%2; else t=min(t,e%2); end
  if self~f("CR1","CEN")=1 then if self~timed then if self~kept("arr",65535)>0 then if self~busy then do
    d=self~kept("s",0)+self~distance[1]*self~each
    if t==.nil then t=d; else t=min(t,d)
  end
  return t
::method happen
  expose p
  use arg at
  do i=1 to 3
    e=self~kept("e"i,""); if e=="" then iterate
    if e%2>at then iterate
    s=self~soc; key=word("b a",e//2+1)||i; pin=s~pinOf(p"CH"i||word("N -",e//2+1)~strip("T","-")); q=.array~new; if pin\=="" then q~append(pin)
    s~moves(q,"sendTo",.array~of(self,"arrive",i,key))
  end
  self~catchUp(at)
::method arrive
  use arg i,key
  self~keep("e"i,""); self~keep(key,1)
/* ---- the registers ---- */
::method look
  expose p
  use arg name,now
  if name\==p"CNT" then return .nil
  c=self~kept("c",0)
  if self~f("CR1","CEN")=0 | \self~timed | self~kept("arr",65535)=0 then return c
  k=(now-self~kept("s",0))%self~each; a=self~kept("arr",65535)
  if self~f("CR1","CMS")=0 then do
    if self~f("CR1","DIR")=1 then return (c-k)//(a+1)+(a+1)*((c-k)//(a+1)<0)
    if c<=a then return (c+k)//(a+1)
    return c+k
  end
  x=c; if self~kept("down",0) then x=2*a-c
  x=(x+k)//(2*a); if x>a then x=2*a-x
  return x
::method reading
  expose p
  use arg name,now
  r=name~substr(6)
  if r=="CNT" | r=="SR" | r=="CR1" | r~left(3)=="CCR" then self~catchUp(now)
  if r=="CNT" then return self~kept("c",0)
  if r~left(3)=="CCR" then if self~isInput(r~substr(4)) then self~soc~flagOff(p"SR",2**r~substr(4))
  return self~soc~get(name)
::method written
  expose p advanced
  use arg name,old,new,now
  s=self~soc; r=name~substr(6); self~catchUp(now); old=s~get(name)
  select case r
    when "SR" then return band(old,new,4)
    when "EGR" then do; self~generate(new,now); return 0; end
    when "CNT" then do; self~keep("c",new); if self~f("CR1","CEN")=0 then self~keep("s",now); return 0; end
    when "PSC" then return new
    when "ARR" then do; if self~f("CR1","ARPE")=0 then self~keep("arr",new); return new; end
    when "CCR1","CCR2","CCR3","CCR4" then do
      i=r~substr(4); if self~isInput(i) then return old
      if self~f("CCMR"||(i+1)%2,"OC"i"PE")=0 then do; self~keep("r"i,new); self~levels; end
      return new
    end
    when "CR1" then do
      if new//2=1 & old//2=0 then do; self~keep("s",now); if self~f("CR2","MMS")=1 then self~keep("go",1); end
      if new%32//4>0 & old%32//4=0 then self~keep("down",new%16//2)
      return new
    end
    when "CR2" then do; if new%128//2=1 then call fault "NOT_MODELLED","joins three inputs of timer" self~number "(TI1S)"; return new; end
    when "SMCR" then do
      m=new//8; t=new%16//8
      if m=5 then call fault "NOT_MODELLED","sets timer" self~number "to gated mode (SMS 5)"
      if new%16384>0 then call fault "NOT_MODELLED","counts the outside clock ETR (timer" self~number")"
      if m>3 & t=7 then call fault "NOT_MODELLED","triggers timer" self~number "from ETR"
      if m>0 & m<4 then if self~reg("PSC")>0 then s~machine~note("ENCODER_PRESCALER","counts an encoder with a prescaler")
      self~keep("s",now); return new
    end
    when "CCMR1","CCMR2" then do
      do j=0 to 1; if new%256**j//4=3 then call fault "NOT_MODELLED","captures the trigger (CC"2*r~right(1)-1+j"S 3, timer" self~number")"; end
      s~moves(s~pinsOfUnit("TIM"self~number),"setQuiet",.array~of(name,new)); self~levels; return new
    end
    when "CCER" then do; s~moves(s~pinsOfUnit("TIM"self~number),"enable",.array~of(self,name,new)); return new; end
    when "BDTR" then do; s~moves(s~pinsOfUnit("TIM"self~number),"enable",.array~of(self,name,new)); return new; end
    when "DCR","DMAR" then call fault "NOT_MODELLED","sends a burst by DMA ("name")"
    when "RCR" then return new
    otherwise return new
  end
::method after
  expose p
  use arg name,now
  if self~kept("go",0)=1 then do; self~keep("go",0); self~soc~trigger(p"TRGO"); end
::method pairNow                           /* outputs were switched: no edge is waiting any more */
  do i=1 to 3; o=self~kept("o"i,0); self~keep("a"i,o); self~keep("b"i,1-o); self~keep("e"i,""); end
::method generate private                  /* events by software */
  expose p
  use arg v,now
  s=self~soc
  do i=1 to 4
    if v%2**i//2=0 then iterate
    if self~isInput(i) then self~capture(i); else self~hit(i)
  end
  if v%64//2=1 then s~flagOn(p"SR",64)
  if v%32//2=1 then s~flagOn(p"SR",32)
  if v%128//2=1 then self~broken
  if v//2=1 then do
    c=0; if self~f("CR1","CMS")=0 then if self~f("CR1","DIR")=1 then c=-1
    if self~f("CR1","UDIS")=0 then do; self~load; if self~f("CR1","URS")=0 then s~flagOn(p"SR",1); end
    if c<0 then c=self~kept("arr",0)
    self~keep("c",c); self~keep("s",now); self~keep("down",0); self~keep("x",0)
    self~levels
    if self~f("CR2","MMS")=0 | self~f("CR2","MMS")=2 then s~trigger(p"TRGO")
  end
/* ---- inputs ---- */
::method listens private
  if self~f("SMCR","SMS")>0 then return .true
  do i=1 to 4; if self~isInput(i) then return .true; end
  return self~number=1
::method pinMoved
  expose p advanced
  use arg pin,old,new,now
  if \self~listens then return
  s=self~soc
  if advanced then if self~f("BDTR","BKE")=1 then if s~pinOf(p"BKIN")==pin then if new=self~f("BDTR","BKP") then self~broken
  do i=1 to 4; if s~pinOf(p"CH"i)==pin then do; self~catchUp(now); self~edge(i,new,now); leave; end; end
::method edge private                      /* input i has become v */
  expose p
  use arg i,v,now
  m=self~f("SMCR","SMS"); t=self~f("SMCR","TS"); j=i+1-2*(i//2=0)
  do k over .array~of(i,j)                   /* a pin feeds its own channel, or the neighbour; the capture comes before a reset */
    if self~f("CCMR"||(k+1)%2,"CC"k"S")\=1+(k\=i) then iterate
    if self~f("CCER","CC"k"E")=0 then iterate
    if v=self~f("CCER","CC"k"P") then iterate
    q=2**(self~reg("CCMR"||(k+1)%2)%(256**(1-k//2))%4//4); n=self~kept("k"k,0)+1
    if n<q then do; self~keep("k"k,n); iterate; end
    self~keep("k"k,0); self~capture(k)
  end
  if m>0 & m<4 then do; if i<3 then self~turned(i,v,m); end
  else if m>3 then do
    on=(v=1-self~f("CCER","CC"min(i,2)"P"))
    if t=4 & i=1 | t=5 & i=1 & on | t=6 & i=2 & on then self~driven(m,now)
  end
::method capture private
  expose p
  use arg k
  s=self~soc
  if s~get(p"SR")%2**k//2=1 then s~flagOn(p"SR",2**(8+k))
  s~put(p"CCR"k,self~kept("c",0)); s~flagOn(p"SR",2**k)
  if self~f("DIER","CC"k"DE")=1 then s~ask(p"CH"k)
  s~trigger(p"CC"k)
::method turned private                    /* encoder */
  expose p
  use arg i,v,m
  if self~f("CR1","CEN")=0 then return
  if m=1 & i=1 | m=2 & i=2 then return
  s=self~soc; a=bxor(v,self~f("CCER","CC"i"P"),1); o=bxor(s~input(p"CH"3-i),self~f("CCER","CC"3-i"P"),1)
  up=(a\=o); if i=2 then up=\up
  s~setF(p"CR1","DIR",1-up); self~walk(1,.false)
::method driven private                    /* the trigger of a slave */
  expose p
  use arg m,now
  s=self~soc; s~flagOn(p"SR",64)
  if self~f("DIER","TDE")=1 then s~ask(p"TRIG")
  select case m
    when 4 then do                             /* reset */
      if self~f("CR1","UDIS")=0 then do; self~load; if self~f("CR1","URS")=0 then s~flagOn(p"SR",1); end
      c=0; if self~f("CR1","CMS")=0 & self~f("CR1","DIR")=1 then c=self~kept("arr",0)
      self~keep("c",c); self~keep("s",now); self~levels
    end
    when 6 then if self~f("CR1","CEN")=0 then do; self~keep("s",now); s~flagOn(p"CR1",1); end
    when 7 then if self~f("CR1","CEN")=1 then do
      x=self~kept("x",0)+1; if x>self~kept("psc",0) then do; self~keep("x",0); self~walk(1,.false); end; else self~keep("x",x)
    end
    otherwise nop
  end
::method triggered                         /* another timer */
  expose p chain
  use arg name,now
  if name~right(5)\=="_TRGO" then return
  m=self~f("SMCR","SMS"); t=self~f("SMCR","TS")
  if m<4 | t>3 then return
  if name\=="TIM"chain[t+1]"_TRGO" then return
  self~catchUp(now); self~driven(m,now)
::method broken private                    /* the emergency stop of the outputs */
  expose p
  s=self~soc; s~flagOn(p"SR",128)
  s~moves(s~pinsOfUnit("TIM"self~number),"enable",.array~of(self,p"BDTR",band(s~get(p"BDTR"),4294967295-32768,4)))
::method people
  expose p
  s=self~soc
  if self~f("CR1","CEN")=0 then return .array~new
  if self~f("SMCR","SMS")>0 & self~f("SMCR","SMS")<4 then return .array~of("timer" self~number": encoder at" self~kept("c",0))
  if \self~timed then return .array~of("timer" self~number": counts another timer or a pin, now" self~kept("c",0))
  hz=s~hertz/(self~each*self~round); a=.array~of("timer" self~number": one round in" self~each*self~round "clocks," show(hz) "Hz")
  do i=1 to 4
    if self~isInput(i) then iterate
    m=self~mode(i); pin=s~pinOf(p"CH"i); if m<6 | self~output("CH"i)==.nil then iterate
    on=min(self~kept("r"i,0),self~round); if self~f("CR1","CMS")>0 then on=min(2*on,self~round)
    on=on/self~round; if m=7 then on=1-on; if self~f("CCER","CC"i"P")=1 then on=1-on
    t=""; if pin=="" then t=", which has no pin on this chip"; else if \(s~setting(pin)//4>0 & s~setting(pin)>7) then t=", but" pin "is not set as an alternate function output"
    a~append("  " pin "(CH"i"): PWM" show(100*on)"%"t)
  end
  return a

/* ---------- serial ports ---------- */
::class Stm32Usart subclass CortexPart
::method init
  expose p bus console
  use arg soc,number,words
  self~init:super(soc,number); p="USART"number"_"; bus=words~right(1); console=(number=soc~file~value("console"))
::method mine
  expose p
  return .array~of(p"SR",p"DR",p"BRR",p"CR1",p"CR2",p"CR3",p"GTPR")
::method lines
  expose p
  return .array~of(.array~of(p~left(6),p"SR.TXE",p"CR1.TXEIE",p"SR.TC",p"CR1.TCIE",p"SR.RXNE",p"CR1.RXNEIE",p"SR.ORE",p"CR1.RXNEIE",p"SR.IDLE",p"CR1.IDLEIE",p"SR.PE",p"CR1.PEIE"))
::method f private
  expose p
  use arg r,n
  return self~soc~f(p||r,n)
::method frame                             /* clocks of one character */
  expose p bus
  d=self~soc~get(p"BRR"); if d<16 then call fault "UNDEFINED_RESULT","sends with USART"self~number "and" d "in its BRR: the smallest divisor is 16"
  bits=2*(10+self~f("CR1","M"))+word("0 -1 2 1",self~f("CR2","STOP")+1)          /* half bits */
  return (bits*d*self~soc~bus(bus))%2
::method output                            /* the line rests at 1 */
  use arg what
  if what=="TX" then if self~f("CR1","UE")=1 & self~f("CR1","TE")=1 then return 1
  return .nil
::method reading
  expose p
  use arg name,now
  s=self~soc
  if name==p"SR" then do; self~keep("seen",s~get(name)); return .nil; end
  if name\==p"DR" then return .nil
  if band(self~kept("seen",0),31,1)>0 then s~flagOff(p"SR",31)       /* PE FE NE ORE IDLE: read SR, then DR */
  v=self~kept("got",0); s~flagOff(p"SR",32); self~listen(now)
  return v
::method listen private                    /* the next character is on its way: the other end waits until the last one was taken */
  expose p console
  use arg now
  if \console | self~kept("rx","")\=="" then return
  if self~f("SR","RXNE")=1 | self~f("CR1","RE")=0 | self~f("CR1","UE")=0 then return
  if self~soc~machine~environment~at("INPUT")=="" then do; if self~kept("fed",0) then do; self~keep("fed",0); self~keep("idle",now+self~frame); end; return; end
  self~keep("idle",""); self~keep("rx",now+self~frame)
::method written
  expose p
  use arg name,old,new,now
  s=self~soc
  select case name~substr(8)
    when "SR" then return band(old,bor(new,4294967295-864,4),4)        /* CTS LBD TC RXNE: a 0 clears */
    when "DR" then do
      if self~f("CR1","UE")=0 | self~f("CR1","TE")=0 then do; s~machine~note("USART_OFF","writes" name "while the transmitter is off (UE or TE is 0): nothing is sent"); return 0; end
      if self~f("SR","TXE")=0 then do; s~machine~note("USART_OVERRUN","writes" name "while it is still full (TXE is 0): a character is lost"); self~keep("wait",new); return 0; end
      if self~kept("seen",0)%64//2=1 | self~f("CR3","DMAT")=1 then s~flagOff(p"SR",64)
      self~keep("seen",0)
      if self~kept("tx","")=="" then self~send(new,now)
      else do; self~keep("wait",new); s~flagOff(p"SR",128); end
      return 0
    end
    when "CR1" then do
      if new%2//2=1 then call fault "NOT_MODELLED","mutes USART"self~number "(RWU)"
      if new//2=1 then call fault "NOT_MODELLED","sends a break on USART"self~number "(SBK)"
      s~moves(s~pinsOfUnit("USART"self~number),"setQuiet",.array~of(name,new)); return new
    end
    when "CR2" then do; if new%16384=1 | new%2048//2=1 then call fault "NOT_MODELLED","sets USART"self~number "to LIN or synchronous mode"; return new; end
    when "CR3" then do; if band(new,2+8+32+256+512,4)>0 then call fault "NOT_MODELLED","sets USART"self~number "to IrDA, one wire, smart card or handshake (CR3)"; return new; end
    otherwise return new
  end
::method after
  expose p
  use arg name,now
  if name~substr(8,2)=="CR" then do; self~listen(now); self~asks; end
  if name==p"DR" then self~asks
::method asks                              /* a request to DMA lasts as long as the flag */
  expose p
  if self~f("CR3","DMAT")=1 then if self~f("SR","TXE")=1 then if self~f("CR1","TE")=1 then self~soc~ask(p"TX")
  if self~f("CR3","DMAR")=1 then if self~f("SR","RXNE")=1 then self~soc~ask(p"RX")
::method send private
  expose console p
  use arg v,now
  s=self~soc
  pin=s~pinOf(p"TX")
  if pin\=="" then if s~setting(pin)//4=0 | s~setting(pin)<8 then s~machine~note("USART_PIN","sends on USART"self~number", and" pin "is not set as an alternate function output: nothing leaves the chip")
  self~keep("tx",now+self~frame); v=v//256
  if console then s~machine~environment~print(d2c(v)); else self~keep("sent",self~kept("sent","")d2c(v))
::method due
  t=.nil
  do k over .array~of("tx","rx","idle"); d=self~kept(k,""); if d\=="" then if t==.nil then t=d; else t=min(t,d); end
  return t
::method happen
  expose p
  use arg at
  s=self~soc; t=self~kept("tx","")
  if t\=="" then if t<=at then do
    w=self~kept("wait",""); self~keep("tx","")
    if w=="" then s~flagOn(p"SR",64)
    else do; self~keep("wait",""); self~send(w,t); s~flagOn(p"SR",128); self~asks; end
  end
  r=self~kept("rx","")
  if r\=="" then if r<=at then do
    self~keep("rx",""); c=s~machine~environment~take(1)
    if c\=="" then do; self~keep("got",c~c2d); self~keep("fed",1); s~flagOn(p"SR",32); self~asks; end
  end
  i=self~kept("idle",""); if i\=="" then if i<=at then do; self~keep("idle",""); s~flagOn(p"SR",16); end
::method people
  expose p bus
  s=self~soc
  if self~f("CR1","UE")=0 | s~get(p"BRR")<16 then return .array~new
  a=.array~of("USART" self~number":" (s~hertz/s~bus(bus)/s~get(p"BRR"))~format(,0) "baud")
  if self~kept("sent","")\=="" then a~append("  sent:" self~kept("sent")~translate(copies(".",32),xrange("00"x,"1F"x)))
  return a

/* ---------- SPI, as master ---------- */
::class Stm32Spi subclass CortexPart
::method init
  expose p bus
  use arg soc,number,words
  self~init:super(soc,number); p="SPI"number"_"; bus=words~right(1)
::method mine
  expose p
  return .array~of(p"CR1",p"CR2",p"SR",p"DR",p"CRCPR",p"I2SCFGR")
::method lines
  expose p
  return .array~of(.array~of(p~left(4),p"SR.TXE",p"CR2.TXEIE",p"SR.RXNE",p"CR2.RXNEIE",p"SR.OVR",p"CR2.ERRIE",p"SR.MODF",p"CR2.ERRIE"))
::method f private
  expose p
  use arg r,n
  return self~soc~f(p||r,n)
::method output                            /* levels at rest; the bits themselves are not drawn on the pins */
  use arg what
  if self~f("CR1","SPE")=0 | self~f("CR1","MSTR")=0 then return .nil
  if what=="SCK" then return self~f("CR1","CPOL")
  if what=="MOSI" then return 0
  if what=="NSS" then if self~f("CR2","SSOE")=1 & self~f("CR1","SSM")=0 then return 0
  return .nil
::method reading
  expose p
  use arg name
  if name==p"DR" then do; self~soc~flagOff(p"SR",1); self~keep("dr",1); return self~kept("got",0); end
  if name==p"SR" then do; v=self~soc~get(name); if self~kept("dr",0) then do; self~soc~flagOff(p"SR",64); self~keep("dr",0); end; return v; end
  return .nil
::method written
  expose p
  use arg name,old,new,now
  s=self~soc
  select case name~substr(6)
    when "SR" then return old
    when "CRCPR" then return new
    when "I2SCFGR" then do; if new\=0 then call fault "NOT_MODELLED","sets SPI"self~number "to I2S"; return 0; end
    when "CR1" then do
      if band(new,1024+4096+8192+32768,4)>0 then call fault "NOT_MODELLED","sets SPI"self~number "to receive only, one line or CRC"
      if new%64//2=1 then do
        if new%4//2=0 then call fault "NOT_MODELLED","sets SPI"self~number "to slave","The master (MSTR) is modelled."
        nss=1
        if new%512//2=1 then nss=new%256//2
        else if self~f("CR2","SSOE")=0 then do; q=s~pinOf(p"NSS"); if q\=="" then do; l=s~level(q); if l==0 then nss=0; end; end
        if nss=0 then do
          s~flagOn(p"SR",32); new=band(new,4294967295-68,4)
          s~machine~note("SPI_NSS","starts SPI"self~number "as master while its select input is low (SSI is 0 with SSM, or the pin NSS): the chip sees another master and turns itself off (MODF)")
        end
        else s~flagOff(p"SR",32)
      end
      s~moves(s~pinsOfUnit("SPI"self~number),"setQuiet",.array~of(name,new)); return new
    end
    when "DR" then do
      if self~f("CR1","SPE")=0 then do; s~machine~note("SPI_OFF","writes" name "while SPI"self~number "is off (SPE is 0): nothing is sent"); return 0; end
      if self~f("SR","TXE")=0 then do; s~machine~note("SPI_OVERRUN","writes" name "while it is still full (TXE is 0): a word is lost"); self~keep("wait",new); return 0; end
      if self~kept("done","")=="" then self~send(new,now)
      else do; self~keep("wait",new); s~flagOff(p"SR",2); end
      return 0
    end
    otherwise return new
  end
::method after
  use arg name
  self~asks
::method asks
  expose p
  if self~f("CR2","TXDMAEN")=1 then if self~f("CR1","SPE")=1 then if self~f("SR","TXE")=1 then self~soc~ask(p"TX")
  if self~f("CR2","RXDMAEN")=1 then if self~f("SR","RXNE")=1 then self~soc~ask(p"RX")
::method send private
  expose p bus
  use arg v,now
  n=1+self~f("CR1","DFF")
  self~keep("sent",self~kept("sent","")d2x(v//256**n,2*n)); self~soc~flagOn(p"SR",128)
  self~keep("done",now+8*n*2**(self~f("CR1","BR")+1)*self~soc~bus(bus))
::method due
  t=self~kept("done",""); if t=="" then return .nil
  return t
::method happen
  expose p
  use arg at
  s=self~soc; self~keep("done",""); n=1+self~f("CR1","DFF"); a=self~kept("answers","")
  v=256**n-1; if a\=="" then do; v=x2d(a~left(2*n)); self~keep("answers",a~substr(2*n+1)); end
  if self~f("SR","RXNE")=1 then s~flagOn(p"SR",64); else do; self~keep("got",v); s~flagOn(p"SR",1); end
  w=self~kept("wait","")
  if w=="" then s~flagOff(p"SR",128)
  else do; self~keep("wait",""); self~send(w,at); s~flagOn(p"SR",2); end
  self~asks
::method people
  if self~kept("sent","")=="" then return .array~new
  return .array~of("SPI" self~number "sent:" self~kept("sent"))

/* ---------- converters ---------- */
/* state: at the place in the regular row, or ""; jat in the injected row; done the clock when the present conversion ends */
::class Stm32Adc subclass CortexPart
::method init
  expose p
  use arg soc,number,words
  self~init:super(soc,number); p="ADC"number"_"
::method mine
  expose p
  a=.array~new; do r over self~soc~file~registers; if r~name~left(5)==p then a~append(r~name); end
  return a
::method lines
  expose p
  return .array~of(.array~of("ADC1_2",p"SR.EOC",p"CR1.EOCIE",p"SR.JEOC",p"CR1.JEOCIE",p"SR.AWD",p"CR1.AWDIE"))
::method f private
  expose p
  use arg r,n
  return self~soc~f(p||r,n)
::method clock private                     /* half clocks of the converter are not needed: twice the length is even */
  s=self~soc
  return s~bus(2)*2*(s~f("RCC_CFGR","ADCPRE")+1)
::method channel private                   /* number in place i of a row */
  use arg i,injected
  if injected then return self~f("JSQR","JSQ"4-self~f("JSQR","JL")+i-1)
  return self~f("SQR"3-(i-1)%6,"SQ"i)
::method length private
  use arg injected
  if self~f("CR1","SCAN")=0 then return 1
  if injected then return self~f("JSQR","JL")+1
  return self~f("SQR1","L")+1
::method begin private
  use arg i,injected,now
  s=self~soc
  if s~hertz/self~clock>14000000 then s~machine~note("ADC_FAST","runs the converter at" show(s~hertz/self~clock/1000000) "MHz; it is made for 14 (ADCPRE)")
  if injected then self~keep("jat",i); else self~keep("at",i)
  c=self~channel(i,injected); r=2-(c>9); t=self~f("SMPR"r,"SMP"c)
  self~keep("done",now+word("14 20 26 41 54 68 84 252",t+1)*self~clock); self~keep("inj",injected)
::method startRegular private
  expose p
  use arg now
  s=self~soc; s~flagOn(p"SR",16)
  if self~kept("jat","")\=="" then do; self~keep("at",1); return; end
  self~begin(1,.false,now)
::method startInjected private
  expose p
  use arg now
  self~soc~flagOn(p"SR",8); self~begin(1,.true,now)          /* a regular conversion under way starts again afterwards */
::method written
  expose p
  use arg name,old,new,now
  s=self~soc; r=name~substr(6)
  select case r
    when "SR" then return band(old,new,4)
    when "CR1" then do
      if band(new,1024+2048+4096,4)>0 then call fault "NOT_MODELLED","converts in parts (DISCEN) or adds the injected row by itself (JAUTO)"
      if new%65536//16>0 then call fault "NOT_MODELLED","joins the two converters (DUALMOD)"
      return new
    end
    when "CR2" then do
      self~keep("go",0)
      if new//2=0 then do; self~keep("done",""); self~keep("at",""); self~keep("jat",""); return band(new,4294967295-6291468,4); end
      if old//2=0 then do; self~keep("ready",now+s~hertz%1000000); return band(new,4294967295-6291456,4); end
      if new%8//2=1 then new=new-8                              /* RSTCAL is done at once */
      if new%4//2=1 then if self~kept("cal","")=="" then self~keep("cal",now+83*self~clock)
      if new%4194304//2=1 then do
        if new%1048576//2=0 | new%131072//8\=7 then s~machine~note("ADC_TRIGGER","sets SWSTART, and EXTTRIG with EXTSEL 7 is not set: nothing is started")
        else self~keep("go",1)
      end
      else if new=old then self~keep("go",1)                     /* ADON written again, alone */
      if new%2097152//2=1 then do
        if new%32768//2=0 | new%4096//8\=7 then s~machine~note("ADC_TRIGGER","sets JSWSTART, and JEXTTRIG with JEXTSEL 7 is not set: nothing is started")
        else self~keep("go",self~kept("go",0)+2)
      end
      return band(new,4294967295-6291456,4)
    end
    when "DR","JDR1","JDR2","JDR3","JDR4" then return old
    otherwise return new
  end
::method after
  use arg name,now
  if name~substr(6)\=="CR2" then return
  g=self~kept("go",0); self~keep("go",0)
  if g>0 then if now<self~kept("ready",0) then self~soc~machine~note("ADC_EARLY","starts a conversion before the converter has settled, 1 microsecond after ADON")
  if g//2=1 then self~startRegular(now)
  if g>1 then self~startInjected(now)
::method reading
  expose p
  use arg name
  if name==p"DR" then self~soc~flagOff(p"SR",2)
  return .nil
::method listens                           /* does it wait for this timer? */
  use arg t
  if self~f("CR2","ADON")=0 then return .false
  return self~regular~left(4)==t | self~injected~left(4)==t
::method regular private
  if self~f("CR2","EXTTRIG")=0 then return ""
  return word("TIM1_CC1 TIM1_CC2 TIM1_CC3 TIM2_CC2 TIM3_TRGO TIM4_CC4 EXTI11 SWSTART",self~f("CR2","EXTSEL")+1)
::method injected private
  if self~f("CR2","JEXTTRIG")=0 then return ""
  return word("TIM1_TRGO TIM1_CC4 TIM2_TRGO TIM2_CC1 TIM3_CC4 TIM4_TRGO EXTI15 JSWSTART",self~f("CR2","JEXTSEL")+1)
::method triggered
  use arg name,now
  if self~f("CR2","ADON")=0 then return
  if self~regular==name then if self~kept("at","")=="" then self~startRegular(now)
  if self~injected==name then if self~kept("jat","")=="" then self~startInjected(now)
::method due
  t=self~kept("done",""); c=self~kept("cal","")
  if t=="" then do; if c=="" then return .nil; return c; end
  if c=="" then return t
  return min(t,c)
::method happen
  expose p
  use arg at
  s=self~soc
  c=self~kept("cal",""); if c\=="" then if c<=at then do; self~keep("cal",""); s~flagOff(p"CR2",4); end
  t=self~kept("done",""); if t=="" | t>at then return
  self~keep("done",""); injected=self~kept("inj",0)
  if injected then i=self~kept("jat"); else i=self~kept("at")
  k=self~channel(i,injected); v=self~measure(k)
  if self~f("CR1","AWDSGL")=0 | self~f("CR1","AWDCH")=k then do
    on="AWDEN"; if injected then on="JAWDEN"
    if self~f("CR1",on)=1 then if v>self~f("HTR","HT") | v<self~f("LTR","LT") then s~flagOn(p"SR",1)
  end
  if injected then do
    v=v-self~f("JOFR"i,"JOFFSET"i); if self~f("CR2","ALIGN")=1 then v=v*8
    s~put(p"JDR"i,(v+65536)//65536)
    if i<self~length(.true) then self~begin(i+1,.true,at)
    else do
      self~keep("jat",""); s~flagOn(p"SR",6)
      a=self~kept("at",""); if a\=="" then self~begin(a,.false,at)
    end
    return
  end
  if self~f("CR2","ALIGN")=1 then v=v*16
  s~put(p"DR",v)
  last=(i>=self~length(.false))
  if last then s~flagOn(p"SR",2)
  if self~f("CR2","DMA")=1 then do; if self~number=1 then s~ask("ADC1"); end
  if \last then self~begin(i+1,.false,at)
  else if self~f("CR2","CONT")=1 then self~begin(1,.false,at)
  else self~keep("at","")
::method measure private
  use arg k
  s=self~soc
  if k>15 then do
    if k>17 | self~number=2 then call fault "NOT_MODELLED","converts channel" k "of ADC"self~number", which has no pin"
    if self~f("CR2","TSVREFE")=0 then s~machine~note("ADC_INTERNAL","converts the temperature or the reference without TSVREFE")
    if k=16 then mv=1430; else mv=1200          /* 25 degrees */
  end
  else do
    if k<8 then pin="PA"k; else if k<10 then pin="PB"k-8; else pin="PC"k-10
    if \s~isPin(pin) then call fault "NO_SUCH_PIN","converts channel" k"," pin", which this package does not have"
    mv=s~at("volt."pin)
    if mv==.nil then do
      l=s~level(pin)
      if l==.nil then call fault "UNINITIALISED","converts" pin "(channel" k"), and nothing is connected to it","Give the voltage: --pin" pin"=1650mV, or in the debugger: pin" pin "1650mV."
      mv=3300*l
    end
  end
  return min(4095,mv*4096%3300)
::method people
  if self~f("CR2","ADON")=0 then return .array~new
  return .array~of("converter" self~number": its clock is" show(self~soc~hertz/self~clock/1000000) "MHz, one round" self~length(.false) "channel(s)")

/* ---------- watchdog, on an oscillator of 40 kHz ---------- */
::class Stm32Iwdg subclass CortexPart
::method mine
  return .array~of("IWDG_KR","IWDG_PR","IWDG_RLR","IWDG_SR")
::method wakes
  return .true
::method time private
  s=self~soc
  return (4*2**min(6,s~get("IWDG_PR"))*(s~get("IWDG_RLR")+1)*s~hertz/40000)%1
::method written
  use arg name,old,new,now
  if name=="IWDG_SR" then return old
  if name=="IWDG_KR" then do
    self~keep("open",(new=21845))
    if new=43690 then if self~kept("done","")\=="" then self~keep("done",now+self~time)
    if new=52428 then self~keep("done",now+self~time)
    return 0
  end
  if self~kept("open",0)=0 then do; self~soc~machine~note("WATCHDOG_LOCKED","writes" name "without 0x5555 in IWDG_KR before: the chip ignores that"); return old; end
  return new
::method due
  t=self~kept("done",""); if t=="" then return .nil
  return t
::method happen
  call fault "WATCHDOG","the watchdog ran out after" self~time "clocks: nobody wrote 0xAAAA to IWDG_KR","A real chip starts again from the beginning now. Which loop takes so long, or does not come to an end?"
::method people
  d=self~kept("done",""); if d=="" then return .array~new
  return .array~of("watchdog:" (self~time*1000/self~soc~hertz)~format(,0) "ms," (d-self~soc~now) "clocks left")

/* ---------- the CRC unit: CRC-32 over words, highest bit first, nothing turned round ---------- */
::class Stm32Crc subclass CortexPart
::method mine
  return .array~of("CRC_DR","CRC_IDR","CRC_CR")
::method written
  use arg name,old,new
  if name=="CRC_CR" then do; if new//2=1 then self~soc~put("CRC_DR",4294967295); return 0; end
  if name=="CRC_IDR" then return new
  v=bxor(old,new,4)
  do 32; if v>=2147483648 then v=bxor(v*2-4294967296,79764919,4); else v=v*2; end
  return v
