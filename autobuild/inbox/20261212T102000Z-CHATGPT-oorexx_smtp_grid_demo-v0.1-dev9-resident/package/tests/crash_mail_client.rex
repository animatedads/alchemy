/* Minimal application: one protected named-service submission. No retry,
 * route, restart or recovery logic. It receives durable admission only. */
parse arg name mu loc incarnation .
if name<>"MI-APP" | loc<>"uk-london" | incarnation<>1 then exit 2
.SmtpCryptoProfile~install
work=value("SMTP_FIXTURE_ROOT",,"ENVIRONMENT")
keys=.SmtpXtpFixture~keys(work||"/alice.keys",1)
sp=.SmtpXtpFixture~provider(.SmtpXtpFixture~ALICE)
sock=sp~streamSender(.SmtpXtpFixture~ALIAS)~endpoint
ses=sock~session
if \ .SmtpXtpFixture~bound(ses,"opener",.SmtpXtpFixture~ALICE,.SmtpXtpFixture~ALICE_KEY) then exit 1
ignore=.SmtpXtpFixture~transmit(ses,"SUBMIT|demo-001|D1|R1|GLOBAL")
reply=.SmtpXtpFixture~receive(ses)
parse var reply kind "|" req "|" spool "|" code
if kind<>"SMTP.ACCEPTED" | req<>"demo-001" | spool=="" then exit 1
ignore=.SmtpXtpFixture~finish(ses)
call lineout work||"/app.receipt",spool; call lineout work||"/app.receipt"
say "SMTP_APP_ONE_SUBMISSION" spool
return 0
::requires "SmtpXtpFixture.cls"
::requires "SmtpCryptoProfile.cls"
