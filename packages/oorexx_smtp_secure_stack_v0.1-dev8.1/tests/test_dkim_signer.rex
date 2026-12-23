parse arg keyFile capture
if keyFile="" | capture="" then exit 2
env=.SmtpEnvelope~new("<alice@rasenfalcon.test>")
env~addRecipient("<recipient@example.test>")
crlf="0d0a"x
body="This is an immutable signed MIME body."||crlf||crlf
raw="From: Alice <alice@rasenfalcon.test>"||crlf||"To: recipient@example.test"||crlf||"Subject:  folded"||crlf||" subject"||crlf||"Date: Mon, 7 Dec 2026 18:00:00 +0000"||crlf||"Message-ID: <one@rasenfalcon.test>"||crlf||"Content-Type: text/plain"||crlf||crlf||body
msg=.SmtpMessage~new(env,raw)
signer=.SmtpDkimSigner~new("rasenfalcon.test","selector1",keyFile,.SmtpDkimCrypto~new("bridge/openssl_dkim.bridge.json"))
r=signer~signMessage(msg)
if \r~ok then do; say "FAIL DKIM" r~code r~detail; exit 1; end
wire=r~value~content
if wire~right(raw~length)<>raw | msg~content<>raw then do; say "FAIL preserved bytes"; exit 1; end
if wire~left(16)<>"DKIM-Signature: " then exit 1
call charout capture,wire
call charout capture
bad=.SmtpMessage~new(env,changestr("alice@rasenfalcon.test",raw,"alice@elsewhere.test"))
if signer~signMessage(bad)~ok then do; say "FAIL foreign-domain signing"; exit 1; end
say "test_dkim_signer: PASS"
exit 0
::requires "SmtpDkimSigning.cls"
::requires "SmtpCore.cls"
