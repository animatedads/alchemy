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
   dev55: GRID_JSON_CF_COMMAND hands customerfile.compute's arithmetic to another Rexx (the JSON stays here);
   GRID_JSON_WORKER_DELAY makes one reply late (tests).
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
  /* dev55: GRID_JSON_WORKER_DELAY="STEP ATTEMPT SECONDS LATEDIR" (tests only): for that step and attempt the reply is
     late.  A detached copy of this worker (its own session, so the parent's kill at the deadline does not reach it)
     answers the same request after SECONDS into LATEDIR/late.INV; this process waits to be killed.  Adrian
     Sutherland's test: delay one reply, retry the step on another Rexx, let the original reply arrive. */
  dl=value("GRID_JSON_WORKER_DELAY",,"ENVIRONMENT")
  if dl\=="" then do
    parse var dl dStep dAttempt dSecs dDir .
    if v["step"]["v"]=dStep & v["attempt"]["v"]=dAttempt then do
      parse source . . me
      rq=dDir"/req."v["inv"]["v"]; lt=dDir"/late."v["inv"]["v"]
      call charout rq, line || "0a"x; call stream rq, "c", "close"
      ix=value("GRID_JSON_WORKER_REXX",,"ENVIRONMENT"); if ix=="" then ix="rexx"
      inner="sleep" dSecs"; GRID_JSON_WORKER_DELAY= '"ix"' '"me"' < '"rq"' > '"lt".tmp' && mv '"lt".tmp' '"lt"'"
      address system "setsid sh -c" quoted(inner) "</dev/null >/dev/null 2>&1 &"
      call SysSleep 3600
    end
  end
  if job~length<1 | job~length>128 | job~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.-")>0 then signal reject
  if umiJsonSha(jsonEncode(v["args"]))\==v["args_sha256"]["v"] then signal reject
  op=v["op"]["v"]; a=v["args"]["v"]; inv=v["inv"]["v"]
  types=""; do e over a; types=types e["t"]; end; types=types~strip
  signal off syntax
  select
    when op=="customerfile.compute" & types=="str" then do
      rows=a[1]["v"]; n=0; do l over rows~makeArray("0a"x); if l~strip("T", "0d"x)\=="" then n+=1; end
      if n=0 then return failed(inv, "customerfile.compute: no rows in the block")
      cmd=value("GRID_JSON_CF_COMMAND",,"ENVIRONMENT")
      if cmd=="" then sums=.CustomerFile~new(rows, n)~compute(1)
      else do
        /* dev55: another Rexx computes the six sums (GRID_JSON_CF_COMMAND FILE prints them on one line, e.g. the
           cREXX MI chat's CustomerFile.crexx built as examples/crexx/cf_block.crexx); this worker keeps the JSON */
        td=value("TMPDIR",,"ENVIRONMENT"); if td=="" then td="/tmp"
        tf=SysTempFileName(td"/cfrows.????????")
        if tf=="" then tf="/tmp/cfrows."SysQueryProcess("PID")
        call charout tf, rows; call stream tf, "c", "close"
        address system cmd quoted(tf) ">" quoted(tf".out") "2>" quoted(tf".err")
        crc=rc
        sums=linein(tf".out")~space; call stream tf".out", "c", "close"
        call SysFileDelete tf; call SysFileDelete tf".out"; call SysFileDelete tf".err"
        ok=(crc=0 & words(sums)=6)
        if ok then do w over sums~makeArray(" "); if \datatype(w, "W") then ok=0; end
        if \ok then return failed(inv, "customerfile.compute: the compute command failed (rc" crc")")
      end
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

quoted: procedure
  use arg t
  return "'" || t~changeStr("'", "'\''") || "'"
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
