/* Failure injection uses only test fixture secrets; verify no success, leaks,
 * or provider fallback when an explicitly selected backend is unavailable. */
parse arg mode
p=.SipCryptoAccelerator~install(mode)
engine=sip_engine_open("127.0.0.1","crypto-failure","SHA-256")
rc=sip_server_set_credential(engine,"1001","fixture-only")
crlf="0d0a"x
raw="REGISTER sip:127.0.0.1 SIP/2.0" || crlf ||,
    "Via: SIP/2.0/UDP 127.0.0.1:5060;branch=z9hG4bKfailure1" || crlf ||,
    "From: <sip:1001@127.0.0.1>;tag=fixture" || crlf ||,
    "To: <sip:1001@127.0.0.1>" || crlf ||,
    "Call-ID: failure-test" || crlf || "CSeq: 1 REGISTER" || crlf ||,
    "Contact: <sip:1001@127.0.0.1:5060>" || crlf || "Content-Length: 0" || crlf || crlf
first=sip_engine_process(engine,raw,"127.0.0.1",5060)
if sip_message_status(first[2]) \= 401 then exit 1
auth=sip_digest_authorization(sip_message_header(first[2],"WWW-Authenticate"),"1001","fixture-only","REGISTER","sip:127.0.0.1")
raw=raw~changeStr("failure1","failure2")~changeStr("1 REGISTER","2 REGISTER")~changeStr("Content-Length: 0","Authorization: " || auth || crlf || "Content-Length: 0")
.local~remove("SIP.CRYPTO.PROVIDER")
bad=sip_engine_process(engine,raw,"127.0.0.1",5060)
if bad[1] \== "crypto-unavailable" | bad[2] \== "" then exit 2
.local["SIP.CRYPTO.PROVIDER"]=.FaultProvider~new(mode,p)
bad=sip_engine_process(engine,raw,"127.0.0.1",5060)
if bad[1] \== "crypto-unavailable" | bad[2] \== "" then exit 3
.local["SIP.CRYPTO.PROVIDER"]=p
good=sip_engine_process(engine,raw,"127.0.0.1",5060)
if good[1] \== "registered" | sip_message_status(good[2]) \= 200 then exit 4
call sip_engine_close engine
p~close
say "PASS missing provider and injected comparison failure deny authentication without fallback" mode
exit 0
::class FaultProvider
::attribute mode get
::method init
  expose mode inner
  use strict arg mode,inner
::method hash
  expose inner
  use strict arg algorithm,data
  return inner~hash(algorithm,data)
::method token
  expose inner
  return inner~token
::method equal
  raise syntax 88.900 array("fixture provider error")
::requires "sip_crypto.cls"
::requires "oorexx_sip" LIBRARY
