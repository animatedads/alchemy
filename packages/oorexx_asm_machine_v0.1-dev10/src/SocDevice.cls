/* SocDevice.cls - what surrounds a processor core on one chip: registers at addresses, parts that act on them, pins, and time.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 *
 * A .soc file is the authority for a chip: its memories, registers, bits, vectors, and which parts it has on which pins.
 * SocFile reads it.  SocDevice is the device at the window of the registers; it hands each register to the part it belongs to.
 * SocPart is the contract of a part: a timer, a converter, a serial port.  No processor and no maker is named here.
 *
 * Time is the clock count of the core (CYCLES).  A part does not count clocks: it says when its next event is, and is called
 * then.  Between events a counter's value is worked out when somebody reads it.
 *
 * Pins are named PB0, PC3, ADC6.  From outside:  soc~setRegister("PB0",1), 0, or "?" for nothing connected;
 * soc~setRegister("PC0","2500mV") for an analogue input.  A stimulus is the same with a time: lines of  CLOCK PIN VALUE. */
::requires "AsmMachineCore.cls"
::options digits 45

::class SocRegister public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-24"
::attribute address get
::attribute name get
::attribute start get                      /* value after reset */
::attribute bits get                       /* array of 8 names, bit 0 first; "-" is reserved */
::attribute size get                       /* bytes */
::attribute mask get                       /* the bits that exist, for a register with fields; "" when bits names them */
::attribute fields get                     /* directory: name -> array of lowest bit, number of bits */
::attribute order get                      /* the names, lowest first */
::method init
  expose address name start bits size mask fields order
  use arg address,name,start,bits,size=1,words=""
  fields=.directory~new; order=.array~new; mask=""
  if words\=="" | size>1 then do
    mask=0
    do w over words~makearray(" ")
      parse var w f ":" lo ":" n; fields[f]=.array~of(lo,n,2**lo,2**n); order~append(f); mask=mask+(2**n-1)*2**lo
    end
  end

::class SocFile public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-24"
::attribute chip get
::attribute title get
::attribute parts get                      /* array of (kind, number, words) */
::attribute registers get
::method init
  expose chip title values parts registers byAddress byName bitAt vectors signals
  use arg source                           /* path or array of lines */
  chip=""; title=""; values=.directory~new; parts=.array~new; registers=.array~new; byAddress=.directory~new; byName=.directory~new; bitAt=.directory~new; vectors=.directory~new; signals=.directory~new
  if \source~isA(.array) then do
    s=.stream~new(source)
    if s~open("read")\="READY:" then call fault "NO_SOC_FILE","cannot read the chip file" source
    source=s~arrayin; s~close
  end
  do l over source
    parse var l w rest
    select case w
      when "REG" then do
        parse var rest a n v size "|" b
        list=.array~new
        if size\="" then do
          r=.SocRegister~new(x2d(a),n,x2d(v~strip),list,size~strip,b~strip)
          registers~append(r); byAddress[r~address]=r; byName[n]=r
          iterate
        end
        do i=8 to 1 by -1; list~append(b~word(i)); end
        r=.SocRegister~new(x2d(a),n,x2d(v~strip),list)
        registers~append(r); byAddress[r~address]=r; byName[n]=r
        do i=1 to 8; if list[i]\=="-" then if bitAt[list[i]]==.nil then bitAt[list[i]]=.array~of(r,i-1); end
      end
      when "VECTOR" then do; parse var rest k n; vectors[k]=n; end
      when "PART" then do; parse var rest kind k rest; parts~append(.array~of(kind,k,rest)); end
      when "AF" then do; parse var rest k rest; signals[k]=rest~makearray(" "); end
      when "PORTS" then values["ports"]=rest~strip
      when "soc:" then chip=rest~strip
      when "title:" then title=rest~strip
      otherwise if w\=="" then if w~left(1)\=="#" then if w~right(1)==":" then values[w~left(w~length-1)]=rest~strip
    end
  end
