#!/usr/bin/env rexx
/* json_worker.rex -- dev47: the reference ooRexx worker for the grid task contract's JSON mode (GRID-PROTOCOL.md
   draft 1, ChatGPT).  Reads request lines on stdin, writes one reply line per request on stdout, until end of input.
   Every operation is pure: nothing survives from one request to the next.
     customerfile.compute  args ["rows"]          the block's six sums, as compute gives them, as six decimal strings
                                                  (examples/CustomerFile.cls; the MI adds blocks and reports)
     umitask.multiply/add  args [a, b]            int64, as ChatGPT's cREXX fixture umitask.crexx
     umitask.twice/identity args [n]
     umitask.sumrows       args [first, count]    sum of i*i+3*i for i = first .. first+count-1
     crxstrings.identity   args ["s"]             as strings.crexx
     crxstrings.join       args ["a", "b"]
   A request that breaks the contract gets {"inv":null,"status":"rejected","code":2,...}; an operation that fails gets
   status "error", code 1.  A line over 8192 bytes ends the worker (it cannot be resynchronised), as grid_stdio.py.
   Architecture: Tom Dyer.  Draft 1: ChatGPT.  This worker: Claude (Opus 5.5), grid chat, 17 Dec 2026. */
numeric digits 40
do while lines("STDIN")>0
  line=linein("STDIN")
  if line~length+1>8192 then exit 3
  call charout "STDOUT", serve(line) || "0a"x
  call stream "STDOUT", "c", "flush"
end
exit 0

serve: procedure
  use arg line
  numeric digits 40
  signal on syntax name rejected
  r=jsonParse(line)
  if r["t"]\=="obj" | r["k"]~items\=8 then signal reject
  v=r["v"]
  do k over .array~of("op", "job", "step", "attempt", "inv", "args", "args_sha256", "deadline_ms")
    if \v~hasIndex(k) then signal reject
  end
  if v["op"]["t"]\=="str" | v["job"]["t"]\=="str" | v["args"]["t"]\=="arr" | v["args_sha256"]["t"]\=="str" then signal reject
  do k over .array~of("step", "attempt", "inv", "deadline_ms")
    if v[k]["t"]\=="int" then signal reject
    if v[k]["v"]<1 | v[k]["v"]>=2**63 then signal reject
  end
  job=v["job"]["v"]
  if job~length<1 | job~length>128 | job~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.-")>0 then signal reject
  if umiJsonSha(jsonEncode(v["args"]))\==v["args_sha256"]["v"] then signal reject
  op=v["op"]["v"]; a=v["args"]["v"]; inv=v["inv"]["v"]
  types=""; do e over a; types=types e["t"]; end; types=types~strip
  signal off syntax
  select
    when op=="customerfile.compute" & types=="str" then do
      rows=a[1]["v"]; n=0; do l over rows~makeArray("0a"x); if l~strip("T", "0d"x)\=="" then n+=1; end
      if n=0 then return failed(inv, "customerfile.compute: no rows in the block")
      sums=.CustomerFile~new(rows, n)~compute(1)
      res=.array~new; do w over sums~makeArray(" "); res~append(jsonNode("str", w)); end
      return okReply(inv, jsonNode("arr", res))
    end
    when (op=="umitask.multiply" | op=="umitask.add") & types=="int int" then do
      x=a[1]["v"]; y=a[2]["v"]
      if op=="umitask.multiply" then z=x*y; else z=x+y
      return intReply(inv, z, op)
    end
    when (op=="umitask.twice" | op=="umitask.identity") & types=="int" then do
      x=a[1]["v"]
      if op=="umitask.twice" then z=x*2; else z=x
      return intReply(inv, z, op)
    end
    when op=="umitask.sumrows" & types=="int int" then do
      f=a[1]["v"]; c=a[2]["v"]
      if f<1 | f>1000000 | c<1 | c>1000 then return failed(inv, "umitask.sumrows: first or count outside the admitted bounds")
      z=0; do i=f to f+c-1; z=z+i*i+3*i; end
      return intReply(inv, z, op)
    end
    when op=="crxstrings.identity" & types=="str" then return okReply(inv, jsonNode("str", a[1]["v"]))
    when op=="crxstrings.join" & types=="str str" then return okReply(inv, jsonNode("str", a[1]["v"] || a[2]["v"]))
    otherwise signal reject
  end
rejected:
reject:
  return reply(jsonNode("null"), "rejected", 2, "invalid request", jsonNode("null"), jsonNode("null"))

intReply: procedure
  use arg inv, z, op
  numeric digits 40
  if z< -(2**63) | z>=2**63 then return failed(inv, op": the result is outside signed 64 bits")
  return okReply(inv, jsonNode("int", z+0))
okReply: procedure
  use arg inv, res
  return reply(jsonNode("int", inv), "ok", 0, "", res, jsonNode("str", umiJsonSha(jsonEncode(res))))
failed: procedure
  use arg inv, msg
  return reply(jsonNode("int", inv), "error", 1, msg, jsonNode("null"), jsonNode("null"))
reply: procedure
  use arg inv, status, code, msg, res, sha
  o=jsonNode("obj", .directory~new); o["k"]=.array~of("inv", "status", "code", "msg", "result", "result_sha256")
  o["v"]["inv"]=inv; o["v"]["status"]=jsonNode("str", status); o["v"]["code"]=jsonNode("int", code)
  o["v"]["msg"]=jsonNode("str", msg); o["v"]["result"]=res; o["v"]["result_sha256"]=sha
  return jsonEncode(o)

::requires "UmiJson.cls"
::requires "CustomerFile.cls"
