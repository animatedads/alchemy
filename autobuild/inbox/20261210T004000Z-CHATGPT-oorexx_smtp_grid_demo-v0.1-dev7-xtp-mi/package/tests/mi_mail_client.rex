/* Small MI app; the commissioned SocketProvider is its only route to SMTP.
 * Native session key evidence is checked, then the signed draft reference is
 * sent by service name. No SMTP engine, IP/port, caller principal payload. */
parse arg name mu loc incarnation .
.SmtpCryptoProfile~install
work=value("SMTP_FIXTURE_ROOT",,"ENVIRONMENT")
if incarnation<>1 then exit 2
if name=="MI-BOB" then do
  if loc<>"us-newyork" then exit 2
  keys=.SmtpXtpFixture~keys(work||"/bob.keys",1)
  sp=.SmtpXtpFixture~provider(.SmtpXtpFixture~BOB)
  sock=sp~streamSender(.SmtpXtpFixture~ALIAS)~endpoint
  ses=sock~session
  call check .SmtpXtpFixture~bound(ses,"opener",.SmtpXtpFixture~BOB,.SmtpXtpFixture~BOB_KEY),"Bob encrypted session established"
  call check .SmtpXtpFixture~receive(ses)=="REFUSED|ORIGIN_NOT_AUTHORIZED","unbound origin denied"
  call check .SmtpXtpFixture~finish(ses),"Bob native session closed"
  say "SMTP_XTP_MI_BOB PASS"
  return 0
end
if name<>"MI-APP" | loc<>"uk-london" then exit 2
keys=.SmtpXtpFixture~keys(work||"/alice.keys",1)
/* Caller cannot select another client's key even with the same service name. */
bad=.SmtpXtpFixture~provider(.SmtpXtpFixture~BOB)
e=.SmtpXtpFixture~route(.SmtpXtpFixture~BOB)
call check e["OPENABLE"]=="0" & e["REASON"]=="no_active_key_for_principal","native route explicitly denies missing principal key"
call check refusedOpen(bad),"principal without its key cannot open native XTP"
sp=.SmtpXtpFixture~provider(.SmtpXtpFixture~ALICE)
e=.SmtpXtpFixture~route(.SmtpXtpFixture~ALICE)
call check e["BOUND"]=="route" & e["MODE"]=="session" & e["OPENABLE"]=="1" & e["PROTECTION"]=="encrypt" & e["KEYID"]==.SmtpXtpFixture~ALICE_KEY & e["KEYPRINCIPAL"]==.SmtpXtpFixture~ALICE,"actual protected route permits only commissioned key"
sock=sp~streamSender(.SmtpXtpFixture~ALIAS)~endpoint
ses=sock~session
call check .SmtpXtpFixture~bound(ses,"opener",.SmtpXtpFixture~ALICE,.SmtpXtpFixture~ALICE_KEY),"Alice encrypted session evidence"
call check .SmtpXtpFixture~transmit(ses,"SUBMIT|restricted|RESTRICTED|R1|GLOBAL"),"restricted reference probe"
call check .SmtpXtpFixture~receive(ses)=="REFUSED|ZONE_DENIED","public release refused despite encrypted connection"
call check .SmtpXtpFixture~finish(ses),"restricted native session closed"
sock=sp~streamSender(.SmtpXtpFixture~ALIAS)~endpoint
ses=sock~session
call check .SmtpXtpFixture~bound(ses,"opener",.SmtpXtpFixture~ALICE,.SmtpXtpFixture~ALICE_KEY),"Alice encrypted delivery session evidence"
/* No physical address below this point in application. */
call check .SmtpXtpFixture~transmit(ses,"SUBMIT|demo-001|D1|R1|GLOBAL"),"app submitted signed draft reference"
a=.SmtpXtpFixture~receive(ses)
b=.SmtpXtpFixture~receive(ses)
parse var a kind "|" req "|" spool "|" code
parse var b kind2 "|" req2 "|" spool2 "|" code2
call check kind=="SMTP.ACCEPTED" & req=="demo-001" & spool<>"","durable admission response"
call check kind2=="SMTP.DELIVERED" & req2==req & spool2==spool & code2=="DELIVERED","peer acceptance response, same spool ID"
call check .SmtpXtpFixture~finish(ses),"delivered native session closed"
ignore=xtpNativeKeyClearSource("file")
e=.SmtpXtpFixture~route(.SmtpXtpFixture~ALICE)
call check e["OPENABLE"]=="0" & e["PROTECTION"]=="encrypt" & (e["REASON"]=="no_active_key_for_principal" | e["REASON"]=="no_active_key"),"sticky native encrypt profile with no key fails closed"
call check refusedOpen(sp),"revoked client key refused, no clear fallback"
say "SMTP_XTP_MI_APP PASS"
return 0
refusedOpen: procedure
 use strict arg p
 signal on syntax name denied
 s=p~streamSender(.SmtpXtpFixture~ALIAS)
 if s==.nil then return .true
 ignore=s~close
 return .false
denied:
 return .true
check: procedure
 use strict arg ok,label
 if \ok then raise syntax 88.900 array("FAIL" label)
 say "PASS" label
 return 0
::requires "SmtpXtpFixture.cls"
::requires "SmtpCryptoProfile.cls"
::requires "XtpServiceKeys.cls"
