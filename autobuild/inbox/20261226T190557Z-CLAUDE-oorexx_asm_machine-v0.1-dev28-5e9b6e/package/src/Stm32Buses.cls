/* Stm32Buses.cls - I2C as master and bxCAN of the STM32F1, each with the other end of its wires.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  From the reference manual RM0008, chapters 24 and 26, and ISO 11898-1.
 * From outside:   I2C1:48 = 1900A5       a device at the 7-bit address 0x48 whose registers from 0 on hold these bytes
 *                 I2C1:50 = 2:FFFF       the same with register numbers of two bytes, as a larger EEPROM has
 *                 I2C1:48 = 01=7F        its registers from 0x01 on change; the others stay            I2C1:48 = ?   unplugged
 *                 CAN1 = on              other nodes are on the bus and acknowledge                    CAN1 = ?     nobody else
 *                 CAN1 = 123#DEADBEEF    another node sends this; 8 digits before # are a 29-bit identifier, #R4 asks for data
 *                 CAN1 = short           the two wires touch: nothing gets through                                                */
::requires "CortexParts.cls"
::options digits 45

/* ---------- I2C ---------- */
/* state: ph what the wires do: 0 nothing, 1 start, 2 address, 3 address acknowledged, 4 byte out, 5 waiting for a byte, 6 byte in, 7 waiting to be read,
 * 8 last byte is in, 9 stop, 10 no answer, 11 start is done; done the clock when 1 2 4 6 9 end; b the byte on the wires, wait the next one, got the
 * last one read, more one behind it; who and way the address and direction; an the answer to the present byte with POS;
 * tNN contents, pNN register number, wNN its bytes, of the device NN; log what went over the bus */
::class Stm32I2c public subclass CortexPart
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-24"
::method init
  expose p n
  use arg soc,number,words
  self~init:super(soc,number); n=number; p="I2C"number"_"
::method mine
  expose p
  a=.array~new; do r over self~soc~file~registers; if r~name~left(5)==p then a~append(r~name); end
  return a
::method lines
  expose p
  a=.array~of(p"EV"); e=.array~of(p"ER")
  do f over "SB ADDR ADD10 STOPF BTF"~makearray(" "); a~append(p"SR1."f); a~append(p"CR2.ITEVTEN"); end
  do f over "TXE RXNE"~makearray(" "); a~append(p"SR1."f); a~append(p"CR2.ITEVTEN+ITBUFEN"); end
  do f over "BERR ARLO AF OVR PECERR TIMEOUT SMBALERT"~makearray(" "); e~append(p"SR1."f); e~append(p"CR2.ITERREN"); end
  return .array~of(a,e)
::method takes
  use arg c,v
  if v=="" then return .true
  if c=="log" then return v~verify("0123456789ABCDEFSPrwN ")=0
  if c~left(1)=="t" then return c~substr(2)~datatype("X") & v~datatype("X") & v~length//2=0 & v~length<=131072
  return v~datatype("W")
::method f private
  expose p
  use arg r,x
  return self~soc~f(p||r,x)
::method sr private                        /* flags of SR1 on or off, by name */
  expose p
  use arg on,names
  m=0; do x over names~makearray(" "); m=m+self~soc~file~named(p"SR1")~fields[x][3]; end
  if on then self~soc~flagOn(p"SR1",m); else self~soc~flagOff(p"SR1",m)
::method bit private                       /* clocks of the core in one clock of the bus */
  expose p n
  c=self~f("CCR","CCR")
  if c=0 then call fault "UNDEFINED_RESULT","uses I2C"n "with 0 in" p"CCR"
  if self~f("CCR","FS")=0 then k=2; else if self~f("CCR","DUTY")=0 then k=3; else k=25
  return k*c*self~soc~bus(1)
::method output
  use arg what
  if self~f("CR1","PE")=1 then return 1      /* open drain at rest */
  return .nil
/* ---- the other end ---- */
::method plug                              /* from outside: address, contents */
  use arg a,v
  a=a~upper
  if v=="?" then do; self~keep("t"a,""); return; end
  parse var v from "=" hex
  if hex\=="" then do
    old=self~kept("t"a,"")
    if old=="" then call fault "BAD_VALUE","there is no device at" a "whose registers could change"
    if \from~datatype("X") | \hex~datatype("X") | hex~length//2=1 then call fault "BAD_VALUE",v "is not a register and bytes, like 01=7F"
    if x2d(from)*2+hex~length>old~length then call fault "BAD_VALUE","the device at" a "has only" old~length%2 "registers"
    self~keep("t"a,old~overlay(hex~upper,2*x2d(from)+1)); return
  end
  parse var v w ":" hex; if hex=="" then do; hex=w; w=1; end
  if wordpos(w,"1 2")=0 | \hex~datatype("X") | hex~length//2=1 | hex~length>131072 then call fault "BAD_VALUE",v~left(40)~strip "are not the bytes of a device","Give them in hexadecimal: I2C1:48=1900. With register numbers of two bytes: 2:1900."
  self~keep("t"a,hex~upper); self~keep("w"a,w); self~keep("p"a,0)