::method signals                           /* directory: function of a pin -> array of PIN or PIN:FIELD=VALUE */
  expose signals
  return signals
::method value
  expose values
  use arg n
  return values[n]
::method at
  expose byAddress
  use arg a
  return byAddress[a]
::method named
  expose byName
  use arg n
  return byName[n]
::method bitNamed                          /* array: register, bit number */
  expose bitAt
  use arg n
  return bitAt[n]
::method vectorName
  expose vectors
  use arg v
  if vectors[v]==.nil then return "vector" v
  return vectors[v]
::method vectorOf
  expose vectors
  use arg n
  do v over vectors; if vectors[v]==n then return v; end
  return 0

/* ---------- the contract of a part ---------- */
::class SocPart public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-24"
::attribute soc get
::attribute number get
::method init
  expose soc number
  use arg soc,number,words
::method mine                              /* names of the registers it answers for */
  return .array~new
::method sources                           /* interrupts: arrays of (vector name, flag register, bit, enable register, bit, cleared when taken) */
  return .array~new
::method reading                           /* a register is about to be read: bring it up to date; return .nil or another value */
  use arg name,now
  return .nil
::method written                           /* a register gets a value: old and new; return what it keeps */
  use arg name,old,new,now
  return new
::method after                             /* the value is in place */
  use arg name,now
  return
::method due                               /* clock of its next event, or .nil */
  use arg now
  return .nil
::method happen
  use arg at
  return
::method wakes                             /* can its events end this sleep mode? */
  use arg mode
  return mode=0
::method slept                             /* it stood still for n clocks */
  use arg n
  return
::method pinMoved                          /* a pin changed its level: 0 or 1 */
  use arg pin,old,new,now
  return
::method outputs                           /* directory: pin -> level, where the part drives it instead of the port */
  return .nil
::method people                            /* lines for a person */
  return .array~new
::method takes                             /* could this be part of its state?  A recording may come from a stranger */
  use arg key,value
  return wordpos(key,"sent in answers")>0 | value=="" | value~datatype("W")
/* its own state, on the tape under its own name */
::method keep
  expose soc number
  use arg key,value
  k=self~class~id~lower"."number"."key
  if soc~at(k)\==value then soc~set(k,value)
::method kept
  expose soc number
  use arg key,missing=.nil
  v=soc~at(self~class~id~lower"."number"."key)
  if v==.nil then return missing
  return v

/* ---------- the device ---------- */
::class SocDevice public subclass AsmDevice
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-24"
::attribute file get
::attribute width get                      /* bytes of a register */
::attribute parts get
::attribute watch                          /* an object told of every change of a pin, for a logic analyser: pinMoved(pin,old,new,clock) */
::attribute variablesEnd                   /* the last byte of RAM that the program's variables fill */
::attribute hertz                          /* clocks of the core in a second, for people and for parts with a clock of their own */
::method init
  expose file parts owner sources hertz stimuli variablesEnd stale base next options asleep watch moment first width top
  first=-1; moment=.nil; asleep=0; watch=.nil
  use arg file,partsFor,options=.nil       /* partsFor: object that answers part(soc,kind,number,words) */
  if options==.nil then options=.directory~new
  self~init:super("the peripherals of the" file~title,"io")
  width=1; if file~value("width")\==.nil then width=file~value("width")
  top=256**width-1
  base=file~registers[1]~address; variablesEnd=0
  hertz=16000000; if file~value("hertz")\==.nil then hertz=file~value("hertz"); hertz=self~option("hertz",hertz); variablesEnd=self~option("variablesEnd",0)
  stimuli=.array~new
  do l over self~option("stimuli","")~makearray("0A"x); if l~strip\=="" then self~stimulus(l); end
  do r over file~registers; self~set(r~name,r~start); end
  self~set("stimulus",1)
  parts=.array~new; owner=.directory~new; sources=.array~new; stale=.true; next=.nil
  do p over file~parts
    x=partsFor~part(self,p[1],p[2],p[3])
    if x==.nil then call fault "BAD_SOC_FILE","no part" p[1] "is modelled"
    parts~append(x)
    do n over x~mine; if owner[n]==.nil then owner[n]=.array~new; owner[n]~append(x); end
  end
  list=.array~new
  do x over parts; do s over x~sources
    v=file~vectorOf(s[1]); if v=0 then call fault "BAD_SOC_FILE","there is no vector" s[1]
    list~append(.array~of(v,s[2],2**s[3],s[4],2**s[5],s[6]))
  end; end
  do i=1 to list~items                      /* a lower vector goes first */
    k=0
    do j=1 to sources~items; if sources[j][1]<list[i][1] then k=j; end
    if k=0 then sources~insert(list[i],.nil); else sources~insert(list[i],k)
  end
