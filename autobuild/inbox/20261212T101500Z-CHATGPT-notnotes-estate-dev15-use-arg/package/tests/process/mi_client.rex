/* Real MI processes submit only bounded NotNotes service requests.
 * Queue Fabric and the Grid route by logical NOTNOTES.READ, no server IP/port.
 * The controller, not the client payload, commissions session identity.
 */
use strict arg name,proxy,work
if wordpos(name,"MI-ALICE MI-BOB MI-US")==0 then return 2
detail=.Table~new
detail["key"]="PR-1001"
base=.Directory~new
base["schema"]="notnotes.request/1"
base["type"]="NOTNOTES.CALL"
base["label"]="UK-RESIDENT"
base["action"]="read"
base["detail"]=detail
base["requestId"]=name||":read"
if \proxy~send(name,"NOTNOTES.READ",base) then do
  say "FAIL routed request" name
  return 3
end
if name=="MI-US" then do
  ans=waitReply(proxy,name,base["requestId"],75)
  if ans \== .nil then do
    say "FAIL US source received protected UK data"
    return 4
  end
  say "NOTNOTES_PROCESS_US_DENIED PASS"
  return 0
end
answer=waitReply(proxy,name,base["requestId"],500)
if answer == .nil then do
  say "FAIL no response" name
  return 5
end
if name=="MI-BOB" then do
  if answer["ok"] then do
    say "FAIL unauthorised MI-BOB read"
    return 6
  end
  say "NOTNOTES_PROCESS_BOB_DENIED PASS" answer["code"]
  return 0
end
if \answer["ok"] | answer["value"]["KEY"]\=="PR-1001" then do
  say "FAIL MI-ALICE protected read" answer["code"]
  return 7
end
say "NOTNOTES_PROCESS_ALICE_READ PASS"
/* Even the allowed Grid origin cannot put an actor or a method name on
 * the trusted session. Host must refuse the entire forged envelope. */
bad=base~copy
bad["requestId"]="ALICE:spoof"
bad["principal"]="BOB"
bad["role"]="ADMIN"
if \proxy~send(name,"NOTNOTES.READ",bad) then return 8
denied=waitReply(proxy,name,bad["requestId"],500)
if denied==.nil | denied["ok"] then do
  say "FAIL spoofed actor accepted or no refusal"
  return 9
end
say "NOTNOTES_PROCESS_PRINCIPAL_SPOOF_DENIED PASS"
bad=base~copy
bad["requestId"]="ALICE:approve"
bad["action"]="approve"
if \proxy~send(name,"NOTNOTES.READ",bad) then return 10
denied=waitReply(proxy,name,bad["requestId"],500)
if denied==.nil | denied["ok"] then do
  say "FAIL unmapped approval accepted"
  return 11
end
say "NOTNOTES_PROCESS_MUTATION_DENIED PASS"
return 0

::routine waitReply
  use strict arg proxy,name,requestId,rounds
  do n=1 to rounds
    envelope=proxy~recv(name)
    if envelope \== .nil then do
      if envelope~hasMethod("HASINDEX") then do
        if envelope["schema"]=="notnotes.reply/1" & envelope["requestId"]==requestId then return envelope
      end
    end
    call SysSleep 0.02
  end
  return .nil
::requires "GridEmulator.cls"
