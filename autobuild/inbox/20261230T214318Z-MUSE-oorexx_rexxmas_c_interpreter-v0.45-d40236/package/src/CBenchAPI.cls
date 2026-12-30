/* Whitelisted in-process API for a single isolated Bench C session.
   No host commands, files, network operations or arbitrary message dispatch. */
::requires "CInterpreter.cls"
::requires "CDialectIle.cls"
::requires "CDialectAix.cls"
::class CBenchAPI public
::method init
 expose engine session exploration
 engine=.nil; session=.nil; exploration=.nil
::method param private
 use strict arg req,key,def=.nil
 if req~hasIndex(key) then return req[key]
 return def
::method integer private
 use strict arg req,key,def,lo,hi
 v=self~param(req,key,def)
 if \v~isA(.string) then raise syntax 93.900 additional("API: integer required" key)
 if \datatype(v,"W") then raise syntax 93.900 additional("API: integer required" key)
 if v<lo | v>hi then raise syntax 93.900 additional("API: out of range" key)
 return v
::method state private
 expose engine session
 out=.directory~new
 out["status"]=session~status; out["position"]=session~position; out["result"]=session~result
 out["line"]=engine~lastLine; out["kind"]=engine~currentKind; out["depth"]=engine~currentDepth
 out["variables"]=session~variables; out["outputHex"]=c2x(engine~output)
 out["dialect"]=engine~dialect~name; out["standard"]=engine~dialect~standard
 out["abi"]=engine~dialect~abi; out["byteOrder"]=engine~byteOrder
 out["plainCharSigned"]=(engine~plainCharType=="char")
 out["pointerBytes"]=engine~pointerBytes; out["longBytes"]=engine~layout(engine~longType)[1]
 out["dialectOptions"]=engine~dialect~options
 out["faultHits"]=engine~faultHits~items; out["auditCount"]=engine~auditCount; out["auditBytes"]=engine~auditBytes
 return out
::method stored private
 expose exploration
 use strict arg id
 if exploration==.nil then raise syntax 93.900 additional("API: no exploration")
 if id=0 then return exploration["baseline"]
 if id<1 | id>exploration["scenarios"]~items then raise syntax 93.900 additional("API: unknown timeline")
 return exploration["scenarios"][id]["capture"]
::method summary private
 use strict arg c
 o=.directory~new
 do key over .array~of("status","position","result","faultPlan","faultHits","liveAllocations")
   o[key]=c[key]
 end
 o["outputHex"]=c2x(c["output"])
 return o
