parse arg port
c = .SipClient~new("127.0.0.1",0)
callObject = c~invite("sip:service@127.0.0.1:" || port,"sip:1001@127.0.0.1","sip:1001@127.0.0.1:" || c~port,0,3,"1001","fixture-only")
if callObject == .nil then exit 1
if callObject~dialog~state <> "CONFIRMED" then exit 2
if callObject~dialog~bye(3) <> 200 then exit 3
if callObject~dialog~state <> "TERMINATED" then exit 4
callObject~releaseResources
c~close
say "PASS outbound Digest INVITE ACK BYE"
exit 0
::requires "sip.cls"
