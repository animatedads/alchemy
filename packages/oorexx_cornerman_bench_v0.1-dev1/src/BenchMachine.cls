/* BenchMachine.cls - assembly for six chips on oorexx_asm_machine (unchanged).
 * Architecture: Tom Dyer.  Machine and adapter: Claude (Opus 5.6), 24 December 2026.
 * The machine keeps a tape.  Reading an earlier step moves along the tape and recomputes nothing. */
::requires "BenchCore.cls"
::requires "AsmMachines.cls"
::options digits 45

::class BenchMachineEngine public subclass BenchEngine
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-24"
::method init
  expose chip
  use strict arg chip
::method id
  expose chip
  return "asm-"||chip
::method title
  expose chip
  return "assembly for" chip
::method version; return "oorexx_asm_machine 0.1-dev2"
::method level; return "machine"
::method faultKinds; return "register flip_bit memory"
::method targets; return "a register or flag by name, or an address (4198400 or 0x401000)"
::method credit; return "Architecture Tom Dyer; machine and adapter Claude (Opus 5.6)"
::method newRun
  expose chip
  use strict arg source,input,faults,mostSteps
  return .BenchMachineRun~new(chip,source,input,faults,mostSteps)
::method checkFault
  use strict arg run,fault
  self~checkFault:super(run,fault)
  run~checkFault(fault)

::class BenchMachineRun public subclass BenchRun
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-24"
::method init
  expose m pending
  use strict arg chip,source,input,faults,mostSteps
  self~init:super
  signal on syntax name notAssembled
  m=.AsmMachines~build(chip,source,input,"paged",.false,mostSteps+faults~items+10)
  signal off syntax
  pending=.array~new
  do f over faults; pending~append(f); end
  return
  notAssembled:
  f=faultFrom(condition("O"))
  if f~code=="INTERNAL_ERROR" then call benchRefuse "INTERNAL",f~message
  call benchRefuse "INVALID_ARGUMENT","the assembler does not take this source:" f~message,f~line
::method extend
  expose m pending
  use strict arg target
  if self~ended then return
  m~goTo(self~reached)
  do while self~reached<target
    stop=target
    if pending~items>0 then do
      if pending[1]~step=self~reached then do
        self~put(pending[1]); pending~delete(1)
        self~reached=m~steps; self~refusal=.nil; self~outcome="RUNNING"
        iterate
      end
      stop=min(stop,pending[1]~step)
    end
    how=m~run(stop-self~reached)
    self~work=self~work+m~steps-self~reached
    self~reached=m~steps
    if how=="STEP_LIMIT" then iterate
    self~outcome=how
    select case how
      when "RETURNED" then self~value=m~cpu~resultValue
      when "EXITED" then self~value=m~environment~exitCode
      otherwise do
        f=m~fault; r=.directory~new
        r["code"]=f~code; r["message"]=f~message; r["hint"]=f~hint; r["line"]=f~line
        self~refusal=r
      end
    end
    if pending~items>0 then if pending[1]~step=self~reached & how=="REFUSED" then iterate
    self~ended=.true
    leave
  end
::method put private
  expose m
  use strict arg fault
  select case fault~kind
    when "register" then m~poke(m~cpu,fault~name,fault~value)
    when "flip_bit" then do
      now=m~cpu~at(fault~name)
      if now%2**fault~value//2=1 then m~poke(m~cpu,fault~name,now-2**fault~value)
      else m~poke(m~cpu,fault~name,now+2**fault~value)
    end
    when "memory" then m~poke(m~memory,self~address(fault~name),d2c(fault~value,1))
    otherwise call benchRefuse "INVALID_ARGUMENT","unknown fault" fault~kind
  end
::method address private
  use strict arg text
  if text~left(2)~upper=="0X" then if text~length>2 then if text~substr(3)~datatype("X") then return x2d(text~substr(3))
  if text~datatype("W") then if text>=0 then return text
  call benchRefuse "INVALID_ARGUMENT","not an address:" text
::method checkFault
  expose m
  use strict arg fault
  if self~ended & fault~step=self~reached & self~outcome\=="REFUSED" then call benchRefuse "CONFLICT","the program has ended at step" self~reached||"; nothing would run after the fault"
  if fault~kind="memory" then do
    a=self~address(fault~name)
    if m~memory~regionAt(a)==.nil then call benchRefuse "INVALID_ARGUMENT","there is no memory at" fault~name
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
    if m~cpu~at("K."fault~name)~pos("0")>0 then call benchRefuse "CONFLICT",fault~name "has no full value at step" fault~step||", so there is no bit to flip"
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
    r["name"]=name; r["hex"]=self~hexKnown(m~cpu~at(name),m~cpu~registerSize(name),m~cpu~at("K."name))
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
      when c[i]==m~memory & c[i+1]~datatype("W") then do
        d["where"]="0x"||d2x(c[i+1]); d["old"]=self~bytes(c[i+2]); d["new"]=self~bytes(c[i+3])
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
  a=self~address(address)
  m~goTo(n)
  region=m~memory~regionAt(a)
  if region==.nil then call benchRefuse "NOT_FOUND","there is no memory at" address
  count=min(count,region~top-a)
  d=.directory~new
  d["address"]="0x"||d2x(a); d["region"]=region~name; d["access"]=region~perm; d["bytes"]=self~bytes(m~memory~peek(a,count))
  return d
::method lastWrite
  expose m
  use strict arg n,target
  m~goTo(n)
  name=target~upper
  if m~cpu~registerNames~index(name)\==.nil | m~cpu~flagNames~index(name)\==.nil then w=m~lastChange(m~cpu,name)
  else w=m~lastChange(m~memory,self~address(target))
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
