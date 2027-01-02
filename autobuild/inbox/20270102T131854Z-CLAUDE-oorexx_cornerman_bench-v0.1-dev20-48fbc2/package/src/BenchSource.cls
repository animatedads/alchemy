/* BenchSource.cls - C and C++ source: asks for runs and reads their recordings.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 24 December 2026.
 * Interpreters: C ChatGPT, C++ Muse.  Neither is loaded here; their text is sent to a place.
 * The recording comes from a place that ran a stranger's program: each line is checked, none is run. */
::requires "BenchCore.cls"
::requires "BenchLibraries.cls"
::options digits 45

::class BenchSourceEngine public subclass BenchEngine
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-31"
::method level; return "source"
::method guestText
  expose text
  if var("TEXT") then return text
  text=benchGuestText(self~guestFiles)
  return text
::method platforms; return .BenchPlatforms~ALL
::method libraries; return .BenchLibraries~ALL
::method kit                               /* one for each choice of libraries, kept */
  expose kits
  use strict arg names
  if names=="" then return self
  if \var("KITS") then kits=.directory~new
  if kits[names]==.nil then kits[names]=.BenchKit~new(self,names,.BenchLibraries~guestText(names,self~adapter,self~id=="c"))
  return kits[names]
::method explorable
  use strict arg name
  if wordpos(name,.BenchLibraries~functions(self~libraries))>0 then return "bad_answer"
  return "api_fail"
::method checkBadAnswer
  use strict arg run,fault
  if run~libraries=="" then call benchRefuse "INVALID_ARGUMENT","bad_answer needs a library, and this session was opened without one"
  if wordpos(fault~name,.BenchLibraries~functions(run~libraries))=0 then call benchRefuse "INVALID_ARGUMENT","bad_answer takes one of:" .BenchLibraries~functions(run~libraries)||"; not" fault~name
  if fault~value<1 then call benchRefuse "INVALID_ARGUMENT","value is the number of the call, from 1"
  self~happened(run,fault)
::method happened                          /* a call that is over cannot be changed */
  use strict arg run,fault
  do c over run~callList
    if c[1]==fault~name & c[2]=fault~value & c[3]<=fault~step then call benchRefuse "CONFLICT",fault~name "number" fault~value "already happened in step" c[3]||". Choose a step before that, or a later call."
  end
::method calls
  use strict arg run
  return run~callList
::method checkFault
  use strict arg run,fault
  self~checkFault:super(run,fault)
  if fault~kind="set" then do
    if \fault~value~datatype("W") then call benchRefuse "INVALID_ARGUMENT","value must be a whole number"
    run~checkSet(fault)
  end

::class BenchCEngine public subclass BenchSourceEngine
::method room; return 128
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-31"
::method id; return "c"
::method title; return "C"
::method version; return "oorexx_rexxmas_c_interpreter 0.43"
::method guestFiles; return .array~of("RunSource.cls","CInterpreter.cls","CDialectAix.cls","CDialectIle.cls","RunC.cls")
::method entry; return "benchRunC"
::method adapter; return "CConnectorLibrary.cls"
::method platformNote
  use strict arg name
  select case name
    when "linux" then return "x86-64 Linux: long and pointers 8 bytes, little-endian, char has a sign"
    when "ibmi" then return "IBM i, ILE C: its macros, and char without a sign. Sizes and byte order stay those of Linux; characters are ASCII"
    when "aix64" then return "AIX on Power, -m64: long and pointers 8 bytes, big-endian, char without a sign"
    otherwise return "AIX on Power, -m32: long and pointers 4 bytes, big-endian, char without a sign"
  end
::method faultKinds; return "api_fail short_io bad_answer halt set"
::method takesFiles; return .true
::method targets; return "a variable (qty, or add.qty for a certain function), a heap byte (heap1[4]) or a file (file:out.txt)"
::method credit; return "Architecture Tom Dyer; C interpreter ChatGPT; adapter Claude (Opus 5.6)"
::method newRun
  use strict arg source,input,faults,mostSteps
  return .BenchCRun~new(source,input,faults,mostSteps)
