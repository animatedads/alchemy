/* Mailbox parsing tests use a scoped authenticated-mailbox fixture. */
numeric digits 24
unused = .TskCrypto~install
box = .FixtureMailbox~new
reader = .TskAlchemyMailbox~new(box)
n = 0
bytes = '{"verdict":"PASS","identity":{"task":"t1"}}'
digest = .TskData~hash(bytes)
box~body = makeReport(bytes, digest)
receipt = reader~fetchAuthenticated("reply1")
call check receipt["BYTES"], bytes, "exact bytes"
call check receipt["SCHEMA"], "alchemytest.testbox.result/1", "trailer schema"
call check receipt["SHA256"], digest, "digest"
call check receipt["ORDER"], "REQ-1", "order"
box~sender = "WORKER"
call check reader~fetchAuthenticated("reply1"), .nil, "sender"
box~sender = "ALCHEMYTEST"
box~parent = "REQ-2"
call check reader~fetchAuthenticated("reply1"), .nil, "parent"
box~parent = "REQ-1"
box~body = makeReport(bytes || " ", digest)
call check reader~fetchAuthenticated("reply1"), .nil, "length or digest"
box~body = makeReport(bytes, "a"~copies(64))
call check reader~fetchAuthenticated("reply1"), .nil, "digest mismatch"
box~body = makeReport(bytes, digest) || "0a"x || "EVIDENCE schema=bad"
call check reader~fetchAuthenticated("reply1"), .nil, "duplicate trailer"
box~body = "EVIDENCE schema=alchemytest.testbox.result/1 request=REQ-1 sha256=" || digest || " bytes=32001 kept=/tmp/result"
call check reader~fetchAuthenticated("reply1"), .nil, "path only"
do pair over .Array~of("REQUIRES CLARIFICATION|PLANNER", "DUPLICATE|LOOKUP_ORIGINAL", ,
                       "INTERRUPTED|INCONCLUSIVE", "PASS|VERIFY_EVIDENCE", "REFUSED|INCONCLUSIVE")
  parse var pair verdict "|" action
  box~body = "Order REQ-1 from CHATGPT.  Result: " || verdict || "."
  info = reader~readDisposition("reply1")
  call check info["ACTION"], action, verdict
  call check reader~fetchAuthenticated("reply1"), .nil, "disposition is not evidence"
end
say "PASS" n "mailbox checks"
exit 0

makeReport: procedure
  use arg bytes, digest
  lf = "0a"x
  return "Order REQ-1 from CHATGPT.  Result: PASS." || lf || ,
    "EVIDENCE schema=alchemytest.testbox.result/1 request=REQ-1 sha256=" || digest || ,
    " bytes=" || bytes~length || " kept=/tmp/result.json" || lf || ,
    "RESULT-JSON-BEGIN" || lf || bytes || lf || "RESULT-JSON-END"

check: procedure expose n
  use arg actual, expected, label
  n += 1
  if actual \== expected then do
    say "FAIL" label actual expected
    exit 1
  end
  return

::requires "AlchemyTestMailbox.cls"
::class FixtureMailbox
::attribute body
::attribute sender
::attribute parent
::method init
  self~sender = "ALCHEMYTEST"
  self~parent = "REQ-1"
::method readAuthenticated
  use arg ref
  if ref \== "reply1" then return .nil
  r = .Directory~new
  r["SENDER_ID"] = self~sender
  r["PARENT_REQUEST_ID"] = self~parent
  r["BODY"] = self~body
  return r
