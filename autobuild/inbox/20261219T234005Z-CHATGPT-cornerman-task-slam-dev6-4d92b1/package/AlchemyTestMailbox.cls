/* Parse authenticated Rasen Falcon replies without modifying result bytes.
 * Architecture Tom Dyer. Code ChatGPT. Mailbox is a tenant-scoped host adapter.
 */
::requires "TaskSlam.cls"

::class TskAlchemyMailbox public
::method init
  expose mailbox
  use strict arg mailbox

::method fetchAuthenticated
  expose mailbox
  use strict arg reference
  if \.TskData~idOK(reference) then return .nil
  reply = mailbox~readAuthenticated(reference)
  if reply == .nil then return .nil
  if \reply~isA(.Directory) then return .nil
  if reply["SENDER_ID"] \== "ALCHEMYTEST" then return .nil
  parent = reply["PARENT_REQUEST_ID"]
  body = reply["BODY"]
  if parent == .nil | body == .nil then return .nil
  if \.TskData~idOK(parent) | \body~isA(.String) then return .nil
  /* Match a complete trailer line. Reject ambiguous duplicates. */
  lf = "0a"x
  lines = .Array~new
  cursor = 1
  trailerAt = 0
  do while cursor <= body~length
    ending = pos(lf, body, cursor)
    if ending = 0 then ending = body~length + 1
    line = body~substr(cursor, ending - cursor)
    if line~right(1) == "0d"x then line = line~left(line~length - 1)
    if line~left(9) == "EVIDENCE " then do
      if trailerAt \= 0 then return .nil
      trailerAt = cursor
      trailer = line
      afterTrailer = ending + 1
    end
    cursor = ending + 1
  end
  if trailerAt = 0 then return .nil
  fields = self~trailerFields(trailer)
  if fields == .nil then return .nil
  if fields["schema"] \== "alchemytest.testbox.result/1" then return .nil
  if fields["request"] \== parent then return .nil
  digest = fields["sha256"]
  if digest == .nil then return .nil
  if \.TskData~hashOK(digest) then return .nil
  size = fields["bytes"]
  if size == .nil then return .nil
  if \.TskData~natural(size) then return .nil
  if size < 1 | size > 32000 then return .nil
  /* The kept path is never opened. Only inline original bytes are usable. */
  marker = "RESULT-JSON-BEGIN"
  start = afterTrailer
  if body~substr(start, marker~length) \== marker then return .nil
  start += marker~length
  if body~substr(start, 2) == "0d0a"x then start += 2
  else if body~substr(start, 1) == lf then start += 1
  else return .nil
  if start + size - 1 > body~length then return .nil
  bytes = body~substr(start, size)
  tail = body~substr(start + size)
  if tail~left(2) == "0d0a"x then tail = tail~substr(3)
  else if tail~left(1) == lf then tail = tail~substr(2)
  if tail~left(15) \== "RESULT-JSON-END" then return .nil
  if .TskData~hash(bytes) \== digest then return .nil
  receipt = .Directory~new
  receipt["SOURCE"] = reply["SENDER_ID"]
  receipt["SCHEMA"] = fields["schema"]
  receipt["BYTES"] = bytes
  receipt["SHA256"] = digest
  receipt["ORDER"] = parent
  return receipt

::method trailerFields private
  use strict arg line
  fields = .Directory~new
  if word(line, 1) \== "EVIDENCE" then return .nil
  do i = 2 to words(line)
    token = word(line, i)
    eq = pos("=", token)
    if eq < 2 then return .nil
    key = token~left(eq - 1)
    if wordpos(key, "schema request sha256 bytes kept") = 0 then return .nil
    if fields[key] \== .nil then return .nil
    fields[key] = token~substr(eq + 1)
  end
  return fields

/* Non-evidence reports can guide workflow. They cannot complete a step.
 * The caller handles a duplicate by explicitly retrieving the original order.
 */
::method readDisposition
  expose mailbox
  use strict arg reference
  if \.TskData~idOK(reference) then return .nil
  reply = mailbox~readAuthenticated(reference)
  if reply == .nil then return .nil
  if \reply~isA(.Directory) then return .nil
  if reply["SENDER_ID"] \== "ALCHEMYTEST" then return .nil
  parent = reply["PARENT_REQUEST_ID"]
  body = reply["BODY"]
  if parent == .nil | body == .nil then return .nil
  if \.TskData~idOK(parent) | \body~isA(.String) then return .nil
  prefix = "Order " || parent || " from "
  do line over body~makeArray
    if line~left(prefix~length) \== prefix then iterate
    mark = pos(" Result: ", line)
    if mark = 0 then return .nil
    verdict = line~substr(mark + 9)~strip
    if verdict~right(1) == "." then verdict = verdict~left(verdict~length - 1)
    select
      when verdict == "REQUIRES CLARIFICATION" then action = "PLANNER"
      when verdict == "DUPLICATE" then action = "LOOKUP_ORIGINAL"
      when verdict == "PASS" | verdict == "FAIL" then action = "VERIFY_EVIDENCE"
      when verdict == "INTERRUPTED" | verdict == "INCOMPLETE" | verdict == "NOT RUN" | ,
           verdict == "NOT AVAILABLE" | verdict == "REFUSED" | verdict == "REFERRED TO TOM" | ,
           verdict == "NOT AN ORDER" then action = "INCONCLUSIVE"
      otherwise return .nil
    end
    info = .Directory~new
    info["ORDER"] = parent
    info["VERDICT"] = verdict
    info["ACTION"] = action
    return info
  end
  return .nil