::method log private
  use arg t
  l=self~kept("log","")t; if l~length>3000 then l=l~right(2000); self~keep("log",l)
::method pointer private
  use arg a
  return self~kept("p"a,0)//(self~kept("t"a,"")~length%2)
::method give private                      /* the device sends the next byte */
  a=self~kept("who"); a=d2x(a,2); t=self~kept("t"a,""); if t=="" then return 255
  q=self~pointer(a); self~keep("p"a,q+1)
  return x2d(t~substr(2*q+1,2))
::method swallow private                   /* it takes one: first the register number, then data */
  use arg v
  a=d2x(self~kept("who"),2); t=self~kept("t"a,""); if t=="" then return
  k=self~kept("k",0); w=self~kept("w"a,1); self~keep("k",k+1)
  if k<w then do; if k=0 then self~keep("p"a,v); else self~keep("p"a,256*self~kept("p"a,0)+v); return; end
  q=self~pointer(a); self~keep("t"a,t~overlay(d2x(v,2),2*q+1)); self~keep("p"a,q+1)
/* ---- the master ---- */
::method go private                        /* the wires are busy for so many clocks of the bus */
  use arg ph,bits,now
  self~keep("ph",ph); self~keep("done",now+bits*self~bit)
::method halt private
  use arg ph
  self~keep("ph",ph); self~keep("done","")
::method turn private                      /* between two bytes: stop, start again, or wait */
  expose p n
  use arg now
  ph=self~kept("ph",0)
  if wordpos(ph,"5 7 8 10 11")>0 & self~f("CR1","STOP")=1 then do
    if ph=7 then if self~kept("acked",0)=1 then self~soc~machine~note("I2C_NO_NACK","stops reading on I2C"n "after a byte that was acknowledged: a real device may hold the line for the next one. Clear ACK before the last byte.")
    self~sr(0,"TXE BTF"); self~go(9,1,now); return .true
  end
  if wordpos(ph,"0 5 7 8 10")>0 & self~f("CR1","START")=1 & self~f("CR1","PE")=1 then do
    self~sr(0,"TXE BTF"); self~checkSetting; self~go(1,1,now); self~soc~setF(p"SR2","BUSY",1); return .true
  end
  return .false
::method checkSetting private
  expose p n
  s=self~soc; m=s~hertz/s~bus(1)/1000000; h=s~hertz/self~bit
  if self~f("CR2","FREQ")\=m%1 then s~machine~note("I2C_FREQ","starts I2C"n "with FREQ" self~f("CR2","FREQ")", and its clock is" m~format(,2)~strip("T","0")~strip("T",".") "MHz")
  top=100000; if self~f("CCR","FS")=1 then top=400000
  if h>top*1.01 then s~machine~note("I2C_TOO_FAST","runs I2C"n "at" (h/1000)~format(,0) "kHz; this mode is made for" top%1000)
  do w over .array~of("SCL","SDA")
    q=s~pinOf(p||w); if q=="" then iterate
    if s~setting(q)<12 then s~machine~note("I2C_PIN","starts I2C"n", and" q "("w") is not set as an alternate function with open drain: on a board the devices could not answer")
  end
::method due
  t=self~kept("done",""); if t=="" then return .nil
  return t
