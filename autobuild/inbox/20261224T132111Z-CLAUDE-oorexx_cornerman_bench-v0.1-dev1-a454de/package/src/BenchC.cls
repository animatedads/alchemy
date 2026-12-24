/* BenchC.cls - C source on the Rexxmas C interpreter (ChatGPT's CInterpreter.cls, unchanged).
 * Architecture: Tom Dyer.  Adapter: Claude (Opus 5.6), 24 December 2026.
 * The source is run as it is.  There is no compiler here.                                        */
::requires "BenchCore.cls"
::requires "CInterpreter.cls"
::options digits 45

::class BenchCEngine public subclass BenchEngine
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-24"
::method id; return "c"
::method title; return "C"
::method version; return "oorexx_rexxmas_c_interpreter 0.6"
::method level; return "source"
::method faultKinds; return "api_fail halt"
::method targets; return "a variable (qty, or add.qty for a certain function) or a heap byte (heap1[4])"
::method credit; return "Architecture Tom Dyer; C interpreter ChatGPT; adapter Claude (Opus 5.6)"
::method newRun
  use strict arg source,input,faults,mostSteps
  return .BenchCRun~new(source,input,faults,mostSteps)
::method checkFault
  use strict arg run,fault
  self~checkFault:super(run,fault)
  if fault~kind="halt" then return
  if wordpos(fault~name,"malloc calloc realloc")=0 then call benchRefuse "INVALID_ARGUMENT","api_fail takes malloc, calloc or realloc; not" fault~name
  if fault~value<1 then call benchRefuse "INVALID_ARGUMENT","value is the number of the call that fails, from 1"
  at=run~callStep(fault~name,fault~value)
  if at>0 then if at<=fault~step then call benchRefuse "CONFLICT",fault~name "number" fault~value "already happened in step" at||". Choose a step before that, or a later call."

::class BenchCRun public subclass BenchRun
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-24"
::method init
  expose source input faults mostSteps trace events byStep callList out
  use strict arg source,input,faults,mostSteps
  self~init:super
  trace=.array~new; events=.array~new; byStep=.directory~new; callList=.array~new; out=""
/* The interpreter cannot carry on a stopped run, so a longer record is a run from the start. */
::method extend
  expose source input faults mostSteps trace events byStep callList out
  use strict arg target
  if self~ended | target<self~reached then return
  if target=self~reached & trace~items>0 then return
  e=.CEngine~new
  e~tracing=1; e~input=input; e~stepLimit=max(mostSteps,target)+10; e~auditLimit=e~stepLimit*20
  haltAt=0
  do f over faults
    if f~kind="api_fail" then e~injectAllocationFailure(f~name,f~value)
    if f~kind="halt" then if haltAt=0 | f~step+1<haltAt then haltAt=f~step+1
  end
  if haltAt>0 then e~injectFaultAt(haltAt)
  d=.CDebugSession~new(source,e)
  how=d~runTo(target+1)
  self~work=self~work+d~position
  trace=e~trace; events=e~auditEvents; callList=e~allocationCalls; out=e~output
  byStep=.directory~new
  do ev over events
    if byStep[ev[2]]==.nil then byStep[ev[2]]=.array~new
    byStep[ev[2]]~append(ev)
  end
  self~reached=d~position
  select case how
    when "PAUSE" then self~reached=target
    when "RETURN" then do
      self~ended=.true; self~outcome="RETURNED"; self~value=d~result
    end
    otherwise do
      parse value d~result with code ":" text
      r=.directory~new
      r["code"]=code; r["message"]=text~strip; r["hint"]=""; r["line"]=e~lastLine
      if code="INJECTED" then do
        r["code"]="HALTED"; r["message"]="stopped by the fault put in at step" haltAt-1; self~reached=haltAt-1
      end
      if trace~items=0 then do                /* nothing ran: the text is not C that this engine reads */
        line=0
        if text~pos("line ")>0 then line=text~substr(text~pos("line ")+5)~word(1)~strip("T",".")
        if \line~datatype("W") then line=0
        call benchRefuse "INVALID_ARGUMENT","the C interpreter does not take this source:" d~result,line
      end
      self~ended=.true; self~refusal=r; self~outcome="REFUSED"
      if code~left(5)="LIMIT" then self~outcome="LIMIT"
    end
  end
::method callStep                          /* in which step the nth call happened, 0 if not yet */
  expose callList
  use strict arg name,ordinal
  do c over callList
    if c[1]==name then if c[2]=ordinal then return c[3]
  end
  return 0
::method entry private                     /* the interpreter notes the state before each step */
  expose trace
  use strict arg n
  return trace[min(n+1,trace~items)]
::method lineAt
  expose trace
  use strict arg n
  do i=min(n+1,trace~items) to 1 by -1
    if trace[i][4]>0 then return trace[i][4]
  end
  return 0
::method returned private
  use strict arg n
  return self~outcome="RETURNED" & n=self~reached
