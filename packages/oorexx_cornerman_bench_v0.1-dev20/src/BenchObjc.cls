/* BenchObjc.cls - Objective-C source: asks for runs and reads their recordings.
 * Architecture: Tom Dyer.  Interpreter and its recording: Claude (Opus 5.6), lane rexxmas-objc, unchanged.
 * Adapter: Claude (Opus 5.6), 24 December 2026.
 * Only the reader of recordings (OcRecord.cls) is loaded here; the interpreter's one text goes to a place. */
::requires "BenchSource.cls"
::requires "OcRecord.cls"
::options digits 45

::class BenchObjcEngine public subclass BenchSourceEngine
::method room; return 128
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-24"
::method id; return "objc"
::method title; return "Objective-C"
::method version; return "oorexx_objc_interpreter 0.39"
::method entry; return "ocRun"
::method faultKinds; return "api_fail halt set"
::method targets; return "a variable (qty, or -[Box add:].qty for a certain method)"
::method credit; return "Architecture Tom Dyer; Objective-C interpreter and adapter Claude (Opus 5.6)"
::method platforms; return ""
::method libraries; return ""
::method guestText                         /* made by its author as one text; its first line is for a command line */
  expose text
  if var("TEXT") then return text
  path=SysSearchPath("REXX_PATH","OcRecord.cls")
  if path=="" then call benchRefuse "PLUGIN_UNAVAILABLE","this bench was installed without the Objective-C interpreter"
  t=benchGuestText(.array~of(path~left(path~lastPos("/"))"umi/objc_run.rex"))
  at=t~pos("0a"x"return ocRun(arg(1))"||"0a"x)
  if at=0 then call benchRefuse "PLUGIN_UNAVAILABLE","the Objective-C interpreter's text is not the one this bench knows"
  text="::options digits 60"||"0a"x||t~substr(at+22)
  return text
::method newRun
  use strict arg source,input,faults,mostSteps
  return .BenchObjcRun~new(source,input,faults,mostSteps)
::method checkFault
  use strict arg run,fault
  self~checkFault:super(run,fault)
  if fault~kind=="set" then if fault~name~pos(".")=0 then call benchRefuse "INVALID_ARGUMENT","name the function too: main."fault~name
  if fault~kind\=="api_fail" then return
  if fault~name=="" | fault~value<1 then call benchRefuse "INVALID_ARGUMENT","api_fail takes the name of a call as explore gives it, and its number from 1"
  do c over run~callList
    if c[1]==fault~name & c[2]=fault~value & c[3]<=fault~step then call benchRefuse "CONFLICT",fault~name "number" fault~value "already happened in step" c[3]||". Choose a step before that, or a later call."
  end

::class BenchObjcRun public subclass BenchCppRun
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-24"
::method init
  expose source input faults rec byStep calls lists
  use strict arg source,input,faults,mostSteps
  self~init:super(source,input,faults,mostSteps)
  rec=.nil; byStep=.directory~new; calls=.array~new; lists=.directory~new
/* A call that fails is name=answer, as explore gives it: -[Net get:]=nil.  alloc alone is an allocation. */
::method request
  expose source input faults
  use strict arg most
  b=.array~of("OBJC_RUN/1","UNTIL" most+1,"CALLS 1")
  do f over faults
    select case f~kind
      when "set" then do
        at=f~name~lastPos(".")
        b~append("CHANGE" .OcRecording~fields(.array~of(f~step+1,f~name~left(at-1),f~name~substr(at+1),f~value)))
      end
      when "api_fail" then do
        parse value f~name with name "=" answer
        if answer=="" then answer="nil"
        if name=="alloc" then b~append("FAULT" .OcRecording~fields(.array~of("ALLOC",f~value)))
        else b~append("FAULT" .OcRecording~fields(.array~of("ANSWER",name,f~value,answer)))
      end
      otherwise nop
    end
  end
  if input\=="" then b~append("INPUT" .OcRecording~coded(input))
  b~append("SOURCE" .OcRecording~coded(source))
  return b~toString("L","0a"x)||"0a"x
::method take
  expose rec byStep calls lists
  use strict arg request,answer
  if answer~left(12)=="OBJC_NOT_RUN" then self~bad(answer~left(200))
  signal on syntax name broken
  r=.OcRecording~read(answer); f=r~final; events=r~events
  signal off syntax
  code=""; if f~hasIndex("code") then code=f["code"]
  if code~left(7)=="CHANGE_" then call benchRefuse "CONFLICT",f["what"]
  if f["outcome"]=="REFUSE" & r~steps=0 then call benchRefuse "INVALID_ARGUMENT","the Objective-C interpreter does not take this source:" code f["what"],f["line"]
  if r~steps=0 then self~bad("no steps")
  rec=r; byStep=.directory~new; calls=.array~new; lists=.directory~new
  do e over events
    parse value e[2] e[3] with at line .
    if e[8]=="OUTSIDE" then do; at=at-1; by="by hand"; end
    else by=""
    if e[4]=="CALL" then do
      name=e[5]; if name\=="alloc" then name=name"="e[7]
      calls~append(.array~of(name,e[6],at,line))
      iterate
    end
    ev=.array~of(e[1],at,e[4]~lower,e[5],by,line,e[6],e[7])
    if byStep[at]==.nil then byStep[at]=.array~new
    byStep[at]~append(ev)
  end
  self~value=.nil; self~refusal=.nil; self~ended=.true; self~outcome="REFUSED"; self~reached=f["steps"]-1
  d=.directory~new; d["code"]=code; d["message"]=f["what"]; d["hint"]=""; d["line"]=f["line"]
  select case f["outcome"]
    when "RETURN" then do; self~outcome="RETURNED"; self~value=f["value"]; self~reached=f["steps"]; end
    when "EXCEPTION" then do; d["code"]="UNCAUGHT_EXCEPTION"; self~refusal=d; end
    when "STOPPED" then
      if code=="RECORDING_FULL" then do; self~outcome="LIMIT"; self~refusal=d; end
      else do; self~outcome="RUNNING"; self~ended=.false; end
    when "REFUSE" then do
      if wordpos(code,"STEP_LIMIT MEMORY STACK_DEPTH")>0 then self~outcome="LIMIT"
      self~refusal=d
    end
    otherwise self~bad("the outcome" f["outcome"])
  end
  return
  broken:
  self~bad(condition("O")~message)
