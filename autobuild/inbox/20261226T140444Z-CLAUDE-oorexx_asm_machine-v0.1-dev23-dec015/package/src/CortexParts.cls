/* CortexParts.cls - what ARM puts around every Cortex-M3: interrupt controller, system timer, control block, cycle counter.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * From DDI 0403 (ARMv7-M) and DDI 0337 (Cortex-M3).  No maker of chips is named here.  CortexSoc is a device with 32-bit registers:
 *   a source of an interrupt is a line, the OR of (flag and enable) over its pairs; a line that rises sets the pending bit, and
 *   a line that is still up when its handler ends sets it again.
 * State beside the registers: act, the exceptions being handled, the last one innermost; systick.0.s and .v, a clock and the count then. */
::requires "SocDevice.cls"
::options digits 45

::class CortexParts public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-24"
::method part class
  use arg soc,kind,number,words
  select case kind
    when "nvic" then return .CortexNvic~new(soc,number,words)
    when "systick" then return .CortexTick~new(soc,number,words)
    when "scb" then return .CortexScb~new(soc,number,words)
    when "dwt" then return .CortexDwt~new(soc,number,words)
    otherwise return .nil
  end

::class CortexSoc public subclass SocDevice
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-24"
::attribute vectors get
::method init
  expose lines lineRegs best vectors
  use arg file,partsFor,options=.nil
  lines=.directory~new; lineRegs=.directory~new; best=.nil; vectors=0
  self~init:super(file,partsFor,options)
  self~set("act","")
  do x over self~parts; do s over x~lines    /* arrays: vector name, then pairs of FLAGREGISTER.FIELD and ENABLEREGISTER.FIELD */
    v=file~vectorOf(s[1]); if v=0 then call fault "BAD_SOC_FILE","there is no vector" s[1]
    if lines[v]==.nil then lines[v]=.array~new
    do i=2 to s~items by 2
      parse value s[i] s[i+1] with f "." fb e "." eb
      a=file~named(f)~fields[fb]; m=0             /* EN1+EN2: both must be set */
      do x over eb~makearray("+"); m=m+file~named(e)~fields[x][3]; end
      lines[v]~append(.array~of(f,a[3],a[4],e,m))
      do n over .array~of(f,e); if lineRegs[n]==.nil then lineRegs[n]=.set~new; lineRegs[n]~put(v); end
    end
  end; end
::method accepts
  use arg key,value
  if key=="act" then return value=="" | value~space(0)~datatype("W")
  return self~accepts:super(key,value)
::method f                                 /* a field of a register */
  expose file_
  use arg name,field
  if \var("FILE_") then file_=self~file
  d=file_~named(name)~fields[field]
  return self~at(name)%d[3]//d[4]
