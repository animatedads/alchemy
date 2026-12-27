/* RunCpp.cls - one run of a C++ program as a pure function: a request goes in, a recording comes out.
 * Architecture: Tom Dyer.  Interpreter: Muse and Claude (CppInterpreter.cls v38.5, unchanged).  This: Claude (Opus 5.6).
 * Freeze and its digest are never called here, so the crypto package is not needed.               */
::routine benchRunCpp public
  use arg text,job="",step=""
  q=benchRequest(text); most=q["most"]
  e=.CppEngine~new; e~stepLimit=most+10
  select case q["platform"]
    when "linux" then nop
    when "ibmi" then e~dialect=.CppDialectIle~new
    otherwise e~dialect=.CppDialectOpenXlAix~new(.directory~new~~put(q["platform"]~right(2),"BITS"))
  end
  joined=.array~new
  do l over q["libraries"]~makearray(" ")
    x=benchLibraryProvider(q,l)
    c=.LibraryConnector~new(x[1]~findClass("OpenSslContract")~digests,x[2]); joined~append(c)
    e~addLibrary(.CppConnectorLibrary~new(c))
  end
  changes=.directory~new
  do f over q["faults"]
    if f[2]=="api_fail" then e~injectAllocationFailure(f[4])
    if f[2]=="set" then do
      name=f[3]~changestr(".",":")
      changes[(f[1]+1)":"name]=f[4]
    end
  end
  s=e~runTo(q["source"],most+1,q["input"],changes)
  status=s["status"]; steps=s["steps"]; sentence=""
  if status=="refused" then do
    sentence=s["sentence"]
    if s["code"]=="OVERRIDE_REFUSED" then return benchBad("CONFLICT",0,sentence)
    if steps=0 | s["snapshots"]~items=0 then return benchBad("INVALID_ARGUMENT",s["line"],"the C++ interpreter does not take this source:" sentence)
  end
  rows=.array~new
  do n over s["snapshots"]
    if n["step"]>most+1 then leave
    rows[n["step"]]=n
  end
  out=.mutablebuffer~new("BENCH_RECORDING 1"||"0a"x,1000000); last=.nil
  upTo=min(steps,most+1); next=.nil; use=.array~new
  do k=upTo to 1 by -1                        /* a loop's test is a step without a note: it finds what the next note shows */
    if rows[k]\==.nil then next=k
    use[k]=next
  end
  lastRow=1; done=.nil; shown=""
  do k=1 to upTo
    r=use[k]
    if r==.nil then r=lastRow
    lastRow=r; n=rows[r]
    if r\==done then do; shown=benchCppFrames(n); done=r; end
    if shown\==last then do; last=shown; out~append("V" benchText(shown)||"0a"x); end
    out~append("P" benchText(n["node"]"/"n["frames"]~items) n["line"] n["outputLength"]||"0a"x)
  end
  do w over s["writes"]
    by=w["writer"]"()"
    if w["category"]=="EXTERNAL" then by="by hand"
    out~append("E" w["step"] "write" w["line"] benchText(by) benchText(w["where"]) benchText(w["old"]) benchText(w["new"])||"0a"x)
  end
  do i=1 to e~allocCount; out~append("A allocation" i "0 0"||"0a"x); end
  do c over joined; call benchLibraryRows c~journal,out; end
  out~append("O" benchText(s["output"])||"0a"x)
  select case status
    when "stopped" then out~append("END RUNNING" most "# - 0 #"||"0a"x)
    when "finished" then do
      v=s["returnValue"]
      if v==.nil then v=""
      else if v~hasMethod("toString") then v=v~toString
      out~append("END RETURNED" steps benchText(v) "- 0 #"||"0a"x)
    end
    otherwise do
      code=s["code"]; outcome="REFUSED"
      if sentence~left(9)=="CPP_THROW" then do; code="UNCAUGHT_EXCEPTION"; sentence="an exception left main()"; end
      if code=="LIMIT_STEPS" then outcome="LIMIT"
      out~append("END" outcome steps-1 "#" code s["line"] benchText(sentence)||"0a"x)
    end
  end
  return out~string
/* function depth name type known value, for each variable of each live call, outermost call first */
::routine benchCppFrames
  use arg n
  t=""; all=n["variables"]; frames=n["frames"]
  do i=1 to frames~items
    f=frames[i]
    do name over f["variables"]~allIndexes~sort
      v=f["variables"][name]; val=v["value"]~string
      if val=="a CPPOBJECT" & i=frames~items then do    /* an object: its fields are kept for the running call */
        o=all[f["function"]":"name]
        if o\==.nil then if o["fields"]\==.nil then val="{"o["fields"]"}"
      end
      if val=="a CPPOBJECT" then val="{}"
      if val=="a Directory" then val="(pointer)"
      t=t benchText(f["function"]) f["depth"] benchText(name) benchText(v["type"]) (v["initialized"]=1) benchText(val)
    end
  end
  return t~strip
