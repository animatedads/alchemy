/* JSON-lines API or MCP stdio adapter. One isolated session per process. */
parse arg mode
api=.CBenchAPI~new
signal on notready name eof
do forever
  line=.input~lineIn
  if line=="" & .input~state\=="READY" then leave
  response=handle(api,mode,line)
  if response\==.nil then say .json~toJSON(response)
end
eof:
exit 0
::routine handle
 use strict arg api,mode,line
 id=.nil; method=""; isMcp=(mode=="mcp"); notification=0
 signal on syntax name failed
 if length(line)>1048576 then raise syntax 93.900 additional("API: request byte budget")
 req=.json~fromJSON(line)
 if \req~isA(.directory) then raise syntax 93.900 additional("API: request object required")
 if req~hasIndex("id") then id=req["id"]
 else if isMcp then notification=1
 if \isMcp then do
   data=api~dispatch(req)
   return envelope(id,1,wire(data))
 end
 if req["jsonrpc"]\=="2.0" then return rpcError(id,-32600,"Invalid Request")
 method=req["method"]
 if notification then return .nil
 select
   when method=="initialize" then do
     caps=.directory~new; caps["tools"]=.directory~new
     info=.directory~new; info["name"]="cornerman-bench-c"; info["version"]=.JsonString~new("0.8")
     data=.directory~new; data["protocolVersion"]="2024-11-05"; data["capabilities"]=caps; data["serverInfo"]=info
     return rpcResult(id,data)
   end
   when method=="ping" then return rpcResult(id,.directory~new)
   when method=="tools/list" then do
     data=.directory~new; data["tools"]=tools()
     return rpcResult(id,data)
   end
   when method=="tools/call" then do
     p=req["params"]
     if \p~isA(.directory) then return rpcError(id,-32602,"Invalid params")
     name=p["name"]
     if \name~isA(.string) then return rpcError(id,-32602,"Invalid tool name")
     if left(name,8)\=="bench_c_" then return rpcError(id,-32602,"Unknown tool")
     op=substr(name,9)
     if wordpos(op,"open finish step rewind state edit removeEdit clearEdits faultPlan explore select inspect why")==0 then return rpcError(id,-32602,"Unknown tool")
     args=.directory~new
     if p~hasIndex("arguments") then args=p["arguments"]
     if \args~isA(.directory) then return rpcError(id,-32602,"Invalid tool arguments")
     args["op"]=op
     data=api~dispatch(args)
     return toolResult(id,1,wire(data))
   end
   otherwise return rpcError(id,-32601,"Method not found")
 end
 failed:
 msg=condition("O")~message
 if notification then return .nil
 if \isMcp then return envelope(id,0,msg)
 if method=="tools/call" then return toolResult(id,0,wire(msg))
 return rpcError(id,-32600,msg)
::routine envelope
 use strict arg id,ok,data
 o=.directory~new; o["id"]=id
 if ok then do; o["ok"]=.json~true; o["data"]=data; end
 else do; o["ok"]=.json~false; o["error"]=data; end
 return o
::routine rpcResult
 use strict arg id,data
 o=.directory~new; o["jsonrpc"]=.JsonString~new("2.0"); o["id"]=id; o["result"]=data
 return o
::routine rpcError
 use strict arg id,code,msg
 o=.directory~new; o["jsonrpc"]=.JsonString~new("2.0"); o["id"]=id
 err=.directory~new; err["code"]=code; err["message"]=msg; o["error"]=err
 return o
::routine toolResult
 use strict arg id,ok,data
 block=.directory~new; block["type"]="text"; block["text"]=.json~toJSON(data)
 o=.directory~new; o["content"]=.array~of(block)
 if ok then o["isError"]=.json~false
 else o["isError"]=.json~true
 return rpcResult(id,o)
::routine wire
 use strict arg data
 if data==.nil then return .nil
 if data~isA(.directory) then do
   out=.directory~new
   do key over data~allIndexes; out[key]=wire(data[key]); end
   return out
 end
 if data~isA(.array) then do
   out=.array~new
   do v over data; out~append(wire(v)); end
   return out
 end
 if \data~isA(.string) then raise syntax 93.900 additional("API: non-scalar result")
 /* Exact decimal strings avoid loss of 64-bit C values in JS/MCP clients.
    Non-ASCII or literal unicode escape sequences remain lossless as hex. */
 if verify(data,xrange("20"x,"7e"x)||"0a0d09"x)\=0 | pos("\u",data)>0 then do
   out=.directory~new; out["bytesHex"]=.JsonString~new(c2x(data)); return out
 end
 return .JsonString~new(data)
::routine tools
 specs=.array~of( -
   "open|Open/reset C source and configure dummy APIs|source sourceHex input headers dummies stepLimit traceLimit dialect standard dialectOptions", -
   "finish|Run source to return or refusal|", -
   "step|Advance one recorded interpreter boundary|", -
   "rewind|Replay to numbered boundary before its operation|step", -
   "state|Inspect current live source variables and status|", -
   "edit|Edit exact variable label at paused boundary|label value", -
   "removeEdit|Remove named intervention and replay|editId", -
   "clearEdits|Remove every variable intervention|", -
   "faultPlan|Set exact guarded API and allocation fault plan|plan", -
   "explore|Discover bounded alternative timelines including error handlers|catalog cap depth includeAlloc rowBudget", -
   "select|Replay a stored timeline to a boundary|timeline step", -
   "inspect|Page structured audit, variableTrace, apiCalls, allocations, faultHits, edits, trace, variables or liveAllocations|field timeline first count", -
   "why|Follow an audit event to its previous writer or lifetime event|event timeline count")
 out=.array~new
 do spec over specs
   parse var spec name "|" desc "|" params
   tool=.directory~new; tool["name"]="bench_c_"||name; tool["description"]=desc
   schema=.directory~new; schema["type"]="object"; props=.directory~new
   do i=1 to words(params)
     key=word(params,i); p=.directory~new
     select
       when wordpos(key,"headers dummies plan catalog")>0 then p["type"]="array"
       when wordpos(key,"stepLimit traceLimit step editId cap depth includeAlloc rowBudget timeline first count event")>0 then p["type"]="integer"
       when key=="dialectOptions" then p["type"]="object"
       when key=="value" then p["type"]=.array~of("integer","string")
       otherwise p["type"]="string"
     end
     props[key]=p
   end
   schema["properties"]=props; schema["additionalProperties"]=.json~false
   required=.array~new
   select
     when name=="rewind" then required~append("step")
     when name=="edit" then required=.array~of("label","value")
     when name=="removeEdit" then required~append("editId")
     when name=="faultPlan" then required~append("plan")
     when name=="why" then required~append("event")
     otherwise nop
   end
   schema["required"]=required; tool["inputSchema"]=schema; out~append(tool)
 end
 return out
::requires "src/CBenchAPI.cls"
::requires "json.cls"