::method addStimuli                        /* text: lines of CLOCK PIN VALUE, # starts a comment */
  use arg text
  do l over text~changestr("0D"x,"")~makearray("0A"x)
    if l~strip=="" then iterate
    self~stimulus(l)
    if l~strip~left(1)\=="#" then if \self~isPlace(l~word(2)~upper) then call fault "NO_SUCH_PIN",l~word(2) "is not a pin of the" self~file~title
  end
  self~moved
::method option private
  expose options
  use arg n,missing
  if options[n]==.nil then return missing
  return options[n]
::method stimulus private                  /* CLOCK PIN VALUE */
  expose stimuli
  use arg l
  if l~strip~left(1)=="#" then return
  if l~words\=3 | \l~word(1)~datatype("W") then call fault "BAD_STIMULUS","a stimulus is a clock, a pin and a value, not" l
  if stimuli~items>0 then if l~word(1)<stimuli[stimuli~items][1] then call fault "BAD_STIMULUS","the stimuli are out of order at" l
  stimuli~append(.array~of(l~word(1),l~word(2),l~word(3)))
::method windowSize
  expose file
  r=file~registers
  return r[r~items]~address-r[1]~address+max(1,r[1]~size)
::method frozenOptions
  expose file hertz stimuli variablesEnd
  d=.directory~new; d["chip"]=file~chip; d["hertz"]=hertz; d["variablesEnd"]=variablesEnd; t=""
  do s over stimuli; t=t||s[1] s[2] s[3]||"0A"x; end
  d["stimuli"]=t
  return d
::method stateSchemaName class
  return "SOC_IO/1"
::method stateSchema
  return self~class~stateSchemaName
::method connected
  expose base
  self~machine~cpu~soc=self
  base=self~machine~windowOf(self)[2]~base
::method accepts
  expose file parts top
  use arg key,value
  if value==.nil then return .true
  r=file~named(key)
  if r==.nil then do                       /* the state of a part, a pin, the place in the list of stimuli */
    parse var key a "." b "." c
    if a=="pin" then return self~isPin(b) & wordpos(value,"0 1")>0
    if a=="volt" then return self~isPin(b) & value~datatype("W")
    if a=="stimulus" | a=="ee" then return value~datatype("W")
    do p over parts
      if p~class~id~lower==a then if p~number==b then return p~takes(c,value)
    end
    return .false
  end
  if \value~datatype("W") then return .false
  return value>=0 & value<=top
::method now                               /* the clock of the core; while an event is worked off, the clock of the event */
  expose moment
  if moment\==.nil then return moment
  return self~machine~cpu~at("CYCLES")
::method present                           /* before an access: what was due before it has happened */
  expose moment
  if moment==.nil then self~upTo(self~now)
::method begin
  expose moment
  moment=.nil
::method get                               /* a register as it stands */
  use arg n
  return self~at(n)
