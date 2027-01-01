/* RunCpp.cls - one run of a C++ program as a pure function: a request goes in, a recording comes out.
 * Architecture: Tom Dyer.  Interpreter: Muse and Claude (CppInterpreter.cls v42.10, unchanged).  This: Claude (Opus 5.6).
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
  lastRow=1; done=.nil; shown=""; objects=.directory~new; objects~count=0; w=0; writes=s["writes"]
  do k=1 to upTo
    r=use[k]
    if r==.nil then r=lastRow
    lastRow=r; n=rows[r]
    do while w<writes~items                   /* numbers are given in the order of the run, so a longer run gives the same */
      if writes[w+1]["step"]>=k then leave
      w=w+1; call benchCppWrite writes[w],objects
    end
    if r\==done then do; shown=benchCppFrames(n,objects); done=r; end
    if shown\==last then do; call benchState out,last,shown; last=shown; end
    out~append("P" benchText(n["node"]"/"n["frames"]~items) n["line"] n["outputLength"]||"0a"x)
  end
  do i=w+1 to writes~items; call benchCppWrite writes[i],objects; end
  do w over writes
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
  use arg n,objects
  t=""; all=n["variables"]; frames=n["frames"]
  do i=1 to frames~items
    f=frames[i]
    do name over f["variables"]~allIndexes~sort
      if name~left(7)==" bound " then iterate         /* what auto [a,b] hides: its name is a number of the interpreter, another in each run */
      v=f["variables"][name]; val=v["value"]~string
      if val=="a CPPOBJECT" & i=frames~items then do    /* an object: its fields are kept for the running call */
        o=all[f["function"]":"name]
        if o\==.nil then if o["fields"]\==.nil then val="{"o["fields"]"}"
      end
      if val=="a CPPOBJECT" then val="{}"
      if val=="a Directory" then val="(pointer)"
      if val~pos("@")>0 & v["type"]~string~pos("char")=0 & v["type"]~string~pos("string")=0 then val=benchCppObject(val,objects)
      t=t benchText(f["function"]) f["depth"] benchText(name) benchText(v["type"]) (v["initialized"]=1) benchText(val)
    end
  end
  return t~strip
/* The interpreter shows a pointer to an object as &Box@ and a number that is another one in each run: here &Box#1, &Box#2 */
::routine benchCppWrite
  use arg w,objects
  do key over .array~of("old","new")
    if w[key]~string~pos("@")>0 then w[key]=benchCppObject(w[key]~string,objects)
  end
::routine benchCppObject
  use arg text,objects
  t=""; rest=text
  do forever
    a=rest~pos("&"); if a=0 then return t||rest
    t=t||rest~left(a); rest=rest~substr(a+1)
    n=rest~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_:<>, *&")
    if n=0 then return t||rest
    if rest~substr(n,1)\=="@" then iterate
    m=rest~verify("-0123456789",,n+1); if m=0 then m=rest~length+1
    if m<n+7 then iterate                       /* the interpreter's numbers are long; a text of the program is left alone */
    key=rest~substr(n+1,m-n-1)
    if objects["N"key]==.nil then do; objects~count=objects~count+1; objects["N"key]=objects~count; end
    t=t||rest~left(n-1)"#"objects["N"key]; rest=rest~substr(m)
  end