::method checkFault
  use strict arg run,fault
  self~checkFault:super(run,fault)
  if fault~kind=="bad_answer" then do; self~checkBadAnswer(run,fault); return; end
  if fault~kind=="short_io" then do
    if wordpos(fault~name,"fread fwrite")=0 then call benchRefuse "INVALID_ARGUMENT","short_io takes fread or fwrite; not" fault~name
  end
  else if fault~kind\=="api_fail" then return
  else if wordpos(fault~name,"malloc calloc realloc fopen fread fwrite fclose fgetc getc fgets")=0 then call benchRefuse "INVALID_ARGUMENT","api_fail takes malloc, calloc, realloc, fopen, fread, fwrite, fclose, fgetc, getc or fgets; not" fault~name
  if fault~value<1 then call benchRefuse "INVALID_ARGUMENT","value is the number of the call that fails, from 1"
  self~happened(run,fault)

::class BenchCppEngine public subclass BenchSourceEngine
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-31"
::method heap; return 160                   /* v42.20: 144 is not enough and 152 is, measured 2 January 2027 */
::method room; return 192
::method id; return "cpp"
::method title; return "C++"
::method version; return "oorexx_rexxmas_cpp 42.20"
::method guestFiles; return .array~of("RunSource.cls","CppInterpreter.cls","CppDialectIle.cls","CppDialectOpenXlAix.cls","RunCpp.cls")
::method entry; return "benchRunCpp"
::method adapter; return "CppConnectorLibrary.cls"
::method platformNote
  use strict arg name
  select case name
    when "linux" then return "x86-64 Linux, as g++ 13: long and pointers 8 bytes, little-endian, char has a sign"
    when "ibmi" then return "IBM i, ILE C++ with DTAMDL(*LLP64): pointers 8 bytes, big-endian, char without a sign; characters are ASCII"
    when "aix64" then return "AIX on Power, Open XL -m64: long and pointers 8 bytes, big-endian, char without a sign"
    otherwise return "AIX on Power, Open XL -m32: long and pointers 4 bytes, big-endian, char without a sign"
  end
::method caution; return "This C++ interpreter is young. On some programs it gives another answer than a compiler, without a word. Check a result that matters."
::method faultKinds; return "api_fail bad_answer halt set"
::method targets; return "a variable (qty, or add.qty for a certain function)"
::method credit; return "Architecture Tom Dyer; C++ interpreter Muse and Claude; adapter Claude (Opus 5.6)"
::method newRun
  use strict arg source,input,faults,mostSteps
  return .BenchCppRun~new(source,input,faults,mostSteps)
::method checkFault
  use strict arg run,fault
  self~checkFault:super(run,fault)
  if fault~kind=="bad_answer" then do; self~checkBadAnswer(run,fault); return; end
  if fault~kind\=="api_fail" then return
  if fault~name\=="allocation" then call benchRefuse "INVALID_ARGUMENT","api_fail takes the name allocation: new, malloc, calloc and realloc are counted together"
  if fault~value<1 then call benchRefuse "INVALID_ARGUMENT","value is the number of the allocation that fails, from 1"

::class BenchSourceRun public subclass BenchRun
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-31"
::attribute callList get
::attribute noteList get
::method init
  expose source input faults kinds lines outs texts events byStep callList held output parsed
  use strict arg source,input,faults,mostSteps
  self~init:super(faults,mostSteps)
  self~clear
::method clear private
  expose kinds lines outs texts events byStep callList held output parsed writes crossings noteList marks made
  marks=.array~new; made=.directory~new
  noteList=.array~new
  crossings=.array~new; writes=.array~new; kinds=.array~new; lines=.array~new; outs=.array~new; texts=.array~new; events=.array~new; byStep=.directory~new
  callList=.array~new; held=.array~new; output=""; parsed=.directory~new
::method request
  expose source input faults
  use strict arg most
  t="BENCH_RUN 1"||"0a"x||"LIMIT" most||"0a"x||"INPUT" c2x(input)||"0a"x
  if self~files\=="" then do row over benchFiles(self~files); t=t||"FILE" c2x(row[1]) c2x(row[2])||"0a"x; end
  if self~platform\=="" then t=t||"PLATFORM" self~platform||"0a"x
  if self~libraries\=="" then t=t||"LIBRARIES" self~libraries||"0a"x
  do f over faults
    if f~kind\=="halt" then t=t||"FAULT" f~step f~kind c2x(f~name) f~value||"0a"x
  end
  return t||"SOURCE" c2x(source)||"0a"x