::method put
  expose stale first
  use arg n,v
  if self~at(n)\=v then do; self~set(n,v); first=-1; end
  stale=.true
::method flagOn                            /* set bits of a register */
  expose width
  use arg n,mask
  v=self~get(n); new=bor(v,mask,width)
  if new\=v then self~put(n,new)
::method flagOff
  expose width top
  use arg n,mask
  v=self~get(n); new=band(v,top-mask,width)
  if new\=v then self~put(n,new)
::method has                               /* is the named bit set? */
  expose file
  use arg bit
  b=file~bitNamed(bit)
  if b==.nil then return 0
  return self~get(b[1]~name)%2**b[2]//2
::method partOf                            /* the part of that kind and number */
  expose parts
  use arg class,number
  do p over parts; if p~isA(class) then if p~number=number then return p; end
  return .nil

/* ---- the bus ---- */
::method registerAt private
  expose file base
  use arg offset,verb
  r=file~at(base+offset)
  if r==.nil then call fault "NOT_A_REGISTER",verb "the address 0x"d2x(base+offset)", which is reserved on the" file~title
  return r
::method busRead
  use arg offset,count
  d=""
  do i=0 to count-1; d=d||d2c(self~readByte(self~registerAt(offset+i,"reads"))); end
  return d||copies("1",count)
::method readByte private
  expose owner
  use arg r
  n=r~name; value=.nil
  if owner[n]\==.nil then do x over owner[n]; v=x~reading(n,self~now); if v\==.nil then value=v; end
  if value\==.nil then return value
  return self~get(n)
::method busWrite
  use arg offset,data,known
  do i=1 to data~length
    r=self~registerAt(offset+i-1,"writes")
    if known~subchar(i)=="0" then call fault "UNINITIALISED","writes a value that was never given to the register" r~name
    self~writeByte(r,c2d(data~subchar(i)))
  end
::method writeByte private
  expose owner width
  use arg r,v
  n=r~name; old=self~get(n)
  if owner[n]==.nil then do
    if v\=r~start & v\=old then call fault "NOT_MODELLED","writes 0x"d2x(v,2*width) "to" n", and that part of the chip is not modelled","It is there and holds 0x"d2x(r~start,2*width)" after reset."
    return
  end
  do x over owner[n]; v=x~written(n,old,v,self~now); end
  self~put(n,v)
  do x over owner[n]; x~after(n,self~now); end
::method putBit                            /* an instruction that names one bit of a register */
  expose base file owner
  use arg a,b,v
  r=self~registerAt(a-base,"writes"); old=self~get(r~name); p=2**b
  if r~bits[b+1]=="-" & r~bits~toString("L","")~verify("-")>0 then call fault "NOT_A_REGISTER","writes bit" b "of" r~name", which is reserved"
  if self~onlyThatBit(r~name) then do       /* flags cleared by a 1: the others are left alone */
    if v=1 then self~writeByte(r,p)
    return
  end
  w=old-old%p//2*p+v*p
  self~writeByte(r,w)
::method onlyThatBit
  use arg n
  return .false
::method bit                               /* and one that reads one bit */
  expose base
  use arg a,b
  return self~readByte(self~registerAt(a-base,"reads"))%2**b//2

/* ---- time ---- */
::method nextEvent private                 /* the earliest event of all, or .nil */
  expose parts stale next stimuli asleep
  if \stale then return next
  now=self~now; t=.nil
  do x over parts
    if asleep\==0 then if \x~wakes(asleep) then iterate
    d=x~due(now); if d\==.nil then if t==.nil then t=d; else t=min(t,d)
  end
  s=self~at("stimulus")
  if s<=stimuli~items then if t==.nil then t=stimuli[s][1]; else t=min(t,stimuli[s][1])
  next=t; stale=.false
  return t
::method elapsed
  self~upTo(self~now)
