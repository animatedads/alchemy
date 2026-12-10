/* mail_mx_fixture.rex -- dev14 test fixture (ML07): a loopback MX for
 * example.test with STARTTLS, built from the SMTP Secure Stack's own
 * SmtpWireServer and OpenSSL server provider (as its tests/tls_fixture_server.rex),
 * keeping the exact received message bytes in CAPTURE.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-09.
 * Usage: rexx tests/mail_mx_fixture.rex READYFILE CERT KEY BRIDGE PORT CAPTURE SESSIONS */
parse arg ready cert key bridge port capture sessions
if sessions = "" then sessions = 1
config = .SecureSocketServerConfig~new
config~certificateFile = cert
config~privateKeyFile = key
config~bridgeDirectory = bridge
config~readTimeout = 20
config~writeTimeout = 20
provider = .OpenSslSecureSocketServerProvider~new(config)
svc = .SmtpService~new(.nil, .nil, .nil, .nil, .nil, .MxUnsigned~new, .MxCapture~new(capture))
server = .SmtpWireServer~new(svc, "127.0.0.1", port, "mx.example.test", provider)
server~serve(sessions, ready)
provider~close
exit 0

::class MxCapture subclass SmtpDeliveryProvider
::method init
  expose file
  use strict arg file
::method classifyRecipients
  use strict arg message
  d = .directory~new
  d["local"] = message~envelope~recipients
  d["relay"] = .array~new
  return d
::method deliverLocal
  expose file
  use strict arg session, message, recipients, mailbox = "INBOX"
  s = .stream~new(file)
  s~open("write replace")
  s~charOut(message~content)
  s~close
  /* Independent peer-side counter records every actual delivery callback,
   * not the sender's claimed state. Never overwrite the receipt count. */
  call lineout file||".receipts","ACCEPTED"
  call lineout file||".receipts"
  return .SmtpResult~success(mailbox, "DELIVERED")
::method quarantine
  use strict arg session, message, reason
  return .SmtpResult~success

::class MxUnsigned subclass SmtpMessageSignatureVerifier
::method inspect
  use strict arg message, expectedIdentity = ""
  return .SmtpResult~success(.SmtpMessageSignatureEvidence~new(.false, .false, "", "", "", "fixture"), "UNSIGNED")

::requires "SmtpWireServer.cls"
::requires "SecureSocketOpenSslServer.cls"
