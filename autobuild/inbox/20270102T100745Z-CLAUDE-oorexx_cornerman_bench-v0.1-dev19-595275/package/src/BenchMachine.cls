/* BenchMachine.cls - assembly and machine code for twelve machines on oorexx_asm_machine v0.1-dev105 (unchanged).
 * Architecture: Tom Dyer.  Machine and adapter: Claude (Opus 5.6), 24 December 2026.
 * The program is assembled here and run elsewhere.  The machine kept here has the whole tape and cannot run. */
::requires "BenchCore.cls"
::requires "AsmMachines.cls"
::requires "AsmElf.cls"
::requires "AsmEngine.cls"
::requires "AsmRecording.cls"
::options digits 200                       /* the IBM Machine Interface has places of 32 bytes and more */

::class BenchMachineEngine public subclass BenchEngine
::constant module_version "0.1-dev19"
::constant module_lastChanged "2026-12-31"
::method init
  expose chip
  use strict arg chip
  self~init:super
::method id
  expose chip
  return "asm-"||chip
::method chips class                       /* the machines, and the languages that become a program for one */
  list=.AsmMachines~chips~section(1); list~append("ibm-cl"); list~append("ibm-rpg"); list~append("ibm-rpgle")
  return list
::method title
  expose chip
  if chip=="ibm-cl" then return "IBM Control Language, on the Machine Interface"
  if chip=="ibm-rpg" then return "RPG III, on the IBM Machine Interface"
  if chip=="ibm-rpgle" then return "RPG IV, on the IBM Machine Interface"
  return "assembly and machine code for" chip
::method version; return "oorexx_asm_machine 0.1-dev105"
::method level; return "machine"
::method faultKinds; return "register flip_bit memory halt"
::method targets
  expose chip
  if chip=="mcs51" then return "a register or flag by name, or an address (0x100, or IRAM:0x30 for another memory)"
  return "a register or flag by name, or an address (4198400 or 0x401000)"
::method credit; return "Architecture Tom Dyer; machine and adapter Claude (Opus 5.6)"
::method guestText
  expose chip text
  if var("TEXT") then return text
  text=.AsmEngine~text(chip)
  return text
::method entry; return "asmRun"
::method newRun
  expose chip
  use strict arg source,input,faults,mostSteps
  return .BenchMachineRun~new(chip,source,input,faults,mostSteps)
::method checkFault
  use strict arg run,fault
  self~checkFault:super(run,fault)
  if fault~kind\=="halt" then run~checkFault(fault)

::class BenchMachineRun public subclass BenchRun
::constant module_version "0.1-dev19"
::constant module_lastChanged "2026-12-31"
/* source is assembly, or an ELF file in hexadecimal: its first four bytes are 7F 45 4C 46. */
::method init
  expose m start puts
  use strict arg chip,source,input,faults,mostSteps
  self~init:super(faults,mostSteps)
  puts=.array~new
  do f over faults; if f~kind\=="halt" then puts~append(.array~of(f~step,f~kind,f~name,f~value)); end
  signal on syntax name notTaken
  if source~left(8)~upper=="7F454C46" & source~space(0)~datatype("X") then do
    program=.AsmElf~read(x2c(source~space(0)))
    if program~chip\==chip then call benchRefuse "INVALID_ARGUMENT","this file is for" program~chip"; use the engine asm-"program~chip
    m=.AsmMachines~machineFor(.AsmMachines~newCpu(chip),program,input,"paged",100)
  end
  else m=.AsmMachines~build(chip,source,input,"paged",.false,100)
  signal off syntax
  start=.nil
  return
  notTaken:
  co=condition("O")
  if co~additional~isA(.array) then if co~additional~items>0 then if co~additional[1]~isA(.BenchRefusal) then call benchRefuse co~additional[1]~code,co~additional[1]~detail
  f=faultFrom(co)
  if f~code=="INTERNAL_ERROR" then call benchRefuse "INTERNAL",f~message
  call benchRefuse "INVALID_ARGUMENT","the program is not taken:" f~code f~message,f~line
::method request
  expose m start puts
  use strict arg most
  if start==.nil then start=.AsmRecording~request(m,0,.array~new)      /* the state before the first step */
  p=start~pos("0a"x||"STATE"||"0a"x)
  head=.AsmRecording~request(m,most,puts)
  return head~left(head~pos("0a"x||"STATE"||"0a"x)-1)||start~substr(p)