::method upTo private
  expose parts stimuli stale asleep moment
  use arg now
  do forever
    moment=.nil
    t=self~nextEvent
    if t==.nil then return
    if t>now then return
    stale=.true; moment=t
    s=self~at("stimulus")
    if s<=stimuli~items then if stimuli[s][1]<=t then do
      self~set("stimulus",s+1); self~setRegister(stimuli[s][2],stimuli[s][3]); iterate
    end
    do x over parts
      if asleep\==0 then if \x~wakes(asleep) then iterate
      d=x~due(t); if d\==.nil then if d<=t then x~happen(d)
    end
  end
::method untilWake                         /* clocks until something can interrupt, or .nil: never.  Events on the way happen. */
  expose stale stimuli parts asleep
  use arg mode,how=""
  from=self~now; cpu=self~machine~cpu; asleep=mode; found=.nil; stale=.true
  do 100000
    if self~waking(how) then do; found=self~now-from; leave; end
    if \self~hope then leave
    stale=.true; t=self~nextEvent
    if t==.nil then leave
    if t>self~now then cpu~set("CYCLES",t)
    self~upTo(self~now)
  end
  asleep=0; stale=.true
  if mode\==0 then if self~now>from then do x over parts; if \x~wakes(mode) then x~slept(self~now-from); end
  if found\==.nil then cpu~set("CYCLES",from)       /* the core counts the time itself, with what the instruction takes */
  return found
::method waking                            /* is there something that ends this wait? */
  use arg how
  return self~pending>0
::method hope private                      /* is any interrupt enabled that a part or a stimulus could still raise? */
  expose sources
  do s over sources; if band(self~get(s[4]),s[5],1)>0 then return .true; end
  return .false
::method pending                           /* the vector of the interrupt that goes first, or 0 */
  expose sources first
  if first>=0 then return first
  first=0
  do s over sources
    e=self~at(s[4]); if e=0 then iterate
    if e%s[5]//2=1 then if self~at(s[2])%s[3]//2=1 then do; first=s[1]; leave; end
  end
  return first
::method taken                             /* the handler is called: most flags go out by themselves */
  expose sources
  use arg v
  do s over sources; if s[1]=v then if s[6] then self~flagOff(s[2],s[3]); end
::method kick                              /* the instruction that restarts a watchdog */
  expose parts
  do x over parts; if x~hasMethod("KICK") then x~kick(self~now); end
  self~moved
::method moved
  expose stale
  stale=.true
::method putBack
  expose stale first
  use arg key,value
  self~putBack:super(key,value); stale=.true; first=-1
::method restore
  use arg key,value
  if \self~accepts(key,value) then call fault "BAD_STATE","there is no register" key "with the value" value
  self~putBack(key,value)

/* ---- pins ---- */
::method level                             /* what is on a pin: 0, 1, or .nil when nothing drives it */
  use arg pin
  if self~drives(pin) then return self~driven(pin)
  x=self~at("pin."pin)
  if x\==.nil then return x
  if self~pulledUp(pin) then return 1
  return .nil
::method drives                            /* a subclass knows its direction registers */
  use arg pin
  return .false
::method driven
  use arg pin
  return 0
::method pulledUp
  use arg pin
  return .false
::method isPin
  use arg pin
  return .false
::method isPlace                           /* a pin, or a wire that carries more than a level */
  use arg name
  return self~isPin(name)
::method moves                             /* do something, then tell the parts which pins it moved */
  expose parts watch
  use arg pins,what,arguments
  before=.array~new; do p over pins; before~append(self~level(p)); end
  self~sendWith(what,arguments)
  i=0
  do p over pins
    i=i+1; a=before[i]; b=self~level(p)
    if a==.nil then a=0; if b==.nil then b=0
    if a\==b then if watch\==.nil then watch~pinMoved(p,a,b,self~now)
    if a\==b then do x over parts; x~pinMoved(p,a,b,self~now); end
  end
