dns=.FixtureDns~new
resolver=.DnsSmtpNextHopResolver~new("mail.rasenfalcon.com",dns)
r=resolver~resolve("<alice@example.test>")
call check r~ok & r~value~candidates~items=2,"MX plan"
call check r~value~candidates[1]~host="mx1.example.test","lowest preference first"
call check r~value~candidates[2]~host="mx2.example.test","backup MX"
call check r~value~candidates[1]~requireStartTls,"strict TLS required"
dns~mode="EMPTY"
r=resolver~resolve("alice@example.test")
call check r~ok & r~value~candidates[1]~host="example.test","implicit MX only on NODATA"
dns~mode="NULL"
call check resolver~resolve("alice@example.test")~code="DNS_NULL_MX","null MX permanent"
dns~mode="TEMP"
call check resolver~resolve("alice@example.test")~code="DNS_TEMPORARY","DNS temporary not permanent"
call check resolver~resolve("alice@bad..test")~code="RECIPIENT_DOMAIN_INVALID","invalid domain rejected"
dns~mode="MX"
route=resolver~resolve("alice@example.test")~value
env=.SmtpEnvelope~new("alice@rasenfalcon.com")
env~addRecipient("bob@example.test")
env~addRecipient("gone@example.test")
msg=.SmtpMessage~new(env,"From: alice@rasenfalcon.com"||"0d0a0d0a"x||".body"||"0d0a"x)
flaky=.FixtureHopTransport~new
res=.MxFailoverSmtpRelayTransport~new(flaky)~deliver(route,msg,env~recipients)
call check res~ok & flaky~calls=2,"failover to alternate MX on connect failure"
call check res~value~remoteHost="mx2.example.test","used alternate MX"
hop=.SmtpNextHop~new("mx.example.test",25,"mail.rasenfalcon.com",.false)
do mode over .array~of("EOF","TERMINATOR","FINAL250","FINAL451","FINAL550")
  s=.Conversation~new(mode)
  t=.RxSockStartTlsSmtpRelayTransport~new(.nil,.FixtureConnector~new(s))
  r=t~deliver(hop,msg,env~recipients)
  call check r~ok,mode||" returns explicit recipient outcomes"
  first=r~value~recipientResults["bob@example.test"]
  second=r~value~recipientResults["gone@example.test"]
  call check second["state"]="FAILED" & second["code"]="550",mode||" preserves prior rejected recipient"
  expected="UNCERTAIN"
  if mode="FINAL250" then expected="DELIVERED"
  if mode="FINAL451" then expected="DEFERRED"
  if mode="FINAL550" then expected="FAILED"
  call check first["state"]=expected,mode||" first recipient "||expected
  call check s~sent~pos("MAIL FROM:<alice@rasenfalcon.com>"||"0d0a"x)>0,"canonical reverse path"
  call check s~sent~pos("RCPT TO:<bob@example.test>"||"0d0a"x)>0,"canonical forward path"
  call check s~sent~pos("0d0a2e2e"x||"body")>0,"dot-stuffing"
end
/* UTF8 header/body must be negotiated, not rewritten. */
utf=.SmtpMessage~new(env,"Subject: "||"c3a9"x||"0d0a0d0a"x||"c3a9"x||"0d0a"x)
s=.Conversation~new("FINAL250",.true)
r=.RxSockStartTlsSmtpRelayTransport~new(.nil,.FixtureConnector~new(s))~deliver(hop,utf,env~recipients)
call check r~ok & s~sent~pos(" SMTPUTF8 BODY=8BITMIME")>0,"SMTPUTF8 and 8BITMIME used"
s=.Conversation~new("FINAL250")
r=.RxSockStartTlsSmtpRelayTransport~new(.nil,.FixtureConnector~new(s))~deliver(hop,utf,env~recipients)
call check r~ok & r~value~recipientResults["bob@example.test"]["state"]="FAILED","missing capability refuses signed bytes"
call check s~sent~pos("MAIL FROM:")=0,"not transmitted without capability"
say "test_internet_relay: PASS"
exit 0
check: procedure
  use arg condition,description
  if \condition then do; say "FAIL:" description; exit 1; end
  say "PASS" description
  return
::class FixtureDns
::attribute mode
::method init
  expose mode
  mode="MX"
::method lookup
  expose mode
  use strict arg domain
  select
    when mode="TEMP" then return .SmtpResult~failure("DNS_TEMPORARY","timeout")
    when mode="EMPTY" then return .SmtpResult~success(.array~new)
    when mode="NULL" then return .SmtpResult~success(.array~of(.FixtureMx~new(".",0)))
    otherwise return .SmtpResult~success(.array~of(.FixtureMx~new("mx2.example.test",20),.FixtureMx~new("mx1.example.test",10)))
  end
::class FixtureMx
::attribute host get
::attribute preference get
::method init
  expose host preference
  use strict arg host,preference
::class FixtureHopTransport subclass SmtpRelayTransport
::attribute calls get
::method init
  expose calls
  calls=0
::method deliver
  expose calls
  use strict arg hop,message,recipients
  calls+=1
  if calls=1 then return .SmtpResult~failure("NEXT_HOP_CONNECT_FAILED")
  a=.SmtpRelayAttempt~new(hop~host)
  do r over recipients; a~setRecipient(r,"DELIVERED","250",""); end
  return .SmtpResult~success(a)
::class FixtureConnector
::method init
  expose socket
  use strict arg socket
::method connect
  expose socket
  use strict arg hop
  return .SmtpResult~success(socket)
::class Conversation
::attribute sent get
::method init
  expose replies index sent mode
  use strict arg mode,ext=.false
  crlf="0d0a"x
  replies=.array~of("220 mx ready"||crlf)
  if ext then replies~append("250-mx hi"||crlf||"250-SMTPUTF8"||crlf||"250 8BITMIME"||crlf)
  else replies~append("250 mx hi"||crlf)
  replies~append("250 sender ok"||crlf)
  replies~append("250 recipient ok"||crlf)
  replies~append("550 5.1.1 bad rcpt"||crlf)
  replies~append("354 send body"||crlf)
  if mode~left(5)="FINAL" then replies~append(mode~substr(6)||" status"||crlf)
  index=1; sent=""
::method recv
  expose replies index
  use strict arg maximum
  if index>replies~items then return ""
  r=replies[index]; index+=1; return r
::method send
  expose sent mode
  use strict arg data
  sent||=data
  if mode="TERMINATOR" & data="."||"0d0a"x then return 0
  return data~length
::method close
  return .true
::requires "SmtpMxRouting.cls"
::requires "SmtpCore.cls"
