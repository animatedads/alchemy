/* Same standard signature for direct and estate Crypto accelerated profile. */
key=value("SMTP_DKIM_KEY",,"ENVIRONMENT")
capture=value("SMTP_DKIM_CAPTURE",,"ENVIRONMENT")
if key="" | capture="" then exit 2
bridge="bridge/openssl_dkim.bridge.json"
direct=.SmtpDkimCrypto~new(bridge)
crypto=.SmtpCryptoDkimProvider~new(bridge)
.SmtpCryptoProfile~requireAcceleration
call check crypto~hash("abc")~c2x~lower="ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad","accelerated DKIM digest"
env=.SmtpEnvelope~new("<alice@rasenfalcon.test>")
env~addRecipient("<recipient@example.test>")
crlf="0d0a"x
body=("0123456789abcdef"~copies(32)||crlf)~copies(512)
raw="From: Alice <alice@rasenfalcon.test>"||crlf||"To: recipient@example.test"||crlf||"Date: Mon, 7 Dec 2026 18:00:00 +0000"||crlf||"Message-ID: <native@rasenfalcon.test>"||crlf||"Subject: Crypto provider parity"||crlf||"Content-Type: text/plain"||crlf||crlf||body
msg=.SmtpMessage~new(env,raw)
a=.SmtpDkimSigner~new("rasenfalcon.test","selector1",key,direct)
b=.SmtpDkimSigner~new("rasenfalcon.test","selector1",key,crypto)
ra=a~signMessage(msg); rb=b~signMessage(msg)
call check ra~ok & rb~ok,"both profiles sign"
call check ra~value~content==rb~value~content,"byte-identical direct EVP and estate Crypto/EVP"
call charout capture,rb~value~content
call stream capture,"c","close"
call time "R"
do i=1 to 30
  r=b~signMessage(msg)
  if \r~ok then exit 1
end
say "DKIM_ACCELERATED count=30 message_bytes="raw~length "elapsed_seconds="time("E")
/* Remove broker to prove unavailable profile cannot fall back. */
broker=.RuntimeImplementationSwitch~broker
.RuntimeImplementationSwitch~reset
r=b~signMessage(msg)
call check \r~ok,"missing accelerated provider fails closed"
.RuntimeImplementationSwitch~installBroker(broker)
crypto~close; direct~close
say "test_dkim_crypto_provider: PASS"
exit 0
check: procedure
  use strict arg ok,label
  if \ok then do; say "FAIL" label; exit 1; end
  say "PASS" label
  return
::requires "SmtpCryptoDkimProvider.cls"
::requires "SmtpCryptoProfile.cls"
