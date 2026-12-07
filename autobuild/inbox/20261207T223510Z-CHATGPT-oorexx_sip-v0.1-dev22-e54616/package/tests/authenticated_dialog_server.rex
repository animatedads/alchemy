s = .SipServer~new("127.0.0.1",0,"dialog-test")
s~credential("1001","fixture-only")
say "READY" s~port
do n = 1 to 12
  e = s~poll(3)
  say "EVENT" e[1]
  if e[1] == "invite" then callObject = s~call(e[2])
  if e[1] == "bye" then do
    if s~activeCalls~items <> 0 then exit 2
    if callObject~rtpEndpoint~state <> "CLOSED" then exit 3
    s~close
    say "PASS authenticated dialog teardown"
    exit 0
  end
end
s~close
exit 1
::requires "sip.cls"
