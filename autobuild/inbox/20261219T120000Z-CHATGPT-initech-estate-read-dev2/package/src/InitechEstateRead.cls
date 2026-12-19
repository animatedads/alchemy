/* Initech Help Desk read consumer. Architecture: Tom Dyer; implementation ChatGPT.
 * The trusted host injects the Grid proxy and its own client/session identities.
 * No direct document access, credentials, roles, writes or retry on uncertain delivery.
 */
::class InitechEstateRead public
::method init
  expose proxy origin prefix serial rounds
  use strict arg proxy, origin, prefix, rounds=500
  if proxy==.nil | origin=="" | prefix=="" then raise syntax 88.900 array("trusted route and session namespace required")
  if \datatype(rounds,"W") then raise syntax 88.900 array("invalid reply bound")
  if rounds<1 | rounds>500 then raise syntax 88.900 array("invalid reply bound")
  serial=0
::method list
  use strict arg start,count
  if \datatype(start,"W") | \datatype(count,"W") then return self~outcome("INVALID_ARGUMENT")
  if start<0 | count<1 | count>100 then return self~outcome("INVALID_ARGUMENT")
  detail=.Table~new; detail["start"]=start; detail["count"]=count
  return self~request("list",detail)
::method read
  use strict arg key
  if \key~isA(.String) then return self~outcome("INVALID_ARGUMENT")
  if key~strip=="" | key~length>128 then return self~outcome("INVALID_ARGUMENT")
  detail=.Table~new; detail["key"]=key
  return self~request("read",detail)
::method request private
  expose proxy origin prefix serial rounds
  use strict arg action,detail
  serial+=1
  id=prefix||":"||serial
  envelope=.Directory~new
  envelope["schema"]="notnotes.request/1"; envelope["type"]="NOTNOTES.CALL"
  envelope["label"]="UK-RESIDENT"; envelope["action"]=action
  envelope["requestId"]=id; envelope["detail"]=detail
  if \proxy~send(origin,"NOTNOTES.READ",envelope) then return self~outcome("UNAVAILABLE")
  do n=1 to rounds
    reply=proxy~recv(origin)
    if reply\==.nil then do
      if reply~isA(.Directory) then do
        if reply["requestId"]==id then do
          if reply["schema"]\=="notnotes.reply/1" | reply["type"]\=="NOTNOTES.REPLY" | reply["label"]\=="UK-RESIDENT" then return self~outcome("INVALID_REPLY")
          if \reply["code"]~isA(.String) then return self~outcome("INVALID_REPLY")
          if reply["ok"]==.false then return self~outcome(reply["code"])
          if reply["ok"]\==.true then return self~outcome("INVALID_REPLY")
          payload=reply["value"]
          if \payload~isA(.Directory) then return self~outcome("INVALID_REPLY")
          if action=="read" then do
            if \payload["KEY"]~isA(.String) then return self~outcome("INVALID_REPLY")
            if translate(payload["KEY"])\==translate(detail["key"]) then return self~outcome("INVALID_REPLY")
          end
          else do
            if \payload["ROWS"]~isA(.Array) then return self~outcome("INVALID_REPLY")
            if payload["ROWS"]~items>detail["count"] then return self~outcome("INVALID_REPLY")
          end
          out=self~outcome(reply["code"]); out["ok"]=.true; out["value"]=payload
          return out
        end
      end
      /* A dedicated consumer mailbox is required. Never use another call's reply. */
    end
    call SysSleep 0.02
  end
  return self~outcome("NO_REPLY")
::method outcome private
  use strict arg code
  out=.Directory~new; out["ok"]=.false; out["code"]=code
  return out
