/* Real loopback: wrong ACK must not cancel the timer; missing ACK releases RTP. */
server = .SipServer~new("127.0.0.1",0,"timer-test")
rc = server~credential("1001","fixture-only")
peer = .SipUdpTransport~new("127.0.0.1",0)
first = establish(server,peer,"ack-timer-first")
callObject = server~call("ack-timer-first")
wrong = inDialog(peer,server,"ACK","ack-timer-first",2,"<sip:oorexx@127.0.0.1>;tag=wrong","z9hG4bKwrongack")
sent = peer~sendTo(wrong,"127.0.0.1",server~port)
e = server~poll(2)
call check e[1] == "unmatched-ack","wrong ACK did not match dialog"
/* poll() is a continuously serviced event loop, and a carrier wait may
 * return just before the monotonic timer elapses; do not assume one poll. */
retried = .nil
numeric digits 20
retryDeadline = sip_epoch_millis() + 4000
do while retried == .nil & sip_epoch_millis() < retryDeadline
  e = server~poll(0.5)
  retried = peer~receive(0.05)
end
call check retried <> .nil,"UAS retransmitted lost final response"
call check retried[1] == first,"retransmitted final response byte-identical"
validAck = inDialog(peer,server,"ACK","ack-timer-first",2,sip_message_header(first,"To"),"z9hG4bKvalidack")
sent = peer~sendTo(validAck,"127.0.0.1",server~port)
e = server~poll(2)
call check e[1] == "ack","matching ACK"
e = server~poll(2)
call check peer~receive(0.1) == .nil,"ACK stopped retransmit"
stale = inDialog(peer,server,"BYE","ack-timer-first",2,sip_message_header(first,"To"),"z9hG4bKstalebye")
sent = peer~sendTo(stale,"127.0.0.1",server~port)
e = server~poll(2)
reply = peer~receive(2)
call check sip_message_status(reply[1]) == 500 & server~activeCalls~items == 1,"stale CSeq BYE rejected"
bye = inDialog(peer,server,"BYE","ack-timer-first",3,sip_message_header(first,"To"),"z9hG4bKvalidbye")
sent = peer~sendTo(bye,"127.0.0.1",server~port)
e = server~poll(2)
reply = peer~receive(2)
call check sip_message_status(reply[1]) == 200 & callObject~rtpEndpoint~state == "CLOSED","valid BYE closed RTP"
second = establish(server,peer,"ack-timer-expiry")
unacked = server~call("ack-timer-expiry")
numeric digits 20
deadline = sip_epoch_millis() + 35000
do while server~activeCalls~items > 0 & sip_epoch_millis() < deadline
  e = server~poll(1)
end
call check server~activeCalls~items == 0 & unacked~rtpEndpoint~state == "CLOSED","32-second missing ACK expiry closed RTP"
server~close
peer~close
say "PASS SIP INVITE ACK timer"
exit 0

check: procedure
  use strict arg ok,label
  if \ok then raise syntax 88.900 array("FAIL" label)
  say "PASS" label
  return
establish: procedure
  use strict arg server,peer,id
  uri = "sip:oorexx@127.0.0.1"
  crlf = "0d0a"x
  sdp = "v=0" || crlf || "o=test 1 1 IN IP4 127.0.0.1" || crlf || "s=test" || crlf || "c=IN IP4 127.0.0.1" || crlf || "t=0 0" || crlf || "m=audio 40000 RTP/AVP 0" || crlf
  raw = "INVITE" uri "SIP/2.0" || crlf
  raw ||= "Via: SIP/2.0/UDP 127.0.0.1:" || peer~bindPort || ";branch=z9hG4bK" || id || "1;rport" || crlf
  raw ||= "From: <sip:1001@127.0.0.1>;tag=fixture" || crlf
  raw ||= "To: <sip:oorexx@127.0.0.1>" || crlf || "Call-ID:" id || crlf
  raw ||= "CSeq: 1 INVITE" || crlf || "Contact: <sip:1001@127.0.0.1:" || peer~bindPort || ">" || crlf
  raw ||= "Content-Type: application/sdp" || crlf || "Content-Length:" sdp~length || crlf || crlf || sdp
  sent = peer~sendTo(raw,"127.0.0.1",server~port)
  e = server~poll(2)
  r = peer~receive(2)
  auth = sip_digest_authorization(sip_message_header(r[1],"WWW-Authenticate"),"1001","fixture-only","INVITE",uri)
  raw = changestr("CSeq: 1 INVITE",raw,"CSeq: 2 INVITE")
  raw = changestr("z9hG4bK" || id || "1",raw,"z9hG4bK" || id || "2")
  raw = changestr("Content-Type:",raw,"Authorization:" auth || crlf || "Content-Type:")
  sent = peer~sendTo(raw,"127.0.0.1",server~port)
  e = server~poll(2)
  r = peer~receive(2)
  ok = peer~receive(2)
  if e[1] <> "invite" | sip_message_status(r[1]) <> 100 | sip_message_status(ok[1]) <> 200 then raise syntax 88.900 array("INVITE setup")
  return ok[1]
inDialog: procedure
  use strict arg peer,server,method,id,seq,to,branch
  crlf = "0d0a"x
  raw = method "sip:oorexx@127.0.0.1:" || server~port "SIP/2.0" || crlf
  raw ||= "Via: SIP/2.0/UDP 127.0.0.1:" || peer~bindPort || ";branch=" || branch || ";rport" || crlf
  raw ||= "From: <sip:1001@127.0.0.1>;tag=fixture" || crlf || "To:" to || crlf
  raw ||= "Call-ID:" id || crlf || "CSeq:" seq method || crlf || "Content-Length: 0" || crlf || crlf
  return raw
::requires "sip.cls"