::method setRegister                       /* from outside: a level, a voltage, or nothing */
  expose stale
  use arg pin,v
  pin=pin~upper
  if \self~isPin(pin) then call fault "NO_SUCH_PIN",pin "is not a pin of the" self~file~title,"Pins are named PB0, PC3 and so on."
  select
    when v=="?" then x=.nil
    when v~string~upper~right(2)=="MV" then do
      x=v~left(v~length-2)
      if \x~datatype("W") then call fault "BAD_VALUE",v "is not a voltage"
      if x<0 | x>5500 then call fault "BAD_VALUE",v "would damage the chip"
      self~set("volt."pin,x)
      x=(x>=2500)                          /* and a digital input sees this */
    end
    when v==0 | v==1 | v=="0" | v=="1" then x=v+0
    otherwise call fault "BAD_VALUE",v "is neither 0, 1, ? nor a voltage like 2500mV"
  end
  if self~drives(pin) & x\==.nil then if self~driven(pin)\=x then self~machine~note("PIN_CONFLICT",pin "is an output at" self~driven(pin)", and from outside it is pulled to" x". On a board that is a short circuit.")
  self~moves(.array~of(pin),"outside",.array~of(pin,x))
  stale=.true
::method outside
  use arg pin,x
  self~set("pin."pin,x)

/* ---- for people ---- */
::method named
  expose file
  use arg n
  if file~named(n)\==.nil then return self~peek(n)
  if self~isPin(n~upper) then do
    v=self~level(n~upper)
    if v==.nil then return "?"
    return v
  end
  return .nil
::method peek                              /* a register without touching anything */
  use arg n
  return self~get(n)
::method changedIn
  expose file
  use arg name,key,old,new
  if key==name then return .true
  if key==("pin."name~upper) then return .true
  if \self~isPin(name~upper) then return .false
  return self~pinRegister(name~upper,key,old,new)
::method pinRegister
  use arg pin,key,old,new
  return .false
::method changeText
  expose file
  use arg key,old,new
  r=file~named(key)
  if r==.nil then do
    if key~left(4)=="pin." | key~left(5)=="volt." then do
      parse var key what "." pin
      if old==.nil then old="?"
      if new==.nil then new="?"
      if what=="volt" then return pin old "->" new"mV"
      return pin old "->" new
    end
    return ""
  end
  t=""
  if old==.nil then old=0
  if new==.nil then new=0
  if r~mask\=="" then do                     /* fields: a switch with + and -, a number with its value */
    do n over r~order
      f=r~fields[n]; a=old%f[3]//f[4]; z=new%f[3]//f[4]
      if a=z then iterate
      if f[4]=2 then t=t word("- +",z+1)||n; else if r~order~items>1 then t=t n"="z
    end
    return key d2x(old,2*r~size) "->" d2x(new,2*r~size)||t
  end
  b=r~bits; plain=(b[1]~right(1)=="0" & b[3]==b[1]~left(b[1]~length-1)"2")        /* a number, not single switches */
  if key~left(4)=="PORT" | key~left(3)=="DDR" then plain=.false
  if \plain then do i=8 to 1 by -1
    n=b[i]; p=2**(i-1)
    if n=="-" then iterate
    if new%p//2>old%p//2 then t=t "+"n
    if new%p//2<old%p//2 then t=t "-"n
  end
  return key d2x(old,2) "->" d2x(new,2)||t
::method pinNames
  return .array~new
::method registerNames
  expose file
  a=.array~new
  do r over file~registers; if self~get(r~name)\=r~start then a~append(r~name); end
  return a
::method outputNames
  return .array~new
::method describe
  expose parts file
  a=.array~new
  do p over parts; a~appendAll(p~people); end
  return a
::method statistics
  expose file hertz
  return file~chip":" self~now "clocks," (self~now*1000/hertz)~format(,3) "ms at" (hertz/1000000)~format(,3)~strip("T","0")~strip("T",".") "MHz"
