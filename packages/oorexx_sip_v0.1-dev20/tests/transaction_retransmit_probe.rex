/* Byte-identical transaction retries are idempotent; new transactions still authenticate. */
server = .SipServer~new("127.0.0.1",0,"transaction-test")
rc = server~credential("1001","fixture-only")
client = .SipUdpTransport~new("127.0.0.1",0)
uri = "sip:127.0.0.1"
initial = request(1,"z9hG4bKinitial","",client~bindPort)
first = transact(server,client,initial)
call check first[1][1] == "register-challenge" & sip_message_status(first[2]) == 401,"initial challenge"
retry = transact(server,client,initial)
call check retry[1][1] == "transaction-retransmission" & retry[2] == first[2],"same 401, nonce and To tag"
auth = sip_digest_authorization(sip_message_header(first[2],"WWW-Authenticate"),"1001","fixture-only","REGISTER",uri)
valid = request(2,"z9hG4bKvalid",auth,client~bindPort)
first = transact(server,client,valid)
call check first[1][1] == "registered" & sip_message_status(first[2]) == 200,"authenticated binding"
binding = server~registrationForUser("1001")
retry = transact(server,client,valid)
call check retry[1][1] == "transaction-retransmission" & retry[2] == first[2],"identical cached 200"
call check binding~revision == 1 & server~activeRegistrations~items == 1,"binding not refreshed twice"
conflict = transact(server,client,request(3,"z9hG4bKvalid",auth,client~bindPort))
call check conflict[1][1] == "transaction-conflict" & sip_message_status(conflict[2]) == 400,"altered transaction cannot replay result"
replay = transact(server,client,request(3,"z9hG4bKnew",auth,client~bindPort))
call check replay[1][1] == "register-challenge" & sip_message_status(replay[2]) == 401,"new transaction still cannot reuse nonce"
invalid = transact(server,client,request(4,"invalid-branch","",client~bindPort))
call check sip_message_status(invalid[2]) == 400,"invalid branch denied"
call check binding~revision == 1,"no unauthorized binding mutation"
server~close
client~close
say "PASS SIP transaction cache"
exit 0

check: procedure
  use strict arg ok,label
  if \ok then raise syntax 88.900 array("FAIL" label)
  say "PASS" label
  return
transact: procedure
  use strict arg server,client,raw
  sent = client~sendTo(raw,"127.0.0.1",server~port)
  event = server~poll(2)
  reply = client~receive(2)
  if reply == .nil then raise syntax 88.900 array("missing response")
  return .array~of(event,reply[1])
request: procedure
  use strict arg seq,branch,auth,port
  crlf = "0d0a"x
  raw = "REGISTER sip:127.0.0.1 SIP/2.0" || crlf
  raw ||= "Via: SIP/2.0/UDP 127.0.0.1:" || port || ";branch=" || branch || ";rport" || crlf
  raw ||= "From: <sip:1001@127.0.0.1>;tag=txn" || crlf
  raw ||= "To: <sip:1001@127.0.0.1>" || crlf
  raw ||= "Call-ID: transaction-test" || crlf
  raw ||= "CSeq:" seq "REGISTER" || crlf
  raw ||= "Contact: <sip:1001@127.0.0.1:" || port || ">" || crlf
  raw ||= "Max-Forwards: 70" || crlf
  if auth <> "" then raw ||= "Authorization:" auth || crlf
  raw ||= "Content-Length: 0" || crlf || crlf
  return raw
::requires "sip.cls"
