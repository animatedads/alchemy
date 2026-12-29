/* RunC.cls - one run of a C program as a pure function: a request goes in, a recording comes out.
 * Architecture: Tom Dyer.  Interpreter: ChatGPT (CInterpreter.cls v0.35, unchanged).  This: Claude (Opus 5.6).
 * The source is run as it is.  There is no compiler.                                               */
::routine benchRunC public
  use arg text,job="",step=""
  q=benchRequest(text); plan=.array~new
  do f over q["faults"]                       /* a fault of a file call is given by where the call stands: a run without it finds that */
    if f[2]=="api_fail" then if wordpos(f[3],"malloc calloc realloc")>0 then iterate
    if f[2]\=="api_fail" & f[2]\=="short_io" then iterate
    e=.CEngine~new; answer=benchRunC1(q,plan,e); at=.nil
    if answer~left(10)=="BENCH_BAD " then return answer
    do c over e~faultCoordinates
      if c[1]=="io" & c[2]==f[3] & c[3]=f[4] then at=c
    end
    if at==.nil then return benchBad("CONFLICT",0,"the program does not come to" f[3] "number" f[4])
    if f[2]=="api_fail" then plan~append(.array~of("io",at[2],at[3],at[5],at[6],"error",0,.array~new,at[7]))
    else plan~append(.array~of("io",at[2],at[3],at[5],at[6],"short",1,.array~new,at[7]))
  end
  e=.CEngine~new; answer=benchRunC1(q,plan,e)
  if answer~left(10)\=="BENCH_BAD " & plan~items>0 then do
    hit=0
    do ev over e~auditEvents; if ev[3]=="INJECT" then if wordpos(ev[4]~left(ev[4]~pos("#")-1),"fopen fread fwrite fclose fgetc getc fgets")>0 then hit=hit+1; end
    if hit<plan~items then return benchBad("CONFLICT",0,"a file fault was not met: a transfer of one byte or none cannot come up short")
  end
  return answer
::routine benchRunC1
  use arg q,plan,e
  numeric digits 45
  most=q["most"]
  e~tracing=1; e~input=q["input"]; e~stepLimit=most+10; e~auditLimit=most*20+1000
  select case q["platform"]
    when "linux" then nop
    when "ibmi" then e~dialect=.CDialectIle~new
    otherwise e~dialect=.CDialectAix~new(.directory~new~~put(q["platform"]~right(2),"MODE"))
  end
  do l over q["libraries"]~makearray(" ")
    x=benchLibraryProvider(q,l)
    e~addLibrary(benchCLibrary(x[1]~findClass("COpenSslLibrary")~contractForC,x[2]))
  end
  e~setFiles(q["files"]); e~setFaultPlan(plan)
  sets=.array~new
  do f over q["faults"]
    if f[2]=="api_fail" then if wordpos(f[3],"malloc calloc realloc")>0 then e~injectAllocationFailure(f[3],f[4])
    if f[2]=="set" then sets~append(f)
  end
  d=.CDebugSession~new(q["source"],e)
  do f over sets                              /* the interpreter takes a change where it stands before a statement */
    how=d~runTo(f[1]+1)
    if how\=="PAUSE" then return benchBad("CONFLICT",0,"the program has ended before step" f[1])
    name=f[3]; function=""
    if name~pos(".")>0 then parse var name function "." name
    label=""
    do r over e~variables
      parse value r[3] with owner "#" .
      if r[2]\==name then iterate
      if function\=="" then if owner\==function then iterate
      label=r[1]
      leave
    end
    if label=="" then return benchBad("INVALID_ARGUMENT",0,"no live variable" f[3] "at step" f[1])
    signal on syntax name notTaken
    d~edit(label,f[4])
    signal off syntax
  end
  signal on syntax name notTaken
  how=d~runTo(most+1)
  signal off syntax
  if sets~items>0 & how=="REFUSE" then if d~result~pos("DEBUG_EDIT")>0 then return benchBad("CONFLICT",0,d~result)
  trace=e~trace; steps=d~position
  if how\=="RETURN" & trace~items=0 then do    /* nothing ran: this is not C that the engine reads */
    r=d~result; line=0
    if r~pos("line ")>0 then line=r~substr(r~pos("line ")+5)~word(1)~strip("T",".")
    if \line~datatype("W") then line=0
    return benchBad("INVALID_ARGUMENT",line,"the C interpreter does not take this source:" r)
  end
  out=.mutablebuffer~new("BENCH_RECORDING 1"||"0a"x,1000000); last=.nil; row=0
  do t over trace
    row=row+1
    if row>most+1 then leave
    if t[5]\==last then do; last=t[5]; out~append("V" benchText(last)||"0a"x); end
    out~append("P" benchText(t[3]) t[4] "-1"||"0a"x)
  end
  do ev over e~auditEvents
    by=ev[5]
    if by~pos("debugger:edit")>0 then by="by hand"
    else do
      parse var by owner "/builtin:" routine
      by=owner~word(1)~strip("T","0123456789")~strip("T","#")||"()"
      if routine\=="" then by=routine"() called in" by
    end
    out~append("E" ev[2] ev[3]~lower ev[6] benchText(by) benchText(ev[4]) benchText(ev[7]) benchText(ev[8])||"0a"x)
  end
  do a over e~allocationCalls; out~append("A" a[1] a[2] a[3] a[6]||"0a"x); end
  do a over e~faultCoordinates; if a[1]=="io" then out~append("A" a[2] a[3] a[4] a[5]||"0a"x); end
  if q["libraries"]\=="" then call benchLibraryRows e~foreignJournal,out
  do b over e~liveAllocations; out~append("L" benchText(b[1]) b[2]||"0a"x); end
  out~append("O" benchText(e~output)||"0a"x)
  select case how
    when "PAUSE" then out~append("END RUNNING" most "# - 0 #"||"0a"x)
    when "RETURN" then out~append("END RETURNED" steps benchText(d~result) "- 0 #"||"0a"x)
    otherwise do
      parse value d~result with code ":" message
      outcome="REFUSED"
      if code~left(5)=="LIMIT" then outcome="LIMIT"
      out~append("END" outcome steps-1 "#" code~word(1) e~lastLine benchText(message~strip)||"0a"x)
    end
  end
  return out~string
  notTaken:
  return benchBad("CONFLICT",0,condition("O")~message)
