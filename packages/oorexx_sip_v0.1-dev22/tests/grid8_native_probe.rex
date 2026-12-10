/* Architecture: Tom Dyer. Test: ChatGPT. MiSecurityManager source is supplied
 * by the accepted emulator (see qualification/run_grid8_probe.py).
 * This tests the actual native SIP engine under method-level security, NOT
 * an MI service, UDP wire transport, or full emulator scenario. */
parse version v
say v
say sip_native_version()
p=.SipNativeProbe~new
call check p~run,"baseline native transaction behavior"
sm=.MiSecurityManager~new(.ProbeLog~new,"SipNativeProbe","P1","/nonexistent-mi-root")
do selector over .array~of("run","shellControl","fileControl")
  ignore=.SipNativeProbe~method(selector)~setSecurityManager(sm)
end
call check p~shellControl==127,"guard denies shell"
call check denyFile(p),"guard denies outside-root stream"
call check p~run,"guarded native transaction behavior"
say "PASS dev8 method-security compatibility (4 assertions)"
exit 0
check: procedure
  use strict arg ok,label
  if \ok then raise syntax 88.900 array("FAIL" label)
  say "PASS" label
  return
denyFile: procedure
  use strict arg p
  signal on syntax name rejected
  ignore=p~fileControl
  return .false
rejected:
  return .true
::requires "oorexx_sip" library
::requires "MiSecurityManagerExtract.cls"
::class ProbeLog
::method log
  use strict arg message
  say message
::class SipNativeProbe
::method shellControl
  address system "true"
  return rc
::method fileControl
  return linein("/etc/hostname")
::method run
  h=sip_engine_open("127.0.0.1","emulator-test","SHA-256")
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
  ok=first[1]=="register-challenge" & sip_message_status(first[2])==401 & retry[1]=="transaction-retransmission" & retry[2]==first[2] & conflict[1]=="transaction-conflict" & sip_message_status(conflict[2])==400
  ignore=sip_engine_close(h)
  return ok