::method take
  expose m
  use strict arg request,answer
  signal on syntax name broken
  r=.AsmRecording~new(request,answer)
  signal off syntax
  m=r~machine; self~reached=r~steps; self~value=.nil; self~refusal=.nil
  self~ended=(r~outcome\=="STEP_LIMIT")
  select case r~outcome
    when "STEP_LIMIT" then self~outcome="RUNNING"
    when "RECORD_FULL" then do
      self~outcome="LIMIT"
      d=.directory~new; d["code"]="LIMIT_RECORD"; d["message"]="the recording is full"; d["hint"]=""; d["line"]=0
      self~refusal=d
    end
    when "REFUSED" then do
      self~outcome="REFUSED"; f=r~refusal
      d=.directory~new; d["code"]=f~code; d["message"]=f~message; d["hint"]=f~hint; d["line"]=f~line
      self~refusal=d
    end
    otherwise do; self~outcome=r~outcome; self~value=r~value; end
  end
  return
  broken:
  f=faultFrom(condition("O"))
  call benchRefuse "INTERNAL","the recording cannot be read:" f~code f~message
::method place private                     /* 4198400, 0x401000 or IRAM:0x30 -> memory and number */
  expose m
  use strict arg text
  memory=m~memory; a=text
  if text~pos(":")>0 then do
    parse var text space ":" a
    memory=m~memoryNamed(space~upper)
    if memory==.nil then call benchRefuse "INVALID_ARGUMENT","there is no memory" space
  end
  if a~left(2)~upper=="0X" then if a~length>2 then if a~substr(3)~datatype("X") then return .array~of(memory,x2d(a~substr(3)))
  if a~datatype("W") then if a>=0 then return .array~of(memory,a)
  call benchRefuse "INVALID_ARGUMENT","not an address:" text
::method checkFault
  expose m
  use strict arg fault
  if self~ended & fault~step=self~reached & self~outcome\=="REFUSED" then call benchRefuse "CONFLICT","the program has ended at step" self~reached||"; nothing would run after the fault"
  if fault~kind="memory" then do
    a=self~place(fault~name)
    if a[1]~regionAt(a[2])==.nil then call benchRefuse "INVALID_ARGUMENT","there is no memory at" fault~name
    if \fault~value~datatype("W") then call benchRefuse "INVALID_ARGUMENT","a byte is a number from 0 to 255"
    if fault~value<0 | fault~value>255 then call benchRefuse "INVALID_ARGUMENT","a byte is a number from 0 to 255"
    return
  end
  if m~cpu~registerNames~index(fault~name)==.nil then call benchRefuse "INVALID_ARGUMENT","no register" fault~name||"; registers:" m~cpu~registerNames~makestring("L"," ")
  bits=m~cpu~registerSize(fault~name)*8
  if \fault~value~datatype("W") then call benchRefuse "INVALID_ARGUMENT","value must be a whole number"
  if fault~kind="flip_bit" then if fault~value<0 | fault~value>=bits then call benchRefuse "INVALID_ARGUMENT","bits of" fault~name "are 0 to" bits-1
  if fault~kind="register" then if fault~value<0 | fault~value>=2**bits then call benchRefuse "INVALID_ARGUMENT",fault~name "holds" bits "bits, without a sign"
  if fault~kind="flip_bit" then do
    m~goTo(fault~step)
    now=self~registerNow(fault~name)
    if now==.nil then call benchRefuse "CONFLICT",fault~name "is too wide for the machine to flip a bit in it; change it with memory"
    if now[2]~pos("0")>0 then call benchRefuse "CONFLICT",fault~name "has no full value at step" fault~step||", so there is no bit to flip"
  end
::method lineAt
  expose m
  use strict arg n
  m~goTo(n)
  return m~program~lineAt(m~cpu~pc)
::method hexKnown private                  /* value, size, known characters low byte first -> hex, ?? where unknown */
  use strict arg value,size,known
  hex=d2x(value,size*2); text=""
  do i=1 to size
    if known~subchar(size+1-i)=="1" then text=text||hex~substr(i*2-1,2)
    else text=text||"??"
  end
  return text