::method happen
  expose p n
  use arg at
  s=self~soc; ph=self~kept("ph",0); self~keep("done","")
  select case ph
    when 1 then do
      s~setF(p"CR1","START",0); s~setF(p"SR2","MSL",1); s~setF(p"SR2","TRA",0); self~halt(11); self~log(" S"); self~sr(1,"SB")
    end
    when 2 then do
      a=d2x(self~kept("who"),2); r=self~kept("way"); self~log(a||word("w r",r+1))
      if self~kept("t"a,"")=="" then do; self~log("N"); self~halt(10); self~sr(1,"AF"); self~turn(at); return; end
      self~keep("k",0); s~setF(p"SR2","TRA",1-r); self~halt(3); self~sr(1,"ADDR")
    end
    when 4 then do
      v=self~kept("b"); self~log(d2x(v,2)); self~swallow(v)
      if self~f("CR1","STOP")=1 | self~f("CR1","START")=1 then if self~kept("wait","")\=="" then do
        if self~f("CR1","STOP")=1 then s~machine~note("I2C_STOP_EARLY","ends a transfer on I2C"n "while" p"DR still holds a byte: it is not sent. Wait for TXE or BTF first."); self~keep("wait","")
      end
      w=self~kept("wait",""); self~halt(5)
      if w\=="" then do; self~keep("wait",""); self~keep("b",w); self~go(4,9,at); self~sr(1,"TXE"); self~asks; return; end
      if \self~turn(at) then self~sr(1,"BTF")
    end
    when 6 then do
      v=self~kept("b"); self~log(d2x(v,2)); ack=self~f("CR1","ACK")
      if self~f("CR1","POS")=1 then do; ack=self~kept("an",1); self~keep("an",self~f("CR1","ACK")); end
      if self~f("CR2","DMAEN")=1 & self~f("CR2","LAST")=1 then if s~transfersLeft(p"RX")=1 then ack=0
      self~keep("acked",ack)
      full=self~f("SR1","RXNE")
      if full then do; self~keep("more",v); self~halt(8-ack); self~sr(1,"BTF"); end
      else do; self~keep("got",v); self~halt(8-ack); self~sr(1,"RXNE"); self~asks; end
      if self~kept("ph")=7 | self~kept("ph")=8 then if \self~turn(at) then if self~kept("ph")=7 & self~kept("more","")=="" then self~receive(at)
    end
    when 9 then do
      s~setF(p"CR1","STOP",0); s~setF(p"SR2","MSL",0); s~setF(p"SR2","BUSY",0); s~setF(p"SR2","TRA",0); self~halt(0); self~log("P"); self~turn(at)
    end
    otherwise nop
  end
::method receive private
  use arg now
  self~keep("b",self~give); self~go(6,9,now)
::method reading
  expose p n
  use arg name,now
  s=self~soc
  select case name~substr(6)
    when "SR1" then do; self~keep("seen",1+self~f("SR1","ADDR")); return .nil; end
    when "SR2" then do
      v=s~get(name)
      if self~kept("seen",0)>0 & self~kept("ph",0)=3 then do          /* SR1, then SR2: the address phase is over */
        if self~kept("seen")=1 then s~machine~note("I2C_ADDR_UNSEEN","reads" name", and that clears ADDR on I2C"n", which has come after" p"SR1 was read: the program never sees that the device answered. RM0008 warns of this at SR2; read SR1 first.")
        self~sr(0,"ADDR")
        if self~kept("way")=1 then do; self~keep("an",1); self~keep("more",""); self~receive(now); end
        else do; self~halt(5); if \self~turn(now) then do; self~sr(1,"TXE"); self~asks; end; end
      end
      self~keep("seen",0); return v
    end
    when "DR" then do
      v=self~kept("got",0); m=self~kept("more","")
      if m\=="" then do; self~keep("got",m); self~keep("more",""); self~sr(0,"BTF"); end; else self~sr(0,"RXNE")
      ph=self~kept("ph",0)
      if ph=7 & m\=="" then if \self~turn(now) then self~receive(now)
      self~asks
      return v
    end
    otherwise return .nil
  end