::method take
  expose kinds lines outs texts events byStep callList held output parsed crossings noteList marks
  use strict arg request,answer
  if answer~left(10)=="BENCH_BAD " then do
    parse var answer . code line message ("0a"x)
    if wordpos(code,"INVALID_ARGUMENT CONFLICT")=0 then self~bad("a refusal with the code" code)
    call benchRefuse code,self~textOf(message),self~count(line)
  end
  if answer~left(18)\=="BENCH_RECORDING 1"||"0a"x | answer~right(1)\=="0a"x then self~bad("not a whole recording")
  self~clear; now=""; news=.array~new; none=.array~new; ended=.false; number=0; nul="00"x
  do l over answer~substr(19)~makearray("0a"x)
    number=number+1
    if ended then self~bad("something follows the end")
    parse var l tag rest
    select case tag
      when "P" then do
        parse var rest kind line size more
        if size=="" | more\=="" then self~bad("line" number)
        kinds~append(self~textOf(kind)); lines~append(self~count(line)); outs~append(size)
        if kinds~items//64=1 then marks~append(now)        /* a whole state at each 64th step, and what is new at each */
        if news~items=0 then texts~append(none); else do; texts~append(news); news=.array~new; end
      end
      when "V" then do; now=self~textOf(rest); news~append(.array~of(0,0,now)); end
      when "D" then do
        parse var rest before after middle more
        if middle=="" | more\=="" then self~bad("line" number)
        before=self~count(before); after=self~count(after); middle=self~textOf(middle)
        if before+after>now~length then self~bad("line" number "keeps more than there is")
        now=now~left(before)||middle||now~right(after); news~append(.array~of(before,after,middle))
      end
      when "E" then do
        parse var rest at action line by where old new more
        if new=="" | more\=="" then self~bad("line" number)
        by=self~textOf(by); at=self~count(at); where=self~textOf(where); old=self~fromFiles(self~textOf(old)); new=self~fromFiles(self~textOf(new))
        if action~left(5)=="file_" then parse value self~fileEvent(at,action,where,old,new) with action (nul) where (nul) old (nul) new
        if by=="by hand" then at=at-1          /* it was done in the state before that step */
        ev=.array~of(events~items+1,at,action,where,by,self~count(line),old,new)
        events~append(ev)
        if byStep[at]==.nil then byStep[at]=.array~new
        byStep[at]~append(ev)
      end
      when "A" then do
        parse var rest name nth at line .
        callList~append(.array~of(name,self~count(nth),self~count(at),self~count(line)))
      end
      when "C" then do                       /* a call that crossed into a library */
        parse var rest at line library name nth provider abi status inSize in outSize made more
        if made=="" | more\=="" then self~bad("line" number)
        d=.directory~new
        d["library"]=library; d["function"]=name; d["number"]=self~count(nth); d["step"]=self~count(at); d["line"]=self~count(line)
        d["provider"]=provider; d["platformAbi"]=self~textOf(abi); d["ok"]=(status=="OK")
        d["bytesIn"]=self~count(inSize); d["in"]=c2x(self~textOf(in)); d["bytesOut"]=self~count(outSize); d["out"]=c2x(self~textOf(made))~lower
        crossings~append(d)
      end
      when "N" then do                       /* what the interpreter remarks: code line text */
        parse var rest code line message more
        if message=="" | more\=="" then self~bad("line" number)
        noteList~append(.array~of(self~textOf(code),self~count(line),self~textOf(message)))
      end
      when "L" then do; parse var rest block size .; held~append(self~textOf(block)); end
      when "O" then output=self~textOf(rest)
      when "END" then do
        parse var rest outcome steps v code line message more
        if message=="" | more\=="" then self~bad("the end is cut short")
        if wordpos(outcome,"RUNNING RETURNED REFUSED LIMIT")=0 then self~bad("the outcome" outcome)
        self~outcome=outcome; self~reached=self~count(steps); self~ended=(outcome\=="RUNNING"); self~value=.nil; self~refusal=.nil
        if outcome=="RETURNED" then self~value=self~textOf(v)
        if outcome=="REFUSED" | outcome=="LIMIT" then do
          r=.directory~new
          r["code"]=code; r["message"]=self~textOf(message); r["hint"]=""; r["line"]=self~count(line)
          self~refusal=r
        end
        ended=.true
      end
      otherwise self~bad("line" number "has the mark" tag)
    end
  end
  if \ended | kinds~items=0 then self~bad("no end or no steps")
