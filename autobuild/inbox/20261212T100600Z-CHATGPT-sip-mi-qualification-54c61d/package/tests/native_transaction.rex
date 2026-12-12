/* Architecture: Tom Dyer. Coding: ChatGPT. Native engine, no sockets. */
parse version v
say v
say sip_native_version()
h=sip_engine_open("127.0.0.1","mi-qualification","SHA-256")
crlf="0d0a"x
raw="REGISTER sip:127.0.0.1 SIP/2.0"||crlf||-
    "Via: SIP/2.0/UDP 127.0.0.1:5060;branch=z9hG4bKtest;rport"||crlf||-
    "From: <sip:test@127.0.0.1>;tag=test"||crlf||-
    "To: <sip:test@127.0.0.1>"||crlf||-
    "Call-ID: probe"||crlf||-
    "CSeq: 1 REGISTER"||crlf||-
    "Contact: <sip:test@127.0.0.1:5060>"||crlf||-
    "Max-Forwards: 70"||crlf||-
    "Content-Length: 0"||crlf||crlf
first=sip_engine_process(h,raw,"127.0.0.1",5060)
retry=sip_engine_process(h,raw,"127.0.0.1",5060)
conflict=sip_engine_process(h,raw~changestr("CSeq: 1","CSeq: 2"),"127.0.0.1",5060)
ignore=sip_engine_close(h)
call check first[1]=="register-challenge" & sip_message_status(first[2])==401,"REGISTER challenge"
call check retry[1]=="transaction-retransmission" & retry[2]==first[2],"identical retransmission"
call check conflict[1]=="transaction-conflict" & sip_message_status(conflict[2])==400,"changed transaction rejected"
say "PASS native SIP transaction 3 assertions"
exit 0
check: procedure
  use strict arg ok,label
  if \ok then raise syntax 88.900 array("FAIL" label)
  say "PASS" label
  return
::requires "oorexx_sip" library