::method written
  expose p n
  use arg name,old,new,now
  s=self~soc
  select case name~substr(6)
    when "SR1" then return band(old,bor(new,255,4),4)
    when "SR2" then return old
    when "CR1" then do
      if band(new,2+16+32+64+4096+8192,4)>0 then call fault "NOT_MODELLED","sets I2C"n "to SMBus, packet checking or the general call"
      if new//2=0 | new>=32768 then do        /* off, or reset by software */
        do k over .array~of("done","wait","more"); self~keep(k,""); end
        self~keep("ph",0); s~put(p"SR1",0); s~put(p"SR2",0); self~keep("seen",0)
        if new>=32768 then do; do r over .array~of("CR2","OAR1","OAR2","CCR"); s~put(p||r,0); end; s~put(p"TRISE",2); return 32768; end
        return band(new,4294967295-768,4)
      end
      s~moves(s~pinsOfUnit("I2C"n),"setQuiet",.array~of(name,new)); return new
    end
    when "CCR" then do
      if self~f("CR1","PE")=1 then s~machine~note("I2C_ON","writes" name "while I2C"n "is on: the manual allows that only with PE 0")
      return new
    end
    when "DR" then do
      v=new//256; ph=self~kept("ph",0)
      if ph=11 then do
        self~keep("seen",0)
        if v>=240 & v<248 then call fault "NOT_MODELLED","addresses a device with 10 bits on I2C"n
        self~sr(0,"SB"); self~keep("who",v%2); self~keep("way",v//2); self~go(2,9,now); return 0
      end
      if self~f("SR2","TRA")=0 | wordpos(ph,"4 5")=0 then do; s~machine~note("I2C_IDLE","writes" name "while no transfer to a device is under way: nothing is sent"); return 0; end
      self~sr(0,"BTF")
      if ph=5 then do; self~keep("b",v); self~go(4,9,now); end
      else do
        if self~kept("wait","")\=="" then s~machine~note("I2C_OVERRUN","writes" name "while it is still full (TXE is 0): a byte is lost")
        self~keep("wait",v); self~sr(0,"TXE")
      end
      return 0
    end
    otherwise return new
  end
::method after
  expose p
  use arg name,now
  if name==p"CR1" then do
    if self~f("CR1","STOP")=1 & self~kept("ph",0)=0 then self~soc~setF(p"CR1","STOP",0)
    self~turn(now)
  end
  if name==p"CR2" | name==p"DR" then self~asks
::method asks
  expose p
  if self~f("CR2","DMAEN")=0 then return
  if self~f("SR1","TXE")=1 & self~f("SR2","TRA")=1 then self~soc~ask(p"TX")
  if self~f("SR1","RXNE")=1 then self~soc~ask(p"RX")
::method people
  expose n
  s=self~soc; a=.array~new
  if self~f("CR1","PE")=1 & self~f("CCR","CCR")>0 then a~append("I2C" n":" (s~hertz/self~bit/1000)~format(,1)~strip("T","0")~strip("T",".") "kHz")
  l=self~kept("log",""); if l\=="" then a~append("  on the bus:" l~right(min(l~length,150))~strip)
  do x=0 to 127; h=d2x(x,2); t=self~kept("t"h,""); if t\=="" then a~append("  device" h":" t~left(min(64,t~length))copies("...",t~length>64)); end
  return a

/* ---------- CAN ---------- */
/* state: tN a mailbox waits 1 or is on the wires 2; done the clock when the wires are free; busy what is on them: 1 to 3 a mailbox, 4 a frame from
 * outside, 5 an error; q frames from outside that wait, in register form; f0 f1 the two FIFOs; there: other nodes 1, short 2; sync, boff, free, go: clocks;
 * log the frames that were sent */
::class Stm32Can public subclass CortexPart
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-24"
::method mine
  a=.array~new; do r over self~soc~file~registers; if r~name~left(5)=="CAN1_" then a~append(r~name); end
  return a
::method lines
  t=.array~of("USB_HP_CAN1_TX"); do i=0 to 2; t~append("CAN1_TSR.RQCP"i); t~append("CAN1_IER.TMEIE"); end
  a=.array~of(t); v=.array~of("USB_LP_CAN1_RX0","CAN1_RX1")
  do i=0 to 1; a~append(.array~of(v[i+1],"CAN1_RF"i"R.FMP"i,"CAN1_IER.FMPIE"i,"CAN1_RF"i"R.FULL"i,"CAN1_IER.FFIE"i,"CAN1_RF"i"R.FOVR"i,"CAN1_IER.FOVIE"i)); end
  a~append(.array~of("CAN1_SCE","CAN1_MSR.ERRI","CAN1_IER.ERRIE","CAN1_MSR.WKUI","CAN1_IER.WKUIE","CAN1_MSR.SLAKI","CAN1_IER.SLKIE"))
  return a
::method takes
  use arg c,v
  if v=="" then return .true
  if c=="log" then return v~verify("0123456789ABCDEFR#. ")=0
  if c=="q" | c=="f0" | c=="f1" then return v~datatype("X") & v~length//32=0
  return v~datatype("W")
::method f private
  use arg r,x
  return self~soc~f("CAN1_"r,x)
::method bit private                       /* clocks of the core for one bit */
  return (self~f("BTR","BRP")+1)*(3+self~f("BTR","TS1")+self~f("BTR","TS2"))*self~soc~bus(1)
::method output
  use arg what
  if what=="TX" then if self~f("MCR","SLEEP")=0 then return 1
  return .nil
/* ---- frames: four words as in the registers, 32 digits ---- */
::method frameOf                           /* 123#DEAD -> words */
  use arg t
  parse upper var t id "#" d
  bad=(t~pos("#")=0 | \id~datatype("X") | wordpos(id~length,"3 8")=0); n=0; r=0
  if d~left(1)=="R" then do; r=1; n=d~substr(2); if n=="" then n=0; if \n~datatype("W") then bad=.true; d=""; end
  else do; n=d~length/2; if d\=="" then if \d~datatype("X") then bad=.true; end
  if \bad then if n>8 | n<0 | n\=n%1 then bad=.true
  if \bad then do; v=x2d(id); if id~length=3 & v>2047 | v>536870911 then bad=.true; end
  if bad then call fault "BAD_VALUE",t "is no CAN frame","Write 123#DEADBEEF with 3 digits of identifier or 8 for a long one, 123#R4 to ask for data, or: on, short, ?"
  if id~length=3 then w=v*2097152; else w=v*8+4
  d=d~left(16,"0")
  return d2x(w+2*r,8)d2x(n,8)d~substr(7,2)d~substr(5,2)d~substr(3,2)d~left(2)d~substr(15,2)d~substr(13,2)d~substr(11,2)d~substr(9,2)
::method textOf                            /* and back */
  use arg w
  a=x2d(w~left(8)); n=min(8,x2d(w~substr(9,8))//16)
  if a%4//2 then t=d2x(a%8,8); else t=d2x(a%2097152,3)
  if a%2//2 then return t"#R"n
  return t"#"||(w~substr(17,8)~x2c~reverse||w~substr(25,8)~x2c~reverse)~c2x~left(2*n)
::method header private                    /* the bits that decide who goes first, and the rest of the control field */
  use arg w
  a=x2d(w~left(8)); id=a%2097152; r=a%2//2
  if a%4//2 then return x2b(d2x(id,3))~right(11)"11"x2b(d2x(a%8//262144,5))~right(18)r
  return x2b(d2x(id,3))~right(11)r"0"
::method frameBits                         /* length on the wires with the stuffed bits, without the pause behind it */
  use arg w
  a=x2d(w~left(8)); n=x2d(w~substr(9,8))//16; b="0"self~header(w); if a%4//2 then b=b"00"; else b=b"0"
  b=b||x2b(d2x(n)); if a%2//2=0 then b=b||x2b((w~substr(17,8)~x2c~reverse||w~substr(25,8)~x2c~reverse)~c2x)~left(8*min(n,8))
  crc=0
  do i=1 to b~length; t=(b~subchar(i)\=crc%16384); crc=crc*2//32768; if t then crc=bxor(crc,17817,2); end
  b=b||x2b(d2x(crc,4))~right(15); k=0; last=""; extra=0
  do i=1 to b~length
    c=b~subchar(i); if c==last then k=k+1; else do; k=1; last=c; end
    if k=5 then do; extra=extra+1; last=1-c; k=1; end
  end
  return b~length+extra+10
/* ---- from outside ---- */
::method plug
  use arg v
  select case v~lower
    when "?" then self~keep("there",0)
    when "on" then self~keep("there",1)
    when "short" then self~keep("there",2)
    otherwise do; w=self~frameOf(v); if self~kept("there",0)=0 then self~keep("there",1); self~keep("q",self~kept("q","")w); end
  end
  if self~kept("done","")=="" then self~keep("go",self~soc~now)          /* what comes at the same moment takes part */
/* ---- the wires ---- */
::method running private
  return self~f("MSR","INAK")=0 & self~f("MSR","SLAK")=0
::method mailbox private
  use arg i
  r=""; do x over .array~of("TI","TDT","TDL","TDH"); r=r||d2x(self~soc~get("CAN1_"||x||i"R"),8); end
  return d2x(x2d(r~left(8))-x2d(r~left(8))//2,8)d2x(x2d(r~substr(9,8))//16,8)r~substr(17)
::method start private                     /* the wires are free: who begins? */
  use arg now
  if self~kept("done","")\=="" then return
  mine=""; key=""
  if self~running & self~f("ESR","BOFF")=0 then do i=0 to 2
    if self~kept("t"i,0)=0 then iterate
    w=self~mailbox(i); if self~f("MCR","TXFP")=1 then k=self~kept("o"i,0)~right(20,"0"); else k=self~header(w)
    if key=="" | k<<key then do; key=k; mine=i; end
  end
  q=self~kept("q",""); out=0; there=self~kept("there",0)
  if q\=="" & there=1 then do j=1 to q~length by 32; k=self~header(q~substr(j,32)); if out=0 | k<<best then do; best=k; out=j; end; end
  if mine\=="" & out>0 & self~f("BTR","LBKM")=0 then do
    if best<<self~header(self~mailbox(mine)) then do
      if self~f("MCR","NART")=1 then do; self~finish(mine,"ALST"); mine=""; end
      else mine=""
    end
    else out=0
  end
  if mine\=="" then do
    self~checkPins; w=self~mailbox(mine); self~keep("t"mine,2); self~keep("busy",mine+1)
    if self~f("BTR","LBKM")=0 then do
      if self~f("BTR","SILM")=1 then call fault "NOT_MODELLED","sends on CAN in silent mode without loop back; nobody could see the frame"
      if there\=1 then do                      /* the frame breaks: at once on a short, at the acknowledge with nobody there */
        self~keep("bad",5-2*(there=0)); n=20; if there=0 then n=self~frameBits(w)-8+20
        self~keep("done",now+n*self~bit); return
      end
    end
    self~keep("bad",0); self~keep("done",now+self~frameBits(w)*self~bit); return
  end
  if out>0 then do
    w=q~substr(out,32); self~keep("q",q~delstr(out,32)); self~keep("in",x2d(w)); self~keep("busy",4)
    b=1; if self~running then b=self~bit
    self~keep("done",now+self~frameBits(w)*b)
  end
::method checkPins private
  s=self~soc; if self~f("BTR","LBKM")=1 then return
  q=s~pinOf("CAN1_TX"); if q\=="" then if s~setting(q)<8 | s~setting(q)//4=0 then s~machine~note("CAN_PIN","sends on CAN, and" q "is not set as an alternate function output: nothing leaves the chip")
::method finish private                    /* mailbox i is done: TXOK, ALST or TERR */
  use arg i,how
  s=self~soc; self~keep("t"i,0); s~setF("CAN1_TI"i"R","TXRQ",0)
  s~setF("CAN1_TSR","TME"i,1); if how\=="" then s~setF("CAN1_TSR",how||i,1); s~setF("CAN1_TSR","RQCP"i,1)
::method due
  t=.nil
  do k over .array~of("done","sync","boff","free","go"); d=self~kept(k,""); if d\=="" then if t==.nil then t=d; else t=min(t,d); end
  return t
::method happen
  use arg at
  s=self~soc
  d=self~kept("boff",""); if d\=="" then if d<=at then do
    self~keep("boff",""); s~put("CAN1_ESR",0); self~start(at)
  end
  d=self~kept("sync",""); if d\=="" then if d<=at then do; self~keep("sync",""); s~setF("CAN1_MSR","INAK",0); s~setF("CAN1_MSR","SLAK",0); self~start(at); end
  d=self~kept("go",""); if d\=="" then if d<=at then do; self~keep("go",""); self~start(at); end
  d=self~kept("free",""); if d\=="" then if d<=at then do; self~keep("free",""); self~keep("done",""); self~start(at); return; end
  d=self~kept("done",""); if d=="" | d>at | self~kept("free","")\=="" then return
  b=self~kept("busy")
  if b=4 then do
    w=d2x(self~kept("in"),32); self~keep("in","")
    if self~running then do; self~arrives(w); r=self~f("ESR","REC"); if r>0 then s~setF("CAN1_ESR","REC",r-1); end
    else if self~f("MSR","SLAK")=1 then do
      s~flagOn("CAN1_MSR",8)
      if self~f("MCR","AWUM")=1 then do; s~setF("CAN1_MCR","SLEEP",0); self~mode(at); end
    end
  end
  else do
    i=b-1; w=self~mailbox(i); e=self~kept("bad",0)
    if e=0 then do
      l=self~kept("log","") self~textOf(w); if l~length>3000 then l=l~right(2000); self~keep("log",l)
      self~finish(i,"TXOK"); t=self~f("ESR","TEC"); if t>0 then s~setF("CAN1_ESR","TEC",t-1)
      s~setF("CAN1_ESR","LEC",0); self~levels
      if self~f("BTR","LBKM")=1 then self~arrives(w)
    end
    else do
      if e=3 then s~machine~note("CAN_ALONE","sends on CAN, and nobody acknowledges the frame. Other nodes come with: --pin CAN1=on")
      t=self~f("ESR","TEC"); if e\=3 | t<128 then t=t+8
      s~setF("CAN1_ESR","LEC",e); self~keep("t"i,1)
      if self~f("MCR","NART")=1 | self~kept("ab"i,0)=1 then self~finish(i,"TERR")
      if t>255 then do; s~setF("CAN1_ESR","TEC",255); s~setF("CAN1_ESR","BOFF",1); if self~f("MCR","ABOM")=1 then self~keep("boff",at+1408*self~bit); end
      else s~setF("CAN1_ESR","TEC",t)
      self~levels(.true)
    end
    self~keep("ab"i,0)
  end
  g=1; if self~running then g=self~bit
  self~keep("done",at+3*g); self~keep("free",at+3*g)          /* the pause between two frames */
::method levels private                    /* warning, passive, off; ERRI when an enabled one comes */
  use arg error=.false
  s=self~soc; t=max(self~f("ESR","TEC"),self~f("ESR","REC")); new=.false
  do x over .array~of("EWGF 96 EWGIE","EPVF 128 EPVIE")
    parse var x flg n e; v=(t>=n); if v & self~f("ESR",flg)=0 & self~f("IER",e)=1 then new=.true
    if v\=self~f("ESR",flg) then s~setF("CAN1_ESR",flg,v)
  end
  if error then do
    if self~f("ESR","BOFF")=1 & self~f("IER","BOFIE")=1 then new=.true
    if self~f("IER","LECIE")=1 then new=.true
  end
  if new then s~flagOn("CAN1_MSR",4)
/* ---- receiving ---- */
::method arrives private
  use arg w
  if self~f("FMR","FINIT")=1 then return
  m=self~match(w); if m==.nil then return
  parse var m k fmi
  s=self~soc; w=w~left(8)d2x(x2d(w~substr(9,8))//16+256*fmi,8)w~substr(17); q=self~kept("f"k,"")
  if q~length=96 then do
    s~setF("CAN1_RF"k"R","FOVR"k,1)
    s~machine~note("CAN_OVERRUN","receives a frame on CAN while FIFO" k "holds three that nobody read: one is lost")
    if self~f("MCR","RFLM")=0 then q=q~left(64)w
  end
  else q=q||w
  self~keep("f"k,q); if q~length=96 then s~setF("CAN1_RF"k"R","FULL"k,1)
  self~show(k)
::method show private                      /* the oldest frame of a FIFO stands in the registers */
  use arg k
  s=self~soc; q=self~kept("f"k,""); i=1
  if q\=="" then do x over .array~of("RI","RDT","RDL","RDH"); s~put("CAN1_"||x||k"R",x2d(q~substr(i,8))); i=i+8; end
  s~setF("CAN1_RF"k"R","FMP"k,q~length%32)
::method match private                     /* "FIFO number-of-the-filter" of the filter that takes it, or .nil */
  use arg w
  s=self~soc; a=x2d(w~left(8)); a=a-a//2; best=""; n.0=0; n.1=0
  short=a%2097152*32+a%2//2*16+a%4//2*8+(a%8//262144)%32768
  do i=0 to 13
    k=self~f("FFA1R","FFA"i); wide=self~f("FS1R","FSC"i); list=self~f("FM1R","FBM"i); on=self~f("FA1R","FACT"i)
    x=s~get("CAN1_F"i"R1"); y=s~get("CAN1_F"i"R2")
    if wide then do; if list then t=.array~of(x-x//2=a,y-y//2=a); else t=.array~of(band(bxor(x,a,4),y-y//2,4)=0); end
    else do
      x1=x//65536; x2=x%65536; y1=y//65536; y2=y%65536
      if list then t=.array~of(x1=short,x2=short,y1=short,y2=short)
      else t=.array~of(band(bxor(x1,short,2),x2,2)=0,band(bxor(y1,short,2),y2,2)=0)
    end
    do j=1 to t~items
      if on & t[j] then do; key=(1-wide)(1-list)n.k~right(3,"0"); if best=="" | key<<best then do; best=key; found=k n.k; end; end
      n.k=n.k+1
    end
  end
  if best=="" then return .nil
  return found
/* ---- the registers ---- */
::method mode private
  use arg now
  s=self~soc; self~keep("sync","")
  if self~f("MCR","INRQ")=1 then do                 /* a frame under way is finished first on the chip; here the request wins at once */
    s~setF("CAN1_MSR","SLAK",0); s~setF("CAN1_MSR","INAK",1)
    if self~f("ESR","BOFF")=1 then do; s~put("CAN1_ESR",0); self~keep("boff",""); end
  end
  else if self~f("MCR","SLEEP")=1 then do
    if self~f("MSR","SLAK")=0 then do; s~setF("CAN1_MSR","INAK",0); s~setF("CAN1_MSR","SLAK",1); if self~f("IER","SLKIE")=1 then s~flagOn("CAN1_MSR",16); end
  end
  else if \self~running then do
    if self~kept("there",0)=2 & self~f("BTR","LBKM")=0 then return          /* it waits for 11 quiet bits */
    self~keep("sync",now+11*self~bit)
  end
::method look
  use arg name
  if name\=="CAN1_TSR" then return .nil
  v=self~soc~get(name); v=v-v%16777216//4*16777216-v%536870912*536870912; free=""; key=""; low=""; n=0
  do i=0 to 2
    if self~kept("t"i,0)=0 then do; if free=="" then free=i; iterate; end
    n=n+1; k=self~header(self~mailbox(i)); if low=="" | k>>=key then do; key=k; low=i; end
  end
  if free=="" then free=low
  v=v+free*16777216; if n>1 then v=v+2**(29+low)
  return v
::method reading
  use arg name
  return self~look(name)
::method written
  use arg name,old,new,now
  s=self~soc; r=name~substr(6)
  select
    when r=="MCR" then do
      if new%128//2=1 then call fault "NOT_MODELLED","stamps CAN frames with the time (TTCM)"
      if new%32768//2=1 then do
        do k over .array~of("t0","t1","t2","done","sync","boff","free","f0","f1","busy"); self~keep(k,""); end
        do i=0 to 2; self~keep("t"i,0); end
        do x over .array~of("MSR","TSR","RF0R","RF1R","IER","ESR","MCR"); s~put("CAN1_"||x,s~file~named("CAN1_"||x)~start); end
        return s~file~named(name)~start
      end
      return new
    end
    when r=="MSR" then return band(old,4294967295-band(new,28,4),4)
    when r=="TSR" then do
      v=old
      do i=0 to 2
        b=new%256**i//256
        if b//2=1 then v=band(v,4294967295-15*256**i,4)
        if b>127 then do; if self~kept("t"i,0)=1 then do; s~put(name,v); self~finish(i,""); v=s~get(name); end; else if self~kept("t"i,0)=2 then self~keep("ab"i,1); end
      end
      return v
    end
    when r=="RF0R" | r=="RF1R" then do
      k=r~substr(3,1); v=band(old,4294967295-band(new,24,4),4); s~put(name,v)
      if new%32//2=1 then do
        q=self~kept("f"k,""); if q\=="" then do; self~keep("f"k,q~substr(33)); s~setF(name,"FULL"k,0); self~show(k); end
      end
      return s~get(name)
    end
    when r=="ESR" then return band(old,4294967295-112,4)+band(new,112,4)
    when r=="BTR" then do
      if self~f("MSR","INAK")=0 then do; s~machine~note("CAN_NOT_INIT","writes" name "outside the initialisation mode (INAK is 0): the chip ignores that"); return old; end
      return new
    end
    when wordpos(r,"FM1R FS1R FFA1R")>0 then do
      if self~f("FMR","FINIT")=0 then do; s~machine~note("CAN_FILTER","writes" name "while the filters are in use (FINIT is 0): the chip ignores that"); return old; end
      return new
    end
    when r~left(1)=="F" & r~left(2)\=="FM" & r~left(2)\=="FA" then do
      parse var r "F" i "R" .
      if self~f("FMR","FINIT")=0 & self~f("FA1R","FACT"i)=1 then do; s~machine~note("CAN_FILTER","writes" name "while that filter is active: the chip ignores that"); return old; end
      return new
    end
    when r~left(1)=="T" then do
      i=r~right(2)~left(1)
      if self~kept("t"i,0)>0 then do; s~machine~note("CAN_MAILBOX","writes" name "while mailbox" i "is waiting or sending: the chip ignores that"); return old; end
      return new
    end
    when r~left(1)=="R" then return old
    otherwise return new
  end
::method after
  use arg name,now
  r=name~substr(6)
  if r=="MCR" then self~mode(now)
  if r~left(2)=="TI" then do
    i=r~substr(3,1); s=self~soc
    if s~get(name)//2=1 & self~kept("t"i,0)=0 then do
      self~keep("t"i,1); self~keep("o"i,now); s~flagOff("CAN1_TSR",15*256**i); s~setF("CAN1_TSR","TME"i,0); self~start(now)
    end
  end
::method people
  if self~kept("there",0)=0 & \self~running then return .array~new
  s=self~soc; where=word("nobody_else others_on_the_bus short_circuit",self~kept("there",0)+1)~translate(" ","_"); a=.array~new
  if self~running then a~append("CAN:" (s~hertz/self~bit/1000)~format(,1)~strip("T","0")~strip("T",".") "kbit/s," where", errors" self~f("ESR","TEC") "sending" self~f("ESR","REC") "receiving"copies(", BUS OFF",self~f("ESR","BOFF")))
  else a~append("CAN: not started," where)
  l=self~kept("log",""); if l\=="" then a~append("  sent:"l~right(min(l~length,150)))
  return a