::method notes
  expose rec
  if rec==.nil | \self~ended then return .array~new
  list=.array~new
  do n over rec~final["notes"]; list~append(.array~of(n[1],n[2],n[3])); end
  return list
::method leaks                             /* objects nobody can free any more, and cycles; known when main returned */
  if self~outcome\=="RETURNED" then return -1
  k=0
  do n over self~notes; if wordpos(n[1],"LEAK RETAIN_CYCLE LEFT_BY_THROW")>0 then k=k+1; end
  return k
::method callList
  expose calls
  return calls
::method eventsAt private
  expose byStep
  use strict arg n
  if byStep[n]==.nil then return .array~new
  return byStep[n]
::method over private                      /* main has returned: nothing is live */
  expose rec
  use strict arg n
  return n>=rec~steps
::method lineAt
  expose rec
  use strict arg n
  if self~over(n) then return rec~lineAt(rec~steps)
  return rec~lineAt(n+1)
::method depthAt
  expose rec
  use strict arg n
  if self~over(n) then return 0
  return rec~at(n+1)["state"]~items
::method hasStateText; return .false       /* its states are lists of its own recorder */
::method variablesAt
  expose rec lists
  use strict arg n
  if self~over(n) then return .array~new
  if lists[n]\==.nil then return lists[n]
  list=.array~new; s=rec~at(n+1)["state"]
  do i=s~items to 1 by -1                     /* theirs has the running call first */
    depth=s~items+1-i
    do x over s[i][2]
      v=.directory~new
      v["function"]=s[i][1]; v["depth"]=depth; v["name"]=x[1]; v["type"]=x[4]
      v["known"]=(x[3]=1); v["value"]=x[2]
      if \v["known"] then v["value"]=""
      v["label"]=s[i][1]"#"depth":"||x[1]
      list~append(v)
    end
  end
  if lists~items>2000 then lists=.directory~new
  lists[n]=list
  return list
::method find private                      /* a method's name has blanks and colons: the last dot parts it */
  use strict arg list,target
  at=target~lastPos("."); function=""; name=target
  if at>0 then do; function=target~left(at-1); name=target~substr(at+1); end
  do i=list~items to 1 by -1
    if list[i]["name"]\==name then iterate
    if function=="" | list[i]["function"]==function then return i
  end
  return 0
::method state
  expose rec
  use strict arg n
  s=.directory~new
  s["step"]=n; s["line"]=self~lineAt(n); s["variables"]=self~variablesAt(n); s["function"]=""; s["heap"]=.array~new
  s["objects"]=.array~new; s["outputKnown"]=.true
  if self~over(n) then do; s["output"]=rec~final["output"]; s["log"]=rec~final["log"]; return s; end
  a=rec~at(n+1)
  s["function"]=a["state"][1][1]; s["output"]=a["output"]; s["log"]=a["log"]
  do o over a["objects"]
    d=.directory~new
    d["object"]=o[1]; d["class"]=o[2]; d["line"]=o[3]; d["count"]=o[4]; d["shown"]=o[7]; d["fields"]=.array~new
    do v over o[5]
      x=.directory~new; x["name"]=v[1]; x["type"]=v[4]; x["known"]=(v[3]=1); x["value"]=v[2]
      if \x["known"] then x["value"]=""
      d["fields"]~append(x)
    end
    s["objects"]~append(d)
  end
  return s
::method changes                           /* reads, writes, allocations, retains and releases, in their order */
  use strict arg n
  list=.array~new
  do ev over self~eventsAt(n)
    c=.directory~new
    c["event"]=ev[1]; c["action"]=ev[3]; c["where"]=ev[4]; c["by"]=ev[5]; c["line"]=ev[6]; c["old"]=ev[7]; c["new"]=ev[8]
    list~append(c)
  end
  return list
::method stepText
  use strict arg n
  t=self~lineAt(n)
  do v over self~variablesAt(n); t=t||"0a"x||v["label"]"="v["known"] v["value"]; end
  do ev over self~eventsAt(n); t=t||"0a"x||ev~section(3)~makestring("L"," "); end
  return t
::method memory
  use strict arg n,address,count
  call benchRefuse "INVALID_ARGUMENT","the Objective-C engine shows variables and objects in state; it has no memory to read by address"
