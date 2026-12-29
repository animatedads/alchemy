/* mailsubmit_fixture.rex -- dev28 test fixture (SB03-SB07, SB10, SB13): a loopback mail server built from the
 * SMTP Secure Stack's own SmtpWireServer and OpenSSL server provider.  It keeps the received envelope and the
 * exact message bytes.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2), Cornerman chat, 2026-12-22.
 * Usage: rexx tests/mailsubmit_fixture.rex READYFILE CERT KEY BRIDGE PORT CAPTURE SESSIONS MODE
 *   MODE  OK      accept the mail (250)
 *         REFUSE  refuse it after DATA (550)
 *         DEFER   defer it after DATA (451)
 *         NOTLS   offer no STARTTLS */
parse arg ready cert key bridge port capture sessions mode
provider = .nil
if mode \== "NOTLS" then do
  config = .SecureSocketServerConfig~new
  config~certificateFile = cert
  config~privateKeyFile = key
  config~bridgeDirectory = bridge
  config~readTimeout = 20
  config~writeTimeout = 20
  provider = .OpenSslSecureSocketServerProvider~new(config)
end
svc = .SmtpService~new(.nil, .nil, .nil, .nil, .nil, .FxUnsigned~new, .FxCapture~new(capture, mode))
server = .SmtpWireServer~new(svc, "127.0.0.1", port, "mail.example.test", provider)
server~serve(sessions, ready)
if provider \== .nil then provider~close
exit 0

::class FxCapture subclass SmtpDeliveryProvider
::method init
  expose file mode
  use strict arg file, mode
::method classifyRecipients
  use strict arg message
  d = .directory~new
  d["local"] = message~envelope~recipients
  d["relay"] = .array~new
  return d
::method deliverLocal
  expose file mode
  use strict arg session, message, recipients, mailbox = "INBOX"
  if mode == "REFUSE" then return .SmtpResult~failure("FIXTURE_REFUSED")
  if mode == "DEFER" then return .SmtpResult~failure("STORAGE_FIXTURE_DEFERRED")
  s = .stream~new(file)
  s~open("write replace")
  s~charOut(message~content)
  s~close
  e = .stream~new(file || ".env")
  e~open("write replace")
  e~lineout("FROM" message~envelope~mailFrom)
  do r over recipients
    e~lineout("RCPT" r)
  end
  e~close
  return .SmtpResult~success(mailbox, "DELIVERED")
::method quarantine
  use strict arg session, message, reason
  return .SmtpResult~success

::class FxUnsigned subclass SmtpMessageSignatureVerifier
::method inspect
  use strict arg message, expectedIdentity = ""
  return .SmtpResult~success(.SmtpMessageSignatureEvidence~new(.false, .false, "", "", "", "fixture"), "UNSIGNED")

::requires "SmtpWireServer.cls"
::requires "SecureSocketOpenSslServer.cls"
