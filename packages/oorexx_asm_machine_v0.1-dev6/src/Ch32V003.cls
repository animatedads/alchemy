/* Ch32V003.cls - the WCH CH32V003 microcontroller: RISC-V RV32EC, 16 KB flash, 2 KB RAM, USART1.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The core is RiscV32 with 16 registers and its own published set, isa/ch32v003.isa.  What is new here
 * is the chip around it: a program that does not fit, a write to flash, a stack that grows into the
 * variables and a register of a device that is not modelled are all refused by name. */
::requires "RiscV32.cls"
::options digits 45

::class Ch32V003 public subclass RiscV32
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-24"
::method init
  use arg set
  self~init:super(set,"CH32V003",16)
::method put
  use arg r,v,k="1111"
  if r=="SP" then if self~environment~isA(.Ch32Board) then do
    e=self~environment
    if k=="1111" then if v<e~stackFloor then if v>=e~ramStart-65536 then call fault "STACK_OVERFLOW","the stack pointer reaches" self~machine~where(v)", below the" (e~stackTop-e~stackFloor) "bytes that the variables leave for the stack","On the real chip the stack now silently overwrites variables."
  end
  self~put:super(r,v,k)
::method load
  use arg a,n=1
  if a>=1073741824 then if a<1610612736 then if self~environment~isA(.Ch32Board) then do     /* 40000000 to 5FFFFFFF: devices */
    self~kx=copies("1",n)
    return self~environment~deviceRead(a,n)
  end
  return self~load:super(a,n)
::method store
  use arg a,n,v,k=""
  if a>=1073741824 then if a<1610612736 then if self~environment~isA(.Ch32Board) then do
    if k~left(n)~pos("0")>0 then self~uninitialised("the value written to the device at" self~machine~where(a))
    self~environment~deviceWrite(a,n,v)
    return
  end
  self~store:super(a,n,v,k)
::method hides                             /* the chip's own devices answer first */
  use arg space,base,size
  if base<1610612736 then if base+size>1073741824 then return "0x40000000 to 0x5FFFFFFF belong to the devices of the chip itself; take 0x60000000, for example"
  return ""
::method op_jal                            /* J to itself is how firmware stops */
  use arg d
  if d["target"]=d["pc"] then if d["rd"]=="ZERO" then if self~environment~isA(.Ch32Board) then self~environment~set("EXIT",0)
  self~op_jal:super(d)
::method op_ecall
  call fault "NO_HANDLER","ECALL raises an exception, and this chip has no operating system to answer it","Write to USART1 for output. J to itself ends the program."

::class Ch32Board public subclass AsmEnvironment
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-24"
::attribute stackFloor get                 /* first byte above the variables */
::method init
  expose stackFloor
  use arg input=""
  stackFloor=0
  self~init:super("CH32V003: 16 KB flash, 2 KB RAM, USART1",x2d("20000800"),x2d("3FFFFFF0"),input)
::method ramStart
  return 536870912                         /* 0x20000000 */
::method frozenOptions
  expose stackFloor
  d=self~frozenOptions:super; d["stackFloor"]=stackFloor
  return d
::method restoreOptions
  expose stackFloor
  use arg options
  self~restoreOptions:super(options); stackFloor=options["stackFloor"]
::method exitAdvice
  return "a jump to itself"
::method prepare                           /* flash and RAM as they are on the chip */
  expose stackFloor
  use arg program
  ram=self~ramStart; stackFloor=ram; used=0
  do s over program~segments
    e=s~base+s~size
    if s~base<16384 then do
      if e>16384 then call fault "DOES_NOT_FIT","the program ends at 0x"d2x(e)", and the flash has 16384 bytes"
    end
    else if s~base>=ram & s~base<ram+2048 then do
      if e>ram+2048 then call fault "DOES_NOT_FIT","the variables end at 0x"d2x(e)", and the RAM has 2048 bytes"
      stackFloor=max(stackFloor,e)
    end
    else call fault "DOES_NOT_FIT","there is no memory at 0x"d2x(s~base) "on this chip","Flash is 0 to 0x3FFF, RAM is 0x20000000 to 0x200007FF."
  end
  if stackFloor<self~stackTop then self~memory~map(stackFloor,self~stackTop-stackFloor,"rw","the stack")
  self~cpu~reset(program~entry,self~stackTop,self~returnAddress)
::method deviceRead
  use arg a,n
  r=a-a//4
  if r=x2d("40013800") then do                /* USART_STATR: sending is always possible */
    v=192                                     /* TXE TC */
    if self~at("INPUT")\=="" then v=v+32      /* RXNE */
    return v
  end
  if r=x2d("40013804") then do
    c=self~take(1)
    if c=="" then call fault "END_OF_INPUT","reads USART1 with nothing received","Wait for bit 5 of its status register, and give input with --input or --stdin."
    return c2d(c)
  end
  if (r>=x2d("40013808") & r<=x2d("40013818")) | (r>=x2d("40021000") & r<=x2d("40021024")) | (r>=x2d("40011400") & r<=x2d("40011418")) then return self~deviceState(r)
  self~unknownDevice(a,"reads")
::method deviceState private
  use arg r
  v=self~at("DEVICE" r)
  if v==.nil then return 0
  return v
::method unknownDevice private
  use arg a,what
  call fault "NOT_MODELLED",what "the device register 0x"d2x(a)", which is not modelled","Modelled: USART1 at 0x40013800 with the clock (0x40021000) and port D (0x40011400) registers as plain storage."
::method deviceWrite
  use arg a,n,v
  r=a-a//4
  if r=x2d("40013804") then self~print(d2c(v//256))
  else if (r>=x2d("40013800") & r<=x2d("40013818")) | (r>=x2d("40021000") & r<=x2d("40021024")) | (r>=x2d("40011400") & r<=x2d("40011418")) then self~set("DEVICE" r,v)
  else self~unknownDevice(a,"writes")

::class Ch32V003Assembler public subclass RiscV32Assembler
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-24"
::method init
  use arg cpu
  self~init:super(cpu,0)
::method directive                         /* constants in flash cannot be written */
  use arg l
  at=self~here
  b=self~directive:super(l)
  if l~group="data/rw" then if at<536870912 then l~group="constants/r"
  return b
