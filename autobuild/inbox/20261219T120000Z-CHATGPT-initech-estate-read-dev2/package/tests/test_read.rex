proxy=.FixtureProxy~new
client=.InitechEstateRead~new(proxy,"MI-ALICE","fixture-session",2)
r=client~list(0,2)
call check r["ok"],"bounded live page"
call check r["value"]["ROWS"]~items=1,"page payload"
call check proxy~last["action"]=="list", "list action"
call check \proxy~last~hasIndex("principal") & \proxy~last~hasIndex("role") & \proxy~last~hasIndex("credential"),"no client authority claims"
r=client~read("PR-1001")
call check r["ok"] & r["value"]["KEY"]=="PR-1001","document read"
call check proxy~last["requestId"]=="fixture-session:2","distinct correlation"
proxy~mode="DENIED"
r=client~read("PR-1001")
call check \r["ok"] & r["code"]=="METHOD_DENIED" & \r~hasIndex("value"),"denial does not leak payload"
proxy~mode="STALE"
r=client~read("PR-1001")
call check \r["ok"] & r["code"]=="NO_REPLY","stale reply ignored"
proxy~mode="BAD"
r=client~read("PR-1001")
call check \r["ok"] & r["code"]=="INVALID_REPLY","wrong label refused"
proxy~mode="WRONGKEY"
r=client~read("PR-1001")
call check \r["ok"] & r["code"]=="INVALID_REPLY","wrong document refused"
proxy~mode="OVERPAGE"
r=client~list(0,1)
call check \r["ok"] & r["code"]=="INVALID_REPLY","oversized page refused"
proxy~mode="MISSING"
r=client~read("PR-1001")
call check \r["ok"] & r["code"]=="UNAVAILABLE","no named route"
call check client~list(-1,2)["code"]=="INVALID_ARGUMENT","bad page rejected"
proxy~mode="OK"
r=client~read("PR-1001")
call check r["ok"],"restored service visible on next call"
call check \client~hasMethod("APPROVE"),"no mutation surface"
say "INITECH_ESTATE_READ_UNIT_PASS"
exit 0
check: procedure
  use strict arg ok,label
  if \ok then raise syntax 88.900 array("FAIL "||label)
  say "PASS" label
  return
::class FixtureProxy
::attribute mode
::attribute last get
::method init
  expose mode last
  mode="OK"; last=.nil
::method send
  expose mode last
  use strict arg origin,service,msg
  if origin\=="MI-ALICE" | service\=="NOTNOTES.READ" then return .false
  last=msg
  return mode\=="MISSING"
::method recv
  expose mode last
  use strict arg origin
  if last==.nil then return .nil
  out=.Directory~new
  out["schema"]="notnotes.reply/1"; out["type"]="NOTNOTES.REPLY"; out["label"]="UK-RESIDENT"
  out["requestId"]=last["requestId"]; out["ok"]=.true; out["code"]="OK"
  data=.Directory~new; data["KEY"]="PR-1001"; data["ROWS"]=.Array~of(data["KEY"])
  out["value"]=data
  if mode=="DENIED" then do; out["ok"]=.false; out["code"]="METHOD_DENIED"; end
  if mode=="STALE" then out["requestId"]="old-session:1"
  if mode=="BAD" then out["label"]="ANY"
  if mode=="WRONGKEY" then data["KEY"]="PR-9999"
  if mode=="OVERPAGE" then data["ROWS"]=.Array~of("a","b")
  return out
::requires "InitechEstateRead.cls"