/* FILE_WRITE of the C interpreter: length=N offset=N bytes=HEX exists=0|1 origins=HEX, before and after.  Said in words. */
::method fileEvent private
  expose writes
  use strict arg at,action,where,old,new
  nul="00"x; name=where
  if where~left(6)=="vfile:" then if where~substr(7)~datatype("X") then name=x2c(where~substr(7))
  if where~left(7)=="&vfile:" then name=where~substr(8)
  if action\=="file_write" then return action||nul||"file:"name||nul||old||nul||new
  parse var old "length=" oldLong " offset=" . " bytes=" oldBytes " exists=" was " "
  parse var new "length=" long " offset=" from " bytes=" bytes " exists=" . " "
  long=self~count(long); from=self~count(from)
  if bytes\=="" & \bytes~datatype("X") then self~bad("bytes of a file")
  if oldBytes\=="" & \oldBytes~datatype("X") then self~bad("bytes of a file")
  writes~append(.array~of(at,name,long,from,x2c(bytes)))
  if was=="0" then before="no such file"
  else before=self~said(from,oldBytes,oldLong)
  return "write"||nul||"file:"name||nul||before||nul||self~said(from,bytes,long)
::method said private
  use strict arg from,hex,long
  if hex=="" then return "size" long
  b=x2c(hex); more=""
  if b~length>40 then do; b=b~left(40); more="..."; end
  if b~verify(xrange("20"x,"7e"x)||"0a090d"x)=0 then b='"'||b~changestr("0a"x,"\n")~changestr("09"x,"\t")~changestr("0d"x,"\r")||'"'
  else b="hex" c2x(b)
  return "at" from b||more", size" long
/* The C interpreter marks a byte that came from a file with the name in hexadecimal; plain names are written out. */
::method fromFiles private
  use strict arg t
  if t~pos("file:")=0 then return t
  out=""
  do while t\==""
    parse var t head "file:" t
    if t=="" then return out||head
    e=t~verify("0123456789ABCDEF"); if e=0 then e=t~length+1
    hex=t~left(e-1); t=t~substr(e); name="file:"hex
    if hex\=="" & hex~length//2=0 then if x2c(hex)~verify(xrange("a","z")xrange("A","Z")xrange("0","9")"._-/")=0 then name="file:"x2c(hex)
    out=out||head||name
  end
  return out
::method hasFiles private
  expose writes
  return writes~items>0
/* what each file holds at step n: what the caller gave, and every write up to there */
::method filesAt private
  expose writes
  use strict arg n
  names=.array~new; held=.directory~new
  if self~files\=="" then do row over benchFiles(self~files); names~append(row[1]); held[c2x(row[1])]=row[2]; end
  do w over writes
    if w[1]>n then iterate
    k=c2x(w[2])
    if held[k]==.nil then do; names~append(w[2]); held[k]=""; end
    held[k]=held[k]~left(w[3],"00"x)
    if w[5]\=="" then held[k]=held[k]~overlay(w[5],w[4]+1)
  end
  list=.array~new
  do name over names
    d=.directory~new; b=held[c2x(name)]
    d["name"]=name; d["size"]=b~length; d["text"]=b~left(min(b~length,4000)); d["more"]=(b~length>4000)
    list~append(d)
  end
  return list
::method bad private
  use strict arg text
  call benchRefuse "INTERNAL","the recording cannot be read:" text
::method count private
  use strict arg v
  if \v~datatype("W") then self~bad("'"v~left(20)"' is not a number")
  if v<0 then self~bad(v "is negative")
  return v