::method state
  expose m
  use strict arg n
  m~goTo(n)
  s=.directory~new
  s["step"]=n; s["line"]=m~program~lineAt(m~cpu~pc)
  s["pc"]=m~cpu~pc; s["function"]=m~program~nameOf(m~cpu~pc)
  s["next"]=self~instructionText
  list=.array~new
  do name over m~cpu~registerNames
    r=.directory~new
    now=self~registerNow(name)               /* some chips keep a register in a memory */
    r["name"]=name; r["hex"]=""
    if now==.nil then r["problem"]="the machine cannot give a field of" m~cpu~registerSize(name) "bytes; read it with memory"
    else r["hex"]=self~hexKnown(now[1],m~cpu~registerSize(name),now[2])
    list~append(r)
  end
  s["registers"]=list
  list=.array~new
  do name over m~cpu~flagNames
    r=.directory~new
    r["name"]=name; r["value"]=m~cpu~at(name)
    list~append(r)
  end
  s["flags"]=list
  s["output"]=m~environment~output
  return s
::method registerNow private               /* asm_machine dev45 fails on a field of more than 29 bytes: then .nil */
  expose m
  use strict arg name
  signal on syntax
  return m~cpu~register(name)
  syntax: return .nil
::method instructionText private           /* what comes next, "" where no instruction can be read */
  expose m
  signal on syntax name none
  return m~cpu~instructionAt(m~cpu~pc)~text
  none:
  return ""
::method changes
  expose m
  use strict arg n
  list=.array~new
  if n<1 then return list
  s=m~tapeAt(n)
  if s==.nil then return list
  what="by hand"; line=0
  if s~instruction\==.nil then do; what=s~instruction~text; line=s~line; end
  c=s~changes
  do i=1 to c~items by 4
    d=.directory~new
    d["line"]=line; d["action"]="write"; d["by"]=what
    select
      when c[i]==m~cpu then do
        name=c[i+1]
        if m~cpu~registerNames~index(name)==.nil & m~cpu~flagNames~index(name)==.nil & name\=="PC" then iterate
        d["where"]=name; d["old"]=self~plain(name,c[i+2]); d["new"]=self~plain(name,c[i+3])
      end
      when m~memories~hasItem(c[i]) & c[i+1]~datatype("W") then do
        d["where"]="0x"||d2x(c[i+1])
        if c[i]\==m~memory & c[i]~space\=="" then d["where"]=c[i]~space":"d["where"]
        d["old"]=self~bytes(c[i+2]); d["new"]=self~bytes(c[i+3])
      end
      otherwise iterate
    end
    list~append(d)
  end
  return list
::method plain private
  expose m
  use strict arg name,value
  if value==.nil then return ""
  if m~cpu~registerNames~index(name)==.nil then return value~string
  return d2x(value,m~cpu~registerSize(name)*2)
::method bytes private                     /* data followed by its known characters */
  use strict arg raw
  n=raw~length%2; text=""
  do i=1 to n
    if raw~subchar(n+i)=="1" then text=text||c2x(raw~subchar(i))
    else text=text||"??"
  end
  return text
::method memory
  expose m
  use strict arg n,address,count
  at=self~place(address); a=at[2]
  m~goTo(n)
  region=at[1]~regionAt(a)
  if region==.nil then call benchRefuse "NOT_FOUND","there is no memory at" address
  count=min(count,region~top-a)
  d=.directory~new
  d["address"]="0x"||d2x(a); d["region"]=region~name; d["access"]=region~perm; d["bytes"]=self~bytes(at[1]~peek(a,count))
  return d
::method lastWrite
  expose m
  use strict arg n,target
  m~goTo(n)
  name=target~upper
  if m~cpu~registerNames~index(name)\==.nil | m~cpu~flagNames~index(name)\==.nil then w=m~lastChange(m~cpu,name)
  else do; at=self~place(target); w=m~lastChange(at[1],at[2]); end
  if w==.nil then return .nil
  d=.directory~new
  d["step"]=w~number; d["line"]=w~line; d["by"]="by hand"
  if w~instruction\==.nil then d["by"]=w~instruction~text
  d["old"]=""; d["new"]=""
  do c over self~changes(w~number)
    if c["where"]==name then do; d["old"]=c["old"]; d["new"]=c["new"]; end
  end
  return d
::method stepText
  expose m
  use strict arg n
  t=""
  do c over self~changes(n)
    t=t||c["by"]":"c["where"]"="c["new"]||"0a"x
  end
  return t