::method setF
  use arg name,field,v
  d=self~file~named(name)~fields[field]; old=self~at(name)
  self~put(name,old-old%d[3]//d[4]*d[3]+v*d[3])

/* ---- lines and exceptions ---- */
::method line                              /* is this request up? */
  expose lines
  use arg v
  if lines[v]==.nil then return .false
  do p over lines[v]
    if self~at(p[1])%p[2]//p[3]>0 then if band(self~at(p[4]),p[5],4)=p[5] then return .true
  end
  return .false
::method put
  expose lineRegs best
  use arg n,v
  up=.nil
  if lineRegs[n]\==.nil then do; up=.array~new; do k over lineRegs[n]; if \self~line(k) then up~append(k); end; end
  self~put:super(n,v); best=.nil
  if up\==.nil then do k over up; if self~line(k) then self~latch(k); end
::method putBack
  expose best
  use arg key,value
  best=.nil; self~putBack:super(key,value)
::method latch                             /* the pending bit of an outside interrupt */
  use arg v
  i=v-16; self~flagOn("NVIC_ISPR"i%32,2**(i//32))
::method unlatch
  use arg v
  i=v-16; self~flagOff("NVIC_ISPR"i%32,2**(i//32))
::method isActive
  use arg v
  return wordpos(v,self~at("act"))>0
::method priority                          /* as a number of 8 bits; negative ones cannot be changed */
  use arg v
  if v=2 then return -2
  if v=3 then return -1
  if v<16 then return self~at("SCB_SHPR"v%4)%256**(v//4)//256
  return self~at("NVIC_IPR"||(v-16)%4)%256**((v-16)//4)//256
::method group                             /* the part of a priority that can interrupt */
  use arg p
  if p<0 then return p
  m=2**(self~at("SCB_AIRCR")%256//8+1)
  return p-p//m
::method urgent private                    /* array: vector, its group priority; the one that goes first, whatever holds it back */
  expose best
  if best\==.nil then return best
  v=0; p=0
  do k over self~waiting; q=self~priority(k); if v=0 | q<p then do; v=k; p=q; end; end
  best=.array~of(v,self~group(p))
  return best
::method waiting_ 
  return self~waiting
::method waiting private                   /* everything that is pending and enabled, the lowest vector first */
  a=.array~new; i=self~at("SCB_ICSR")
  if i%2147483648=1 then a~append(2)
  if self~at("SCB_SHCSR")%32768//2=1 then a~append(11)
  if i%268435456//2=1 then a~append(14)
  if i%67108864//2=1 then a~append(15)
  w=0
  do forever
    p=self~at("NVIC_ISPR"w); if p==.nil then leave
    if p\=0 then do
      p=band(p,self~at("NVIC_ISER"w),4)
      do b=0 while p>0; if p//2=1 then a~append(16+32*w+b); p=p%2; end
    end
    w=w+1
  end
  return a
::method level_ private                    /* how urgent is what runs now?  masked: without PRIMASK, for WFI */
  use arg masked=.true
  cpu=self~machine~cpu; e=256
  do v over self~at("act")~makearray(" "); e=min(e,self~group(self~priority(v))); end
  b=cpu~at("BASEPRI"); if b\==0 then if b\==.nil then e=min(e,self~group(b))
  if masked then if cpu~at("PRIMASK")=1 then e=min(e,0)
  if cpu~at("FAULTMASK")=1 then e=min(e,-1)
  return e
::method pending
  u=self~urgent
  if u[1]=0 then return 0
  if u[2]<self~level_ then return u[1]
  return 0
::method waking
  use arg how
  if how=="WFE" then if self~machine~cpu~at("EVENT")==1 then return .true
  if how=="" then return self~pending>0
  u=self~urgent
  if u[1]=0 then return .false
  return u[2]<self~level_(.false)            /* PRIMASK holds the handler back, not the waking */
::method couldInterrupt                    /* while nothing changes the registers any more */
  if self~machine~cpu~at("PRIMASK")=1 | self~machine~cpu~at("FAULTMASK")=1 then return self~urgent[1]=2
  return self~hope
::method hope
  if self~urgent[1]>0 then return .true
  if self~at("SYST_CSR")//4=3 then return .true
  do i=0; e=self~at("NVIC_ISER"i); if e==.nil then leave; if e>0 then return .true; end
  return self~machine~cpu~at("EVENT")\==.nil
::method prioritiesMoved
  return
::method taken
  use arg v
  select case v
    when 2 then self~flagOff("SCB_ICSR",2147483648)
    when 11 then self~flagOff("SCB_SHCSR",32768)
    when 14 then self~flagOff("SCB_ICSR",268435456)
    when 15 then self~flagOff("SCB_ICSR",67108864)
    otherwise self~unlatch(v); self~flagOn("NVIC_IABR"||(v-16)%32,2**((v-16)//32))
  end
  self~put("act",(self~at("act") v)~strip)
::method leaving
  use arg v
  a=self~at("act"); self~put("act",a~subword(1,a~words-1))
  if v>15 then do
    self~flagOff("NVIC_IABR"||(v-16)%32,2**((v-16)//32))
    if self~line(v) then self~latch(v)
  end
::method nested
  a=self~at("act")
  if a=="" then return 0
  return a~word(a~words)
::method pend
  use arg v
  select case v
    when 2 then self~flagOn("SCB_ICSR",2147483648)
    when 11 then self~flagOn("SCB_SHCSR",32768)
    when 14 then self~flagOn("SCB_ICSR",268435456)
    when 15 then self~flagOn("SCB_ICSR",67108864)
    otherwise self~latch(v)
  end
::method vectorTable
  return self~at("SCB_VTOR")
::method depth                             /* of the sleep: 0, or 1 with SLEEPDEEP */
  return self~at("SCB_SCR")%4//2
::method ramStart
  return self~file~value("ram")~word(1)

/* ---- the bus, 32 bits wide ---- */
::method base private
  return self~file~registers[1]~address
::method registerAt private
  use arg a,verb
  r=self~file~at(a-a//4)
  if r==.nil then call fault "NOT_A_REGISTER",verb "the address 0x"d2x(a)", which is reserved on the" self~file~title
  return r
::method usable                            /* a subclass knows which parts have no clock */
  use arg r,verb
  return .true
::method narrow                            /* what a write of 1 or 2 bytes does: "keep" the rest or "repeat" itself over the word */
  use arg r
  return "keep"
::method busRead
  use arg offset,count
  a=self~base+offset
  if a//4+count>4 then do; n=4-a//4; x=self~busRead(offset,n); y=self~busRead(offset+n,count-n); return x~left(n)y~left(count-n)copies("1",count); end
  r=self~registerAt(a,"reads"); self~present
  if self~usable(r,"reads") then v=self~readByte(r); else v=0
  return d2c(v,4)~reverse~substr(a//4+1,count)copies("1",count)
::method busWrite
  use arg offset,data,known
  a=self~base+offset; n=data~length
  if a//4+n>4 then do; k=4-a//4; self~busWrite(offset,data~left(k),known~left(k)); self~busWrite(offset+k,data~substr(k+1),known~substr(k+1)); return; end
  r=self~registerAt(a,"writes")
  if known~pos("0")>0 then call fault "UNINITIALISED","writes a value that was never given to the register" r~name
  self~present
  if \self~usable(r,"writes") then return
  if n<4 then do
    if self~narrow(r)=="repeat" then data=data~copies(4%n)
    else data=d2c(self~at(r~name),4)~reverse~overlay(data,a//4+1)
  end
  self~writeByte(r,band(c2d(data~reverse),r~mask,4))
::method peek
  use arg n
  do x over self~parts; v=x~look(n,self~now); if v\==.nil then return v; end
  return self~get(n)
::method describe
  a=self~describe:super
  t=self~at("act")
  if t\=="" then do; s=""; do v over t~makearray(" "); s=s self~file~vectorName(v); end; a~append("handling:"s); end
  s=""; do v over self~waiting; s=s self~file~vectorName(v); end
  if s\=="" then a~append("waiting:"s)
  return a

/* the contract of a part, with lines instead of sources */
::class CortexPart public subclass SocPart
::method lines
  return .array~new
::method look                              /* a register for a person, nothing touched */
  use arg name,now
  return .nil

::class CortexNvic subclass CortexPart
::method mine
  a=.array~new
  do r over self~soc~file~registers; if r~name~left(5)=="NVIC_" then a~append(r~name); end
  return a
::method look
  use arg name
  w=name~right(1)
  select case name~substr(6)~strip("T",w)
    when "ICER" then return self~soc~get("NVIC_ISER"w)
    when "ICPR" then return self~soc~get("NVIC_ISPR"w)
    when "STIR" then return 0
    otherwise return .nil
  end
::method reading
  use arg name
  return self~look(name)
::method written
  use arg name,old,new
  s=self~soc; w=name~right(1)
  if name=="NVIC_STIR" then do
    if s~file~vectorOf("Reset")>0 then if s~at("NVIC_ISPR"new%32)\==.nil then s~latch(new+16)
    return 0
  end
  select case name~substr(6,4)
    when "ISER" then return bor(old,new,4)
    when "ICER" then do; s~flagOff("NVIC_ISER"w,new); return 0; end
    when "ISPR" then return bor(old,new,4)
    when "ICPR" then do
      s~flagOff("NVIC_ISPR"w,new)
      do b=0 while new>0; if new//2=1 then do; v=16+32*w+b; if s~line(v) then if \s~isActive(v) then s~latch(v); end; new=new%2; end
      return 0
    end
    when "IABR" then return old
    otherwise k=2**(8-s~file~value("prioritybits")); v=0; do i=0 to 3; x=new%256**i//256; v=v+(x-x//k)*256**i; end; return v
  end

/* ---- the system timer: counts down from RELOAD to 0, and again ---- */
::class CortexTick subclass CortexPart
::method mine
  return .array~of("SYST_CSR","SYST_RVR","SYST_CVR","SYST_CALIB")
::method each private
  return 8-7*(self~soc~get("SYST_CSR")%4//2)
::method count private
  use arg now
  v=self~kept("v",0)
  if self~soc~get("SYST_CSR")//2=0 then return v
  k=(now-self~kept("s",0))%self~each
  if k<=v then return v-k
  r=self~soc~get("SYST_RVR")+1; k=(k-v)//r
  if k=0 then return 0
  return r-k
::method settle                            /* write the count down, for now on */
  use arg now
  v=self~count(now); self~keep("v",v); e=self~each; self~keep("s",now-(now-self~kept("s",0))//e)
::method look
  use arg name,now
  if name=="SYST_CVR" then return self~count(now)
  return .nil
::method reading
  use arg name,now
  if name=="SYST_CVR" then return self~count(now)
  if name=="SYST_CSR" then do; v=self~soc~get(name); self~soc~flagOff(name,65536); return v; end
  return .nil
::method written
  use arg name,old,new,now
  if name=="SYST_CALIB" then return old
  if name=="SYST_CVR" then do; self~settle(now); self~keep("v",0); self~keep("s",now); self~soc~flagOff("SYST_CSR",65536); return 0; end
  if self~soc~get("SYST_CSR")//2=1 then self~settle(now)
  if name=="SYST_CSR" then do; if old//2=0 then self~keep("s",now); return band(new,7,4)+old%65536*65536; end
  return new
::method due
  use arg now
  s=self~soc
  if s~get("SYST_CSR")//2=0 then return .nil
  if s~get("SYST_CSR")%2//2=0 then if s~get("SYST_CSR")>65535 then return .nil
  r=s~get("SYST_RVR"); v=self~kept("v",0)
  if v=0 then do; if r=0 then return .nil; v=r+1; end
  return self~kept("s",0)+v*self~each
::method happen
  use arg at
  s=self~soc; self~keep("v",0); self~keep("s",at)
  s~flagOn("SYST_CSR",65536)
  if s~get("SYST_CSR")%2//2=1 then s~pend(15)
::method slept
  use arg n
  self~keep("s",self~kept("s",0)+n)
::method people
  s=self~soc
  if s~get("SYST_CSR")//2=0 then return .array~new
  p=(s~get("SYST_RVR")+1)*self~each
  return .array~of("SysTick: every" p "clocks," (s~hertz/p)~format(,2)~strip("T","0")~strip("T",".") "Hz")

/* ---- the control block ---- */
::class CortexScb subclass CortexPart
::method mine
  a=.array~new
  do r over self~soc~file~registers; if r~name~left(4)=="SCB_" then a~append(r~name); end
  return a
::method look
  use arg name
  s=self~soc
  if name=="SCB_ICSR" then do
    v=s~get(name); cpu=s~machine~cpu; w=0; p=0
    do k over s~waiting_; q=s~priority(k); if w=0 | q<p then do; w=k; p=q; end; end
    v=v+cpu~at("IPSR")+4096*w+4194304*(w>15)
    if s~at("act")~words<2 then v=v+2048
    return v
  end
  if name=="SCB_SHCSR" then do
    v=s~get(name)
    if s~isActive(11) then v=v+128; if s~isActive(14) then v=v+1024; if s~isActive(15) then v=v+2048
    return v
  end
  return .nil
::method reading
  use arg name
  return self~look(name)
::method written
  use arg name,old,new,now
  s=self~soc
  select case name
    when "SCB_CPUID" then return old
    when "SCB_ICSR" then do                  /* a 1 sets or clears; the others stay */
      v=old
      if new%134217728//2=1 then v=band(v,4294967295-268435456,4)
      if new%33554432//2=1 then v=band(v,4294967295-67108864,4)
      return bor(v,band(new,2147483648+268435456+67108864,4),4)
    end
    when "SCB_VTOR" then do
      if new//512\=0 then s~machine~note("VTOR","sets the vector table to 0x"d2x(new)", which is not a multiple of 512: the chip drops the low bits")
      return new-new//512
    end
    when "SCB_AIRCR" then do
      if new%65536\=1530 then do; s~machine~note("AIRCR_KEY","writes SCB_AIRCR without the key 0x05FA in the upper half: the chip ignores that"); return old; end
      if new%4//2=1 then s~restarts("SYSRESETREQ")
      if new//4>0 then call fault "NOT_MODELLED","resets the core alone (VECTRESET, VECTCLRACTIVE)"
      return 4194631680+band(new,1792,4)
    end
    when "SCB_SCR" then do
      if new%2//2=1 then call fault "NOT_MODELLED","sleeps after every handler (SLEEPONEXIT)"
      return new
    end
    when "SCB_CCR" then return new
    when "SCB_SHCSR" then return band(old,4294967295-458752,4)+band(new,458752,4)
    when "SCB_CFSR","SCB_HFSR" then return band(old,4294967295-new,4)
    when "SCB_SHPR1","SCB_SHPR2","SCB_SHPR3" then do
      k=2**(8-s~file~value("prioritybits")); v=0; do i=0 to 3; x=new%256**i//256; v=v+(x-x//k)*256**i; end; return v
    end
    otherwise return new
  end

/* ---- the counter of clocks ---- */
::class CortexDwt subclass CortexPart
::method mine
  return .array~of("DWT_CTRL","DWT_CYCCNT","DEMCR")
::method on private
  return self~soc~get("DWT_CTRL")//2=1 & self~soc~get("DEMCR")%16777216//2=1
::method look
  use arg name,now
  if name\=="DWT_CYCCNT" then return .nil
  v=self~kept("v",0); if self~on then v=v+now-self~kept("s",0)
  return v//4294967296
::method reading
  use arg name,now
  return self~look(name,now)
::method written
  use arg name,old,new,now
  self~keep("v",self~look("DWT_CYCCNT",now)); self~keep("s",now)
  if name=="DWT_CYCCNT" then do; self~keep("v",new); return 0; end
  if name=="DWT_CTRL" then return 1073741824+new//2
  return new