::method dispatch
 expose engine session exploration
 use strict arg req
 if \req~isA(.directory) then raise syntax 93.900 additional("API: request object required")
 op=self~param(req,"op","")
 if op=="open" then do
   src=self~param(req,"source",.nil)
   if req~hasIndex("sourceHex") then do
     hex=req["sourceHex"]
     if \hex~isA(.string) then raise syntax 93.900 additional("API: hexadecimal source required")
     if length(hex)//2\=0 | \datatype(hex,"X") then raise syntax 93.900 additional("API: invalid source hex")
     src=x2c(hex)
   end
   if \src~isA(.string) then raise syntax 93.900 additional("API: source required")
   if length(src)>262144 then raise syntax 93.900 additional("API: source byte budget")
   /* Only statically loaded, trusted modules; no arbitrary class names or paths. */
   mode=self~param(req,"dialect","iso")
   if \mode~isA(.string) then raise syntax 93.900 additional("API: dialect name required")
   opts=self~param(req,"dialectOptions",.directory~new)
   if \opts~isA(.directory) then raise syntax 93.900 additional("API: dialectOptions directory required")
   select
     when mode=="iso" then do
       if opts~items\=0 then raise syntax 93.900 additional("API: ISO uses standard, not dialectOptions")
       f=.CDialect~new(self~param(req,"standard","c17"))
     end
     when mode=="ile" then f=.CDialectIle~new(opts)
     when mode=="aix-openxl" then f=.CDialectAix~new(opts)
     otherwise raise syntax 93.900 additional("API: unknown dialect")
   end
   if mode\=="iso" & req~hasIndex("standard") then raise syntax 93.900 additional("API: non-ISO standard belongs in dialectOptions")
   fresh=.CEngine~new; fresh~dialect=f; fresh~tracing=1; fresh~variableTracing=1
   fresh~stepLimit=self~integer(req,"stepLimit",250000,1,4000000)
   fresh~variableTraceLimit=self~integer(req,"traceLimit",100000,1,250000)
   inp=self~param(req,"input","")
   if \inp~isA(.string) then raise syntax 93.900 additional("API: input string required")
   if length(inp)>262144 then raise syntax 93.900 additional("API: input byte budget")
   fresh~input=inp
   hs=self~param(req,"headers",.array~new)
   ds=self~param(req,"dummies",.array~new)
   if \hs~isA(.array) | \ds~isA(.array) then raise syntax 93.900 additional("API: headers and dummies must be arrays")
   if hs~items>100 | ds~items>100 then raise syntax 93.900 additional("API: configuration budget")
   do h over hs
     if \h~isA(.array) then raise syntax 93.900 additional("API: header row required")
     if h~items\=2 then raise syntax 93.900 additional("API: expected header name and body")
     if \h[1]~isA(.string) | \h[2]~isA(.string) then raise syntax 93.900 additional("API: header strings required")
     fresh~registerHeader(h[1],h[2])
   end
   do d over ds
     if \d~isA(.array) then raise syntax 93.900 additional("API: dummy row required")
     if d~items\=3 then raise syntax 93.900 additional("API: expected dummy name,arity,sequence")
     if \d[1]~isA(.string) | \d[2]~isA(.string) | \d[3]~isA(.array) then raise syntax 93.900 additional("API: invalid dummy definition")
     if \datatype(d[2],"W") then raise syntax 93.900 additional("API: dummy arity")
     if d[2]<0 | d[2]>100 | d[3]~items<1 | d[3]~items>100 then raise syntax 93.900 additional("API: dummy budget")
     seq=.array~new
     do alt over d[3]
       if \alt~isA(.array) then raise syntax 93.900 additional("API: dummy outcome row")
       if alt~items\=2 then raise syntax 93.900 additional("API: expected value and writes")
       seq~append(.CDummyResult~new(alt[1],alt[2]))
     end
     fresh~registerDummy(d[1],d[2],seq)
     /* Reuse strict scenario outcome validation for default sequences. */
     do alt over d[3]
       f=.array~of("dummy",d[1],1,0,"<config>","default",alt[1],alt[2],0)
       fresh~validateFaultPlan(.array~of(f))
     end
   end
   engine=fresh; session=.CDebugSession~new(src,engine); exploration=.nil
   return self~state
 end
 if session==.nil then raise syntax 93.900 additional("API: open a session first")
 select
   when op=="finish" then session~finish
   when op=="step" then session~step
   when op=="rewind" then session~rewind(self~integer(req,"step",1,1,100001))
   when op=="state" then nop
   when op=="edit" then do
     id=session~edit(req["label"],req["value"])
     exploration=.nil
     o=self~state; o["editId"]=id; return o
   end
   when op=="removeEdit" then do
     session~removeEdit(self~integer(req,"editId",0,1,100000))
     exploration=.nil
   end
   when op=="clearEdits" then do
     session~clearEdits; exploration=.nil
   end
   when op=="faultPlan" then do
     engine~setFaultPlan(req["plan"]); exploration=.nil
     session~finish
   end
   when op=="explore" then do
     exploration=session~exploreFaults(self~param(req,"catalog",.array~new),self~integer(req,"cap",32,1,100),self~integer(req,"depth",2,1,3),self~integer(req,"includeAlloc",1,0,1),self~integer(req,"rowBudget",250000,1,1000000))
     o=.directory~new; o["baseline"]=self~summary(exploration["baseline"])
     o["attempted"]=exploration["attempted"]; o["limit"]=exploration["limit"]; o["rows"]=exploration["rows"]
     nodes=.array~new
     do node over exploration["scenarios"]
       row=self~summary(node["capture"])
       do key over .array~of("id","parent","depth","added","allReached"); row[key]=node[key]; end
       nodes~append(row)
     end
     o["scenarios"]=nodes; return o
   end
   when op=="select" then do
     c=self~stored(self~integer(req,"timeline",0,0,100))
     engine~setFaultPlan(c["faultPlan"])
     session~rewind(self~integer(req,"step",1,1,100001))
   end
   when op=="inspect" then do
     field=self~param(req,"field","audit")
     if wordpos(field,"audit trace variableTrace apiCalls allocations faultHits edits variables liveAllocations")==0 then raise syntax 93.900 additional("API: unrecognized inspection field")
     if req~hasIndex("timeline") then c=self~stored(self~integer(req,"timeline",0,0,100))
     else c=session~capture
     rows=c[field]
     first=self~integer(req,"first",1,1,1000001); count=self~integer(req,"count",50,1,500)
     page=.array~new
     do i=first to min(rows~items,first+count-1); page~append(rows[i]); end
     o=.directory~new; o["field"]=field; o["first"]=first; o["total"]=rows~items; o["rows"]=page
     return o
   end
   when op=="why" then do
     if req~hasIndex("timeline") then c=self~stored(self~integer(req,"timeline",0,0,100))
     else c=session~capture
     id=self~integer(req,"event",0,1,200000); maxLinks=self~integer(req,"count",32,1,500)
     rows=.array~new; audit=c["audit"]
     if id>audit~items then raise syntax 93.900 additional("API: unknown audit event")
     do while id>0 & rows~items<maxLinks
       ev=audit[id]; rows~append(ev)
       previous=ev[9]
       if previous>=id then raise syntax 93.900 additional("API: invalid provenance chain")
       id=previous
     end
     o=.directory~new; o["rows"]=rows; o["nextEvent"]=id; return o
   end
   otherwise raise syntax 93.900 additional("API: unknown operation")
 end
 return self~state