::method textOf private
  use strict arg t
  if t~left(1)=="=" then return t~substr(2)
  if t=="#" then return ""
  if t~left(1)=="#" & t~length//2=1 then if t~substr(2)~datatype("X") then return x2c(t~substr(2))
  self~bad("a text")
::method hasStateText; return .true        /* its states are texts of rows */
::method faultList private
  expose faults
  return faults
::method row private                       /* row n+1 is what step n+1 finds, so it is the state at n */
  expose kinds
  use strict arg n
  return min(n+1,kinds~items)
::method kindAt
  expose kinds
  use strict arg n
  return kinds[self~row(n)]
::method lineAt
  expose lines
  use strict arg n
  do i=self~row(n) to 1 by -1
    if lines[i]>0 then return lines[i]
  end
  return 0
::method returned private
  use strict arg n
  return self~outcome=="RETURNED" & n=self~reached
::method parseVariables abstract           /* the V text -> array of directories */
/* The state that row k finds.  The 64 of a group are made together, and the last few groups are kept. */
::method stateText private
  expose texts marks made
  use strict arg k
  g=(k-1)%64+1; group=made[g]
  if group==.nil then do
    if made~items>7 then made=.directory~new
    group=.array~new; now=marks[g]
    do i=(g-1)*64+1 to min(g*64,texts~items)
      if i>(g-1)*64+1 then do c over texts[i]; now=now~left(c[1])||c[3]||now~right(c[2]); end
      group~append(self~fromFiles(now))
    end
    made[g]=group
  end
  return group[(k-1)//64+1]
::method variablesAt
  expose parsed faults
  use strict arg n
  if self~returned(n) then return .array~new
  t=self~stateText(self~row(n))
  list=parsed[t]
  if list==.nil then do
    list=self~parseVariables(t)
    if parsed~items>2000 then parsed=.directory~new
    parsed[t]=list
  end
  if \self~overlays then return list
  do f over faults                            /* a value put in at this step is shown from this step on */
    if f~kind\=="set" | f~step\=n then iterate
    i=self~find(list,f~name)
    if i=0 then iterate
    list=list~copy; v=list[i]~copy; v["value"]=f~value; v["known"]=.true; list[i]=v
  end
  return list
::method overlays; return .true
/* The innermost live variable of that name; add.qty is qty of add. */
::method find private
  use strict arg list,target
  if target~pos(".")>0 then parse var target function "." name
  else do; function=""; name=target; end
  do i=list~items to 1 by -1
    if list[i]["name"]\==name then iterate
    if function=="" | list[i]["function"]==function then return i
  end
  return 0
::method checkSet
  expose kinds
  use strict arg fault
  if self~ended & fault~step>=self~reached then call benchRefuse "CONFLICT","the program ends at step" self~reached||"; nothing would run after the change"
  if fault~name=="" then call benchRefuse "INVALID_ARGUMENT","set needs name: the variable to change, as state shows it"
  if self~find(self~variablesAt(fault~step),fault~name)=0 then call benchRefuse "INVALID_ARGUMENT","no live variable" fault~name "at step" fault~step
::method outputAt private
  expose outs output
  use strict arg n
  if n=self~reached then return output
  size=outs[self~row(n)]
  if size<0 then return ""
  return output~left(min(size,output~length))
::method state
  expose outs crossings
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
  if self~files\=="" | self~hasFiles then s["files"]=self~filesAt(n)
  s["output"]=self~outputAt(n)
  if self~libraries\=="" then do
    s["libraryCalls"]=.array~new
    do d over crossings; if d["step"]<=n then s["libraryCalls"]~append(d); end
  end
  s["outputKnown"]=(n=self~reached | outs[self~row(n)]>=0)
  return s
::method heapAt private
  expose events
  use strict arg n
  blocks=.array~new; byName=.directory~new
  do ev over events
    if ev[2]>n then iterate
    if ev[3]=="alloc" & ev[4]~left(4)=="heap" then do
      b=.directory~new; b["name"]=ev[4]; b["live"]=.true; b["step"]=ev[2]; b["line"]=ev[6]
      blocks~append(b); byName[ev[4]]=b
    end
    if ev[3]=="free" then if byName[ev[4]]\==.nil then byName[ev[4]]["live"]=.false
  end
  return blocks
::method leaks
  expose held
  return held~items
::method eventsAt private
  expose byStep
  use strict arg n
  if byStep[n]==.nil then return .array~new
  return byStep[n]
::method stepText
  expose kinds lines texts
  use strict arg n
  t=""
  if n<kinds~items then do; t=kinds[n+1] lines[n+1]; do c over texts[n+1]; t=t c[1] c[2] c[3]; end; end
  do ev over self~eventsAt(n); t=t||"0a"x||ev~section(3)~makestring("L"," "); end
  return t
::method eventList private
  expose events
  return events

::class BenchCRun public subclass BenchSourceRun
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-31"
/* The interpreter takes a change only where it stands before a statement. */
::method checkSet
  use strict arg fault
  self~checkSet:super(fault)
  if self~kindAt(fault~step)~left(5)=="stmt:" then return
  next=0
  do n=fault~step+1 to self~reached-1
    if self~kindAt(n)~left(5)=="stmt:" then do; next=n; leave; end
  end
  text="step" fault~step "is inside a statement; a value is changed between statements"
  if next>0 then text=text||". The next such step is" next
  call benchRefuse "CONFLICT",text
/* "scope1:list=&heap1[0]; add#3:code=9; scope3:p=<uninitialized>; " -> one directory for each */
::method parseVariables
  use strict arg text
  list=.array~new; seen=.directory~new
  function="main"; depth=1; owners=.directory~new; owners["main#1"]=1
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
    if owner~pos("#")>0 then do
      parse var owner function "#" .
      if owners[owner]==.nil then owners[owner]=owners~items+1
      depth=owners[owner]
    end
    if seen[label]\==.nil then iterate       /* a global is in the snapshot once for each live function */
    seen[label]=.true
    v=.directory~new
    v["function"]=function; v["depth"]=depth
    if owner=="global" then do; v["function"]="global"; v["depth"]=0; end
    v["name"]=name; v["label"]=label; v["type"]=""
    v["known"]=(val\=="<uninitialized>"); v["value"]=val
    if \v["known"] then v["value"]=""
    list~append(v)
  end
  return list
::method changes
  use strict arg n
  list=.array~new
  do ev over self~eventsAt(n)
    c=.directory~new
    c["event"]=ev[1]; c["action"]=ev[3]; c["where"]=ev[4]; c["by"]=ev[5]; c["line"]=ev[6]; c["old"]=ev[7]; c["new"]=ev[8]
    list~append(c)
  end
  return list
::method memory
  use strict arg n,address,count
  parse var address block "[" from "]"
  if from=="" then from=0
  if block~left(4)\=="heap" | \from~datatype("W") then call benchRefuse "INVALID_ARGUMENT","in C source, memory is a heap block such as heap1 or heap1[4]; other values are in state"
  cells=.directory~new; seen=.false
  do ev over self~eventList
    if ev[2]>n then iterate
    parse value ev[4] with name "[" i "]"
    if name\==block then iterate
    seen=.true
    if ev[3]=="write" & i\=="" then cells[i]=ev[8]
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
  use strict arg n,target
  label=target
  if target~left(4)\=="heap" & target~left(5)\=="file:" then do
    list=self~variablesAt(n); i=self~find(list,target)
    if i=0 then call benchRefuse "NOT_FOUND","no live variable" target "at step" n
    label=list[i]["label"]
  end
  events=self~eventList
  do i=events~items to 1 by -1
    ev=events[i]
    if ev[2]>n | ev[3]\=="write" | ev[4]\==label then iterate
    w=.directory~new
    w["step"]=ev[2]; w["line"]=ev[6]; w["old"]=ev[7]; w["new"]=ev[8]; w["by"]=ev[5]
    return w
  end
  return .nil

/* Muse's interpreter notes the state before each statement.  What a step changed is the difference of two states,
   so a value written over itself is not seen as a change. */
::class BenchCppRun public subclass BenchSourceRun
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-31"
::method parseVariables
  use strict arg text
  list=.array~new
  do while text\==""
    parse var text function depth name type known val text
    if val=="" then self~bad("a variable is cut short")
    v=.directory~new
    v["function"]=self~textOf(function); v["depth"]=self~count(depth); v["name"]=self~textOf(name); v["type"]=self~textOf(type)
    v["known"]=(known=1); v["value"]=self~textOf(val)
    if \v["known"] then v["value"]=""
    v["label"]=v["function"]"#"v["depth"]":"v["name"]
    list~append(v)
  end
  return list
::method leaks                             /* the interpreter does not say what is still held */
  return -1
::method depthAt                           /* how many calls are live when step n+1 begins */
  use strict arg n
  parse value self~kindAt(n) with "/" depth
  return depth
/* The line of what step n did for the call at a depth.  When a called function has just returned, that is the line
   of the call and not that of its return: the statement that waited for the value. */
::method callLine private
  use strict arg n,depth
  do k=n-1 to 0 by -1
    if self~depthAt(k)<=depth then return self~lineAt(k)
  end
  return self~lineAt(n-1)
::method difference private                /* what differs between two lists: label, old, new */
  use strict arg one,two
  was=.directory~new; list=.array~new
  do v over one; was[v["label"]]=v["known"] v["value"]; end
  do v over two
    now=v["known"] v["value"]; old=was[v["label"]]
    if old==now then iterate
    if old==.nil then if \v["known"] then iterate
    parse var old . oldText
    if old==.nil then oldText=""
    list~append(.array~of(v,oldText,v["value"]))
  end
  return list
::method changes
  use strict arg n
  return self~varChanges(n)
::method varChanges                        /* the variables that a step changed */
  use strict arg n
  list=.array~new
  if n<1 then return list
  hand=.false
  do ev over self~eventsAt(n); if ev[5]=="by hand" then hand=.true; end
  do d over self~difference(self~variablesAt(n-1),self~variablesAt(n))
    c=.directory~new
    c["event"]=0; c["action"]="write"; c["where"]=d[1]["label"]; c["line"]=self~callLine(n,d[1]["depth"]); c["old"]=d[2]; c["new"]=d[3]
    c["by"]=d[1]["function"]"()"
    if hand then do ev over self~eventsAt(n); if ev[4]==d[1]["name"] then c["by"]="by hand"; end
    list~append(c)
  end
  return list
::method memory
  use strict arg n,address,count
  call benchRefuse "INVALID_ARGUMENT","the C++ engine shows variables, objects and containers in state; it has no memory to read by address"
::method lastWrite
  use strict arg n,target
  list=self~variablesAt(n); i=self~find(list,target)
  if i=0 then call benchRefuse "NOT_FOUND","no live variable" target "at step" n
  label=list[i]["label"]
  lead=" "benchEncode(list[i]["function"]) list[i]["depth"] benchEncode(list[i]["name"])" "; row=""
  if self~hasStateText & \self~returned(n) then do   /* the variable as the state's text has it */
    t=self~stateText(self~row(n))" "; p=(" "t)~pos(lead)
    if p>0 then do; parse value (" "t)~substr(p+lead~length) with type known val .; row=lead||type known val" "; end
  end
  set=.set~new; do f over self~faultList; if f~kind=="set" then do; set~put(f~step); set~put(f~step+1); end; end
  do k=n to 1 by -1
    /* the same text before and after the step: the step did not change it.  A long way back is made of such steps. */
    if row\=="" & \set~hasIndex(k) & \self~returned(k) then
      if (" "self~stateText(self~row(k-1))" ")~pos(row)>0 then if (" "self~stateText(self~row(k))" ")~pos(row)>0 then iterate
    do c over self~varChanges(k)
      if c["where"]\==label then iterate
      w=.directory~new
      w["step"]=k; w["line"]=c["line"]; w["old"]=c["old"]; w["new"]=c["new"]; w["by"]=c["by"]
      return w
    end
    gone=.true                                /* another call of the function had this place before */
    do v over self~variablesAt(k-1); if v["label"]==label then gone=.false; end
    if gone then leave
  end
  return .nil