/* "scope1:list=&heap1[0]; add#3:code=9; scope3:p=<uninitialized>; " -> one directory for each */
::method variablesAt private
  use strict arg n
  list=.array~new; seen=.array~new
  if self~returned(n) then return list
  text=self~entry(n)[5]; function="main"
  do while text\==""
    parse var text label "=" text
    stop=0
    do until next=0                          /* a value may hold "; ": it ends before the next label */
      next=text~pos("; ",stop+1)
      if next=0 then leave
      stop=next
      rest=text~substr(next+2)
      if rest=="" then leave
      parse var rest maybe "=" .
      if maybe~pos(":")>0 then if maybe~verify("; {}[]()&<>",'M')=0 then leave
    end
    if stop=0 then stop=text~length+1
    val=text~left(stop-1); text=text~substr(stop+2)
    parse var label owner ":" name
    if owner~pos("#")>0 then parse var owner function "#" .
    if seen~hasItem(label) then iterate      /* a global is in the snapshot once for each live function */
    seen~append(label)
    v=.directory~new
    v["function"]=function
    if owner=="global" then v["function"]="global"
    v["name"]=name; v["label"]=label
    v["known"]=(val\=="<uninitialized>"); v["value"]=val
    if \v["known"] then v["value"]=""
    list~append(v)
  end
  return list
::method state
  expose out
  use strict arg n
  s=.directory~new
  s["step"]=n; s["line"]=self~lineAt(n)
  s["variables"]=self~variablesAt(n)
  s["function"]=""
  if \self~returned(n) then do
    s["function"]="main"
    if s["variables"]~items>0 then s["function"]=s["variables"][s["variables"]~items]["function"]
  end
  s["heap"]=self~heapAt(n)
  s["output"]=""                              /* the interpreter keeps output for the whole run only */
  if n=self~reached then s["output"]=out
  return s
::method heapAt private
  expose events
  use strict arg n
  blocks=.array~new; byName=.directory~new
  do ev over events
    if ev[2]>n then leave
    if ev[3]=="ALLOC" & ev[4]~left(4)=="heap" then do
      b=.directory~new; b["name"]=ev[4]; b["live"]=.true; b["step"]=ev[2]; b["line"]=ev[6]
      blocks~append(b); byName[ev[4]]=b
    end
    if ev[3]=="FREE" then if byName[ev[4]]\==.nil then byName[ev[4]]["live"]=.false
  end
  return blocks
::method changes
  expose byStep
  use strict arg n
  list=.array~new
  if byStep[n]==.nil then return list
  do ev over byStep[n]
    c=.directory~new
    c["event"]=ev[1]; c["action"]=ev[3]~lower; c["where"]=ev[4]; c["line"]=ev[6]; c["old"]=ev[7]; c["new"]=ev[8]
    list~append(c)
  end
  return list
::method memory
  expose events
  use strict arg n,address,count
  parse var address block "[" from "]"
  if from=="" then from=0
  if block~left(4)\=="heap" | \from~datatype("W") then call benchRefuse "INVALID_ARGUMENT","in C source, memory is a heap block such as heap1 or heap1[4]; other values are in state"
  cells=.directory~new; seen=.false
  do ev over events
    if ev[2]>n then leave
    parse value ev[4] with name "[" i "]"
    if name\==block then iterate
    seen=.true
    if ev[3]=="WRITE" & i\=="" then cells[i]=ev[8]
  end
  if \seen then call benchRefuse "NOT_FOUND","there is no" block "at step" n
  list=.array~new
  do i=from for count
    c=.directory~new
    c["address"]=block"["i"]"; c["known"]=(cells[i]\==.nil & cells[i]\=="<uninitialized>"); c["value"]=""
    if c["known"] then c["value"]=cells[i]
    list~append(c)
  end
  m=.directory~new
  m["address"]=block"["from"]"; m["cells"]=list
  return m
::method lastWrite
  expose events
  use strict arg n,target
  label=target
  if target~left(4)\=="heap" then do
    parse var target function "." name
    if name=="" then do; name=function; function=""; end
    label=""
    do v over self~variablesAt(n)
      if v["name"]\==name then iterate
      if function=="" | v["function"]==function then label=v["label"]
    end
    if label=="" then call benchRefuse "NOT_FOUND","no live variable" target "at step" n
  end
  do i=events~items to 1 by -1
    ev=events[i]
    if ev[2]>n | ev[3]\=="WRITE" | ev[4]\==label then iterate
    w=.directory~new
    w["step"]=ev[2]; w["line"]=ev[6]; w["old"]=ev[7]; w["new"]=ev[8]; w["by"]=ev[5]~word(1)~strip("T","0123456789")~strip("T","#")||"()"
    return w
  end
  return .nil
::method stepText
  expose trace byStep
  use strict arg n
  t=""
  if n<trace~items then t=trace[n+1][2] trace[n+1][4] trace[n+1][5]
  if byStep[n]\==.nil then do ev over byStep[n]
    t=t||"0a"x||ev~makestring("L"," ")
  end
  return t
