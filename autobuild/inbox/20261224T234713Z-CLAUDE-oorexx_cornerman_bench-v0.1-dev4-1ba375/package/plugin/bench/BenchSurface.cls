/* BenchSurface.cls - Cornerman Bench as a Cornerman plugin: fifteen tools, one method each.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 24 December 2026.  Lane cornerman-bench.
 *
 * This is all the code of the plugin's own folder, and it runs under Cornerman's guard.  The bench is the estate
 * package oorexx_cornerman_bench, taken by name.  A customer's program never runs in this MI: it goes to a place
 * as text, and a recording comes back. */
::requires "CornermanPlugins.cls"
::requires "BenchHome.cls"

::class BenchSurface public subclass CmPluginSurface
::method module_version class; return "0.1-dev4"
::method module_lastChanged class; return "2026-12-24"
/* Not named by the tool alone: a method RUN would hide the one of every object, and Cornerman refuses that for all tools. */
::method tool_engines protected; return self~carry("engines",arg(1,"A"))
::method tool_sessions protected; return self~carry("sessions",arg(1,"A"))
::method tool_open protected; return self~carry("open",arg(1,"A"))
::method tool_run protected; return self~carry("run",arg(1,"A"))
::method tool_step protected; return self~carry("step",arg(1,"A"))
::method tool_breakpoint protected; return self~carry("breakpoint",arg(1,"A"))
::method tool_fault protected; return self~carry("fault",arg(1,"A"))
::method tool_rollback protected; return self~carry("rollback",arg(1,"A"))
::method tool_explore protected; return self~carry("explore",arg(1,"A"))
::method tool_state protected; return self~carry("state",arg(1,"A"))
::method tool_memory protected; return self~carry("memory",arg(1,"A"))
::method tool_changes protected; return self~carry("changes",arg(1,"A"))
::method tool_why protected; return self~carry("why",arg(1,"A"))
::method tool_compare protected; return self~carry("compare",arg(1,"A"))
::method tool_close protected; return self~carry("close",arg(1,"A"))

::method carry private
  use strict arg tool,values
  c=self~context(values)
  signal on syntax name shut
  bench=.BenchHome~service
  signal off syntax
  q=.directory~new
  q["tenant"]=c~tenant; q["requestId"]=c~requestId; q["tool"]=tool; q["limits"]=self~limitsFrom(c~limits)
  a=.directory~new; given=self~toolArgs("bench."tool,values)
  do k over given~allIndexes; a[k]=given[k]~string; end
  q["arguments"]=a
  bench~store~bind(c~tenant,c~store("sessions"))
  r=bench~call(q)
  bench~store~release(c~tenant)
  if r["steps"]>0 then c~meter("bench.steps",r["steps"])
  if \r["ok"] then do
    e=r["error"]; text=e["detail"]
    if e["line"]\==.nil then text=text "(line" e["line"]")"
    return self~failed(e["code"],.BenchJson~clean(text))
  end
  j=.BenchJson~new
  v=j~data(r["result"])
  if j~changed then v["shownDifferently"]=.JsonString~new(j~NOTE)
  size=.CmJson~canon(v)~length
  if size>.CmPluginAnswer~LIMIT-1000 then return self~failed("INVALID_ARGUMENT","the answer would be" size "bytes; ask for less in one call")
  return self~ok(v,"DONE")
  shut:
  return self~failed("PLUGIN_UNAVAILABLE","the bench is not set up on this node")
::method limitsFrom private                /* the operator's numbers, by the names the bench knows */
  use strict arg given
  d=.directory~new
  do k over .array~of("steps","sessions","timelines","bytes","seconds")
    if given[k]\==.nil then d[k]=given[k]
  end
  return d

/* The bench's answers are text; the doors take typed JSON in UTF-8.  A field is a number or a yes-or-no by its name.  What
   comes from a program (values, output, cells) stays text: 2**64-1 is not safe as a JSON number. */
::class BenchJson public
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::constant YESNO "ended live known found same more outputKnown closed repeated"
::constant NUMBERS "step steps line lines first last next number depth leaks parentLeaks calls callStep forkStep firstDifference lineBefore compared event"
::constant MOST 60000                      /* of one text */
::constant NOTE "Some text is not as the program made it: a byte that is not UTF-8 stands as \xNN, and of a very long text only the end is here."
::attribute changed get
::method init; expose changed; changed=.false
::method data
  use strict arg v,name=""
  if v==.nil then return .nil
  if v~isA(.array) then do
    out=.array~new
    do i=1 to v~items; out[i]=self~data(v[i],name); end
    return out
  end
  if v~isA(.directory) then do
    out=.directory~new
    do k over v~allIndexes; out[k]=self~data(v[k],k); end
    return out
  end
  if wordpos(name,self~YESNO)>0 then return .CmJsonBool~new(v)
  if wordpos(name,self~NUMBERS)>0 then if v~datatype("W") then return .CmJsonNum~new(v)
  return self~text(v~string)
::method text private
  expose changed
  use strict arg t
  if t~length>self~MOST then do; t=t~right(self~MOST); changed=.true; end
  if .CmJson~utf8(t) then return .JsonString~new(t)
  changed=.true
  return .JsonString~new(self~class~clean(t))
::method clean class                       /* each byte that is not part of a UTF-8 character as \xNN */
  use strict arg t
  if .CmJson~utf8(t) then return t
  out=.mutablebuffer~new; i=1
  do while i<=t~length
    long=1; b=t~subchar(i)~c2d
    if b>=240 then long=4
    else if b>=224 then long=3
    else if b>=192 then long=2
    piece=t~substr(i,min(long,t~length-i+1))
    if .CmJson~utf8(piece) then do; out~append(piece); i=i+piece~length; end
    else do; out~append("\x"t~subchar(i)~c2x); i=i+1; end
  end
  return out~string
